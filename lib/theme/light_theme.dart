import 'package:material_ui/material_ui.dart';

import 'package:todo_tasks/theme/app_theme.dart';

/// The light theme, which is the palette as the brand guide defines it.
ThemeData lightTheme({required bool arabic}) =>
    AppTheme.build(brightness: Brightness.light, arabic: arabic);
