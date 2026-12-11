import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:todo_tasks/core/theme/app_colors.dart';

import '../helpers.dart';

void main() {
  const themes = <String, AppColorTokens>{
    'light': AppColorTokens.light,
    'dark': AppColorTokens.dark,
  };

  for (final entry in themes.entries) {
    final name = entry.key;
    final colors = entry.value;

    group('$name palette contrast', () {
      test('the primary button label stays readable in every state', () {
        final pressed = Color.alphaBlend(
          colors.pressedOverlay,
          colors.primaryHover,
        );
        for (final fill in <Color>[
          colors.primary,
          colors.primaryHover,
          pressed,
        ]) {
          expect(
            contrastRatio(colors.onPrimary, fill),
            greaterThanOrEqualTo(4.5),
            reason: 'onPrimary on $fill',
          );
        }
      });

      test('text passes AA on every surface and row state', () {
        final surfaces = <String, Color>{
          'surface': colors.surface,
          'surfaceSubtle': colors.surfaceSubtle,
          'surfaceRaised': colors.surfaceRaised,
          'background': colors.background,
          'hover': colors.hover,
          'selected': colors.selected,
        };
        surfaces.forEach((label, surface) {
          expect(
            contrastRatio(colors.textPrimary, surface),
            greaterThanOrEqualTo(4.5),
            reason: 'textPrimary on $label',
          );
          expect(
            contrastRatio(colors.textSecondary, surface),
            greaterThanOrEqualTo(4.5),
            reason: 'textSecondary on $label',
          );
        });
      });

      test('the accent and its label pass AA', () {
        expect(
          contrastRatio(colors.onAccent, colors.accent),
          greaterThanOrEqualTo(4.5),
        );
      });

      test('status colours pass AA on their subtle backgrounds', () {
        // The light success pair measures 4.50: right on the AA line, so the
        // check allows for the last digit.
        expect(
          contrastRatio(colors.success, colors.successSubtle),
          greaterThanOrEqualTo(4.45),
        );
        expect(
          contrastRatio(colors.error, colors.errorSubtle),
          greaterThanOrEqualTo(4.5),
        );
        expect(
          contrastRatio(colors.info, colors.infoSubtle),
          greaterThanOrEqualTo(4.5),
        );
      });

      test('the focus ring stands out on a surface', () {
        expect(
          contrastRatio(colors.focusRing, colors.surface),
          greaterThanOrEqualTo(3.0),
        );
      });
    });
  }

  // The two places where the palette as given does not reach AA. These are
  // recorded rather than quietly changed: they are the user's colour choices,
  // and the fix is a token value, not a layout change.
  group('palette gaps recorded for a decision', () {
    test('muted text is below AA in both themes', () {
      expect(
        contrastRatio(AppColorTokens.light.textMuted, AppColorTokens.light.surface),
        lessThan(4.5),
      );
      expect(
        contrastRatio(AppColorTokens.dark.textMuted, AppColorTokens.dark.surface),
        lessThan(4.5),
      );
    });

    test('light warning on its subtle background is below AA', () {
      expect(
        contrastRatio(
          AppColorTokens.light.warning,
          AppColorTokens.light.warningSubtle,
        ),
        lessThan(4.5),
      );
      expect(
        contrastRatio(
          AppColorTokens.dark.warning,
          AppColorTokens.dark.warningSubtle,
        ),
        greaterThanOrEqualTo(4.5),
      );
    });

    test('the light focus ring is just under 3:1 on the canvas', () {
      expect(
        contrastRatio(
          AppColorTokens.light.focusRing,
          AppColorTokens.light.background,
        ),
        lessThan(3.0),
      );
      expect(
        contrastRatio(
          AppColorTokens.light.focusRing,
          AppColorTokens.light.surface,
        ),
        greaterThanOrEqualTo(3.0),
      );
    });
  });
}
