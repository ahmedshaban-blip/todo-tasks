import 'package:material_ui/material_ui.dart';

import 'package:todo_tasks/features/sync/domain/cloud_config.dart';
import 'package:todo_tasks/features/settings/data/settings_store.dart';

/// User preferences: interface language, theme, the auto-archive rule, and the
/// address of the sync Worker.
///
/// Language is stored as an explicit choice, with "follow the system" as one of
/// the choices rather than a hidden default.
class AppSettings extends ChangeNotifier {
  AppSettings({
    required SettingsStore store,
    Locale? locale,
    ThemeMode themeMode = ThemeMode.system,
    bool autoArchiveEnabled = true,
    int autoArchiveDays = 30,
    String workerUrl = CloudConfig.defaultWorkerUrl,
  })  : _store = store,
        _locale = locale,
        _themeMode = themeMode,
        _autoArchiveEnabled = autoArchiveEnabled,
        _autoArchiveDays = autoArchiveDays,
        _workerUrl = workerUrl;

  static const Locale arabic = Locale('ar');
  static const Locale english = Locale('en');

  final SettingsStore _store;

  Locale? _locale;
  ThemeMode _themeMode;
  bool _autoArchiveEnabled;
  int _autoArchiveDays;
  String _workerUrl;

  /// null means "follow the system language".
  Locale? get locale => _locale;

  ThemeMode get themeMode => _themeMode;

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

  static Future<AppSettings> load(SettingsStore store) async {
    final values = await store.load();
    final rawLocale = values['locale'];
    final rawTheme = values['theme'];
    final settings = AppSettings(
      store: store,
      locale: switch (rawLocale) {
        'ar' => arabic,
        'en' => english,
        _ => null,
      },
      themeMode: switch (rawTheme) {
        'light' => ThemeMode.light,
        'dark' => ThemeMode.dark,
        _ => ThemeMode.system,
      },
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
    return settings;
  }

  bool get isArabic => resolveLocale().languageCode == 'ar';

  /// The language actually used, after falling back to the system language and
  /// then to English.
  Locale resolveLocale([Locale? systemLocale]) {
    final chosen = _locale;
    if (chosen != null) return chosen;
    final system = systemLocale ??
        WidgetsBinding.instance.platformDispatcher.locale;
    return system.languageCode == 'ar' ? arabic : english;
  }

  Future<void> setLocale(Locale? locale) async {
    if (locale?.languageCode == _locale?.languageCode) return;
    _locale = locale;
    notifyListeners();
    await _save();
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    if (mode == _themeMode) return;
    _themeMode = mode;
    notifyListeners();
    await _save();
  }

  Future<void> toggleBrightness(Brightness current) async {
    await setThemeMode(
      current == Brightness.dark ? ThemeMode.light : ThemeMode.dark,
    );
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
      'locale': _locale?.languageCode ?? 'system',
      'theme': _themeMode.name,
      'autoArchiveEnabled': _autoArchiveEnabled,
      'autoArchiveDays': _autoArchiveDays,
      'workerUrl': _workerUrl,
    });
  }
}
