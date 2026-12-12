import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:todo_tasks/features/tasks/data/models/task_store_models.dart';

/// What the settings dialog itself holds while it is open: the backup list it
/// loaded, and whether the worker URL field was saved or rejected.
class SettingsDialogState {
  const SettingsDialogState({
    this.backups = const <BackupInfo>[],
    this.urlError,
    this.urlSaved = false,
  });

  final List<BackupInfo> backups;
  final String? urlError;
  final bool urlSaved;
}

class SettingsDialogCubit extends Cubit<SettingsDialogState> {
  SettingsDialogCubit() : super(const SettingsDialogState());

  void backupsLoaded(List<BackupInfo> backups) => emit(
    SettingsDialogState(
      backups: backups,
      urlError: state.urlError,
      urlSaved: state.urlSaved,
    ),
  );

  void urlAccepted() => emit(
    SettingsDialogState(backups: state.backups, urlError: null, urlSaved: true),
  );

  void urlRejected(String message) => emit(
    SettingsDialogState(
      backups: state.backups,
      urlError: message,
      urlSaved: false,
    ),
  );

  void urlCleared() => emit(
    SettingsDialogState(
      backups: state.backups,
      urlError: null,
      urlSaved: false,
    ),
  );
}
