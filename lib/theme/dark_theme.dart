import 'package:material_ui/material_ui.dart';

import 'package:todo_tasks/theme/app_theme.dart';

/// The dark theme: the same roles on the deep obsidian petrol canvas.
ThemeData darkTheme({required bool arabic}) =>
    AppTheme.build(brightness: Brightness.dark, arabic: arabic);
