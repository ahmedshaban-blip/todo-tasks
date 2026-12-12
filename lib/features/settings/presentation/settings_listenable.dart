import 'package:material_ui/material_ui.dart';

import 'package:todo_tasks/features/settings/domain/app_settings.dart';

/// The settings as something a widget can listen to.
///
/// The settings model is pure Dart; Flutter's `ListenableBuilder` wants a
/// [Listenable], so this forwards the model's notifications and nothing else.
class SettingsListenable extends ChangeNotifier {
  SettingsListenable(this.settings) {
    settings.addListener(notifyListeners);
  }

  final AppSettings settings;

  @override
  void dispose() {
    settings.removeListener(notifyListeners);
    super.dispose();
  }
}
