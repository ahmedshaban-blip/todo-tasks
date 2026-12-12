import 'package:material_ui/material_ui.dart';

import 'package:todo_tasks/shared/widgets/inputs/bidi_text.dart';
import 'package:todo_tasks/theme/tokens/app_radius.dart';
import 'package:todo_tasks/theme/tokens/app_sizes.dart';
import 'package:todo_tasks/theme/extensions/app_theme_extension.dart';

/// Shared chrome for the app's dialogs: a title row, a scrolling body, and an
/// optional footer of buttons. Using one frame keeps every dialog mirrored and
/// spaced the same way in both languages.
class DialogFrame extends StatelessWidget {
  const DialogFrame({
    super.key,
    required this.title,
    required this.child,
    this.footer,
    this.icon,
    this.maxWidth = 560,
    this.padded = true,
  });

  final String title;
  final Widget child;
  final Widget? footer;
  final IconData? icon;
  final double maxWidth;
  final bool padded;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textTheme = Theme.of(context).textTheme;
    final bottom = footer;
    // A phone is narrow and the on-screen keyboard takes a large bite out of
    // its height. Dialog itself lifts the surface above the keyboard; the
    // height cap has to leave room for that lift, and the body already
    // scrolls, so a focused field is never covered.
    final media = MediaQuery.of(context);
    final compact = media.size.width < AppSizes.compactBreakpoint;
    final inset = compact ? 10.0 : 24.0;
    final maxHeight = (media.size.height - media.viewInsets.bottom - inset * 2)
        .clamp(220.0, 680.0);

    return Dialog(
      backgroundColor: colors.background,
      surfaceTintColor: Colors.transparent,
      insetPadding: EdgeInsets.all(inset),
      shape: RoundedRectangleBorder(
        borderRadius: AppRadius.cardRadius,
        side: BorderSide(color: colors.border),
      ),
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth, maxHeight: maxHeight),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(20, 16, 12, 12),
              child: Row(
                children: <Widget>[
                  if (icon != null) ...<Widget>[
                    Icon(icon, size: 18, color: colors.accent),
                    const SizedBox(width: 8),
                  ],
                  Expanded(
                    child: BidiText(title, style: textTheme.titleMedium),
                  ),
                  IconButton(
                    onPressed: () => Navigator.of(context).maybePop(),
                    icon: const Icon(Icons.close_rounded, size: 18),
                    color: colors.textMuted,
                    splashRadius: 18,
                    visualDensity: VisualDensity.compact,
                    tooltip: MaterialLocalizations.of(context)
                        .closeButtonTooltip,
                  ),
                ],
              ),
            ),
            Divider(color: colors.border, height: 1),
            Flexible(
              child: SingleChildScrollView(
                padding: EdgeInsetsDirectional.fromSTEB(
                  padded ? 20 : 0,
                  16,
                  padded ? 20 : 0,
                  16,
                ),
                child: child,
              ),
            ),
            if (bottom != null) ...<Widget>[
              Divider(color: colors.border, height: 1),
              Padding(
                padding: const EdgeInsetsDirectional.fromSTEB(20, 12, 20, 14),
                child: bottom,
              ),
            ],
          ],
        ),
      ),
    );
  }
}
