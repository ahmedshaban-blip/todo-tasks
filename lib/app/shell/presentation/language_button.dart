import 'package:material_ui/material_ui.dart';

import 'package:todo_tasks/core/localization/l10n.dart';
import 'package:todo_tasks/theme/tokens/app_colors.dart';
import 'package:todo_tasks/theme/tokens/app_radius.dart';

class LanguageButton extends StatelessWidget {
  const LanguageButton({super.key, required this.locale, required this.onChange});

  final Locale? locale;
  final ValueChanged<Locale?> onChange;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final l10n = context.l10n;
    final label = switch (locale?.languageCode) {
      'ar' => 'العربية',
      'en' => 'English',
      _ => l10n.themeSystem,
    };

    return PopupMenuButton<Locale?>(
      tooltip: l10n.language,
      onSelected: onChange,
      itemBuilder: (context) => <PopupMenuEntry<Locale?>>[
        PopupMenuItem<Locale?>(
          value: null,
          child: Text(l10n.themeSystem),
        ),
        const PopupMenuItem<Locale?>(
          value: Locale('en'),
          child: Text('English'),
        ),
        const PopupMenuItem<Locale?>(
          value: Locale('ar'),
          child: Text('العربية'),
        ),
      ],
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: colors.background,
          borderRadius: AppRadius.smallRadius,
          border: Border.all(color: colors.border),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Icon(Icons.language, size: 15, color: colors.textSecondary),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context)
                    .textTheme
                    .labelSmall
                    ?.copyWith(color: colors.textSecondary),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The account row at the foot of the sidebar: who is signed in, how the last
/// sync went, and the two actions that belong there.
