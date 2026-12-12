import 'package:todo_tasks/core/utils/listeners.dart';
import 'package:todo_tasks/features/settings/domain/repositories/settings_repository.dart';
import 'package:todo_tasks/features/sync/domain/cloud_config.dart';

/// The interface language, with "follow the system" as one of the choices
/// rather than a hidden default.
enum AppLanguage {
  system('system'),
  english('en'),
  arabic('ar');

  const AppLanguage(this.code);

  final String code;

  static AppLanguage fromCode(Object? raw) => switch (raw) {
        'ar' => arabic,
        'en' => english,
        _ => system,
      };
}

/// The theme choice, in the domain's own words: Flutter's `ThemeMode` is a
/// framework type and does not belong here.
enum AppThemeMode {
  system,
  light,
  dark;

  static AppThemeMode fromName(Object? raw) => switch (raw) {
        'light' => light,
        'dark' => dark,
        _ => system,
      };
}

/// User preferences: interface language, theme, the auto-archive rule, and the
/// address of the sync Worker.
class AppSettings with Listeners {
  AppSettings({
    required SettingsRepository store,
    AppLanguage language = AppLanguage.system,
    AppThemeMode themeMode = AppThemeMode.system,
    bool autoArchiveEnabled = true,
    int autoArchiveDays = 30,
    String workerUrl = CloudConfig.defaultWorkerUrl,
  })  : _store = store,
        _language = language,
        _themeMode = themeMode,
        _autoArchiveEnabled = autoArchiveEnabled,
        _autoArchiveDays = autoArchiveDays,
        _workerUrl = workerUrl;

  final SettingsRepository _store;

  AppLanguage _language;
  AppThemeMode _themeMode;
  bool _autoArchiveEnabled;
  int _autoArchiveDays;
  String _workerUrl;

  AppLanguage get language => _language;

  AppThemeMode get themeMode => _themeMode;

  bool get autoArchiveEnabled => _autoArchiveEnabled;

  int get autoArchiveDays => _autoArchiveDays;

  /// The Worker the app syncs with. Not a secret: the tokens are.
  ///
  /// Empty or placeholder settings mean "the one the app ships with", so a
  /// fresh install, a cleared field and a value left over from an older build
  /// all end up at the same address instead of leaving the user on a setup
  /// step before they can sign in.
  String get workerUrl => CloudConfig.isPlaceholder(_workerUrl)
      ? CloudConfig.defaultWorkerUrl
      : _workerUrl;

  bool get hasWorkerUrl => CloudConfig.tryParse(workerUrl) != null;

  static Future<AppSettings> load(SettingsRepository store) async {
    final values = await store.load();
    return AppSettings(
      store: store,
      language: AppLanguage.fromCode(values['locale']),
      themeMode: AppThemeMode.fromName(values['theme']),
      autoArchiveEnabled: values['autoArchiveEnabled'] is bool
          ? values['autoArchiveEnabled']! as bool
          : true,
      autoArchiveDays: values['autoArchiveDays'] is num
          ? (values['autoArchiveDays']! as num).toInt().clamp(1, 365)
          : 30,
      workerUrl: values['workerUrl'] is String &&
              (values['workerUrl']! as String).trim().isNotEmpty
          ? values['workerUrl']! as String
          : CloudConfig.defaultWorkerUrl,
    );
  }

  /// The language actually used, after falling back to the system language and
  /// then to English. The system's own language code is passed in, so the
  /// domain never has to ask the platform.
  String resolveLanguageCode({String? systemLanguageCode}) {
    if (_language != AppLanguage.system) return _language.code;
    return systemLanguageCode == 'ar' ? 'ar' : 'en';
  }

  bool isArabic({String? systemLanguageCode}) =>
      resolveLanguageCode(systemLanguageCode: systemLanguageCode) == 'ar';

  Future<void> setLanguage(AppLanguage language) async {
    if (language == _language) return;
    _language = language;
    notifyListeners();
    await _save();
  }

  Future<void> setThemeMode(AppThemeMode mode) async {
    if (mode == _themeMode) return;
    _themeMode = mode;
    notifyListeners();
    await _save();
  }

  Future<void> setAutoArchive({required bool enabled, int? days}) async {
    _autoArchiveEnabled = enabled;
    if (days != null) _autoArchiveDays = days.clamp(1, 365);
    notifyListeners();
    await _save();
  }

  Future<void> setWorkerUrl(String url) async {
    final next = CloudConfig.normalize(url);
    if (next == _workerUrl) return;
    _workerUrl = next;
    notifyListeners();
    await _save();
  }

  Future<void> _save() async {
    await _store.save(<String, Object?>{
      'locale': _language == AppLanguage.system ? 'system' : _language.code,
      'theme': _themeMode.name,
      'autoArchiveEnabled': _autoArchiveEnabled,
      'autoArchiveDays': _autoArchiveDays,
      'workerUrl': _workerUrl,
    });
  }
}
