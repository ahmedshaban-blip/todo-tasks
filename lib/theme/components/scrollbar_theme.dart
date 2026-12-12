import 'package:material_ui/material_ui.dart';

import 'package:todo_tasks/theme/tokens/app_colors.dart';

ScrollbarThemeData buildScrollbarTheme(AppColorTokens colors) {
  return ScrollbarThemeData(
    thickness: const WidgetStatePropertyAll<double>(8),
    radius: const Radius.circular(4),
    thumbColor: WidgetStatePropertyAll<Color>(
      colors.borderStrong.withValues(alpha: 0.8),
    ),
    crossAxisMargin: 2,
  );
}

ProgressIndicatorThemeData buildProgressIndicatorTheme(AppColorTokens colors) {
  return ProgressIndicatorThemeData(color: colors.accent);
}
