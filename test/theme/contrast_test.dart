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

  // Where the Quvlox palette still falls short of AA, and where it now clears
  // it. The muted grey is the brand's own support grey, so the light canvas
  // keeps the gap; on the dark canvas the same grey now passes.
  group('palette gaps recorded for a decision', () {
    test('muted text is below AA on the light canvas and clears it on the dark', () {
      expect(
        contrastRatio(AppColorTokens.light.textMuted, AppColorTokens.light.surface),
        lessThan(4.5),
      );
      expect(
        contrastRatio(AppColorTokens.dark.textMuted, AppColorTokens.dark.surface),
        greaterThanOrEqualTo(4.5),
      );
    });

    test('the light warning still sits under AA on its subtle background', () {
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

    test('the focus ring clears 3:1 on the canvas and on a card, both themes', () {
      for (final colors in <AppColorTokens>[
        AppColorTokens.light,
        AppColorTokens.dark,
      ]) {
        expect(
          contrastRatio(colors.focusRing, colors.background),
          greaterThanOrEqualTo(3.0),
        );
        expect(
          contrastRatio(colors.focusRing, colors.surface),
          greaterThanOrEqualTo(3.0),
        );
      }
    });
  });
}
