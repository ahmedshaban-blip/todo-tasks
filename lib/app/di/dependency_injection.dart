import 'dart:async';

import 'dart:io';

import 'package:get_it/get_it.dart';

import 'package:dio/dio.dart';

import 'package:todo_tasks/core/network/api_client.dart';
import 'package:todo_tasks/core/network/dio_factory.dart';
import 'package:todo_tasks/core/network/network_info.dart';
import 'package:todo_tasks/core/services/clock.dart';
import 'package:todo_tasks/core/services/file_dialogs.dart';
import 'package:todo_tasks/core/storage/app_paths.dart';
import 'package:todo_tasks/features/settings/data/settings_store.dart';
import 'package:todo_tasks/features/settings/domain/app_settings.dart';
import 'package:todo_tasks/features/sync/data/account_cache.dart';
import 'package:todo_tasks/features/sync/data/api.dart';
import 'package:todo_tasks/features/sync/data/datasources/token_store.dart';
import 'package:todo_tasks/features/sync/domain/cloud_config.dart';
import 'package:todo_tasks/app/di/cloud_services.dart';
import 'package:todo_tasks/features/sync/domain/cloud_session.dart';
import 'package:todo_tasks/features/sync/presentation/sync_controller.dart';
import 'package:todo_tasks/features/tasks/data/repositories/task_repository.dart';
import 'package:todo_tasks/features/tasks/domain/repositories/task_snapshot_store.dart';
import 'package:todo_tasks/features/tasks/domain/repositories/tasks_repository.dart';
import 'package:todo_tasks/features/tasks/data/datasources/task_store.dart';
import 'package:todo_tasks/features/tasks/presentation/cubit/tasks_cubit.dart';
import 'package:todo_tasks/features/sync/data/datasources/sync_state_store.dart';
import 'package:todo_tasks/features/sync/domain/repositories/token_storage.dart';
import 'package:todo_tasks/features/settings/presentation/settings_listenable.dart';
import 'package:todo_tasks/features/reminders/data/local_reminder_scheduler.dart';
import 'package:todo_tasks/features/reminders/data/noop_reminder_scheduler.dart';
import 'package:todo_tasks/features/reminders/domain/repositories/reminder_scheduler.dart';
import 'package:todo_tasks/features/reminders/domain/repositories/reminder_service.dart';
import 'package:todo_tasks/features/reminders/presentation/reminder_controller.dart';
import 'package:todo_tasks/features/share/data/method_channel_share_intake.dart';
import 'package:todo_tasks/features/share/data/noop_share_intake.dart';
import 'package:todo_tasks/features/share/domain/repositories/share_intake.dart';
import 'package:todo_tasks/app/boot/boot_step.dart';

/// The one container the application registers into.
final GetIt getIt = GetIt.instance;

/// Everything the widget tree needs, resolved once at startup.
///
/// It is passed down by constructor and provided to the tree by `AppScope`, so
/// no widget, cubit or use case reaches into a global locator: the container is
/// read here, in the composition root, and nowhere else.
class AppDependencies {
  AppDependencies({
    required this.repository,
    required this.settings,
    required this.files,
    required this.clock,
    required this.createTasksCubit,
    this.cloud,
    this.reminders,
    this.shareIntake,
  });

  final TaskRepository repository;
  final AppSettings settings;
  final FileDialogs files;
  final Clock clock;
  final TasksCubit Function() createTasksCubit;

  /// The settings as a Flutter listenable, built once for the app's lifetime.
  late final SettingsListenable settingsChanges = SettingsListenable(settings);

  /// Null when this build runs without a cloud at all.
  final CloudServices? cloud;

  /// The reminder subsystem: Android delivers its notifications, the other
  /// platforms keep the reminder and say they do not deliver it.
  final ReminderController? reminders;

  /// How text shared from another app, and a tap on the widget, reach the
  /// shell.
  final ShareIntake? shareIntake;
}

/// What startup hands back: the tree's dependencies and the cloud that starts
/// looking after itself once the first frame is up.
class AppBootstrap {
  AppBootstrap({required this.dependencies, this.sync, this.session});

  final AppDependencies dependencies;
  final SyncController? sync;
  final CloudSession? session;

  /// A sync every few minutes while signed in, one shortly after a local
  /// change, and one now if this launch came back to a signed-in account.
  /// Reminders start after the first frame, like the cloud: a device that is
  /// slow to answer about notifications must not hold up the task list.
  Future<void> startReminders() async {
    try {
      await dependencies.reminders?.start();
    } on Object {
      // A reminder service that cannot start is not a reason to fail the app;
      // the editor still reads the availability and says what it can do.
    }
  }

  void startCloud() {
    final controller = sync;
    if (controller == null) return;
    controller.start();
    final current = session;
    if (current != null && current.isSignedIn) unawaited(controller.syncNow());
  }
}

/// Registers the object graph, in the order the brief lays down: infrastructure,
/// storage, data sources, repositories, use cases and cubits.
Future<AppBootstrap> configureDependencies({AppPaths? paths}) =>
    runBootStep(BootStep.container, () => _configureDependencies(paths));

/// The work itself, so a throw anywhere in it is named rather than escaping as
/// "starting up": the steps inside still report their own names, because a
/// [BootFailure] is passed through untouched.
Future<AppBootstrap> _configureDependencies(AppPaths? fixedPaths) async {
  // Try again starts from nothing. GetIt refuses to register the same type
  // twice, so a retry over the leftovers of a failed attempt would fail with
  // the same error and look like a button that does nothing.
  await getIt.reset();

  // Android and iOS get their folder from the platform (path_provider), so
  // this is a call, not a constant: on Windows, macOS and Linux it still
  // resolves from the environment exactly as before.
  final paths =
      fixedPaths ??
      await runBootStep<AppPaths>(BootStep.folder, AppPaths.resolve);

  getIt
    ..registerLazySingleton<AppPaths>(() => paths)
    ..registerLazySingleton<Clock>(() => const Clock())
    ..registerLazySingleton<FileDialogs>(() => const NativeFileDialogs())
    ..registerLazySingleton<TaskStore>(
      () => TaskStore(dataDir: Directory(paths.dataDir), clock: getIt()),
    )
    ..registerLazySingleton<TaskRepository>(
      () => TaskRepository(store: getIt(), clock: getIt()),
    )
    // The interfaces as well as the classes: a consumer asks for the contract
    // it uses, and GetIt matches by the exact type it is asked for, not by
    // "whatever implements this". Without these two lines the first resolution
    // of CloudSession throws "Object/factory with type CloudApi is not
    // registered", which is what stopped the app before its first frame.
    ..registerLazySingleton<TaskSnapshotStore>(() => getIt<TaskStore>())
    ..registerLazySingleton<TasksRepository>(() => getIt<TaskRepository>())
    ..registerLazySingleton<CloudApi>(() => getIt<HttpCloudApi>())
    ..registerLazySingleton<SyncStateStore>(
      () => SyncStateStore(dataDir: paths.dataDir),
    )
    ..registerLazySingleton<AccountCache>(
      () => AccountCache(store: getIt(), state: getIt()),
    )
    ..registerLazySingleton<NetworkInfo>(IoNetworkInfo.new)
    // One client for the whole app: the timeout, the token and the logging all
    // come from here, and the token is read from the same store the API layer
    // uses, through the session that owns it.
    ..registerLazySingleton<Dio>(
      () => DioFactory.build(
        accessToken: () async => getIt<TokenStore>().read().then(
          (session) => session?.tokens.accessToken,
        ),
      ),
    )
    ..registerLazySingleton<HttpCloudApi>(
      () => HttpCloudApi(
        baseUrl: () =>
            CloudConfig.tryParse(getIt<AppSettings>().workerUrl) ?? Uri(),
        clock: getIt(),
        transport: DioHttpTransport(dio: getIt<Dio>()),
      ),
    )
    ..registerLazySingleton<TokenStore>(SecureTokenStore.new)
    ..registerLazySingleton<CloudSession>(
      () => CloudSession(
        api: getIt(),
        tokens: getIt<TokenStore>(),
        clock: getIt(),
      ),
    )
    ..registerLazySingleton<SyncController>(
      () => SyncController(
        api: getIt(),
        session: getIt(),
        repository: getIt(),
        stateStore: getIt(),
        cache: getIt(),
        clock: getIt(),
      ),
    )
    ..registerLazySingleton<CloudServices>(
      () => CloudServices(session: getIt(), sync: getIt()),
    )
    ..registerLazySingleton<ReminderScheduler>(
      () => Platform.isAndroid
          ? LocalReminderScheduler()
          : const NoopReminderScheduler(),
    )
    ..registerLazySingleton<ReminderController>(
      () => ReminderController(
        repository: getIt<TasksRepository>(),
        scheduler: getIt<ReminderScheduler>(),
        clock: getIt<Clock>(),
      ),
    )
    ..registerLazySingleton<ReminderService>(() => getIt<ReminderController>())
    ..registerLazySingleton<ShareIntake>(
      () => Platform.isAndroid
          ? MethodChannelShareIntake()
          : const NoopShareIntake(),
    )
    ..registerFactory<TasksCubit>(() => TasksCubit(getIt<TaskRepository>()));

  final settingsStore = SettingsStore(dataDir: paths.dataDir);
  final settings = await runBootStep(
    BootStep.settings,
    () => AppSettings.load(settingsStore),
  );
  getIt
    ..registerLazySingleton<SettingsStore>(() => settingsStore)
    ..registerLazySingleton<AppSettings>(() => settings);

  final session = getIt<CloudSession>();

  // A secret store that cannot be read is not the same as nobody being signed
  // in: reading it as a sign-out would hand the local copy to the "wrong
  // account" rule and delete it. Keep the rows and say so on the account
  // screen instead.
  final storageReadable = await runBootStep(BootStep.signIn, session.restore);

  final repository = getIt<TaskRepository>();
  await runBootStep(
    BootStep.tasks,
    () async => repository.load(
      source: storageReadable
          ? await getIt<AccountCache>().loadFor(session.user?.id)
          : await getIt<TaskStore>().load(),
    ),
  );
  await runBootStep(
    BootStep.archive,
    () => repository.runAutoArchive(
      enabled: settings.autoArchiveEnabled,
      days: settings.autoArchiveDays,
    ),
  );

  return AppBootstrap(
    dependencies: AppDependencies(
      repository: repository,
      settings: settings,
      files: getIt<FileDialogs>(),
      clock: getIt<Clock>(),
      cloud: getIt<CloudServices>(),
      reminders: getIt<ReminderController>(),
      shareIntake: getIt<ShareIntake>(),
      createTasksCubit: () => getIt<TasksCubit>(),
    ),
    sync: getIt<SyncController>(),
    session: session,
  );
}
