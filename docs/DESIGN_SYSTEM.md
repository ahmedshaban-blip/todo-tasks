# Design System

The Quvlox Studio identity, as the app implements it. The palette is fixed by
the brand guide (`quvlox-ui-system-v2`); this document says where each value
lives and how to use it, so a new widget does not invent its own.

## Where things live

```
lib/theme/
├── app_theme.dart            assembles ThemeData from tokens + components
├── light_theme.dart          the light ThemeData
├── dark_theme.dart           the dark ThemeData
├── tokens/
│   ├── app_colors.dart       AppColorTokens: the semantic roles, as a ThemeExtension
│   ├── app_palettes.dart     the light and dark palettes (part of app_colors)
│   ├── app_colors_copy.dart  copyWith and lerp for the extension (part of app_colors)
│   ├── app_typography.dart   the font family and the TextTheme
│   ├── app_radius.dart       the four radii
│   ├── app_spacing.dart      the spacing scale
│   ├── app_sizes.dart        icon sizes, control sizes, the compact breakpoint
│   └── app_shadows.dart      "no shadows", stated
├── components/
│   ├── input_theme.dart      fields, text selection, checkbox, switch
│   ├── button_theme.dart     text and outline buttons
│   ├── card_theme.dart       cards, drawers, dividers, list tiles
│   ├── dialog_theme.dart     dialogs, sheets, menus, tooltips, snack bars, date picker
│   └── scrollbar_theme.dart  scrollbars and progress indicators
└── extensions/
```

A widget reads colours through `context.colors` (the `AppColorTokens`
extension) and never names a raw colour. `Colors.transparent` is the only
literal in the app, and it is not a design value.

## Colour roles

| Role | Light | Dark | Used for |
| --- | --- | --- | --- |
| `background` | `#F8FAFC` | `#081217` | the canvas |
| `surface` | `#FFFFFF` | `#0F1E26` | cards, dialogs, fields |
| `surfaceSubtle` | mist tint | raised slate | quiet panels |
| `surfaceRaised` | white | `#132630` | menus, tooltips, snack bars |
| `border` | `#D1E5E0` | white at 8% | every hairline |
| `borderStrong` | slate | lighter slate | focus rings, control outlines |
| `textPrimary` | `#0F172A` | `#F8FAFC` | headings and body |
| `textSecondary` | `#475569` | `#94A3B8` | captions, meta |
| `textMuted` | lighter slate | muted slate | hints, disabled |
| `primary` | `#0F4C5C` petrol | `#16A37F` jade | brand ink: the active choice, selected chips |
| `accent` | `#16A37F` jade | `#16A37F` jade | text and outline buttons, focus |
| `cta` | `#E85D3F` | `#F07156` | exactly one primary action per screen |
| `error` | coral-red | coral-red | validation and destructive states |

Rules that come from the brand guide and are enforced by tests:

- **One coral action per screen.** Everything else is `accent` (petrol in
  light, jade in dark) or a quiet outline.
- **No gradients** except the single hero card the guide allows; this app has
  no summary card, so it uses none.
- **No shadows.** Surfaces are separated by a 1px hairline and a 16px radius.

`test/theme/contrast_test.dart` pins the palette: every text and status pair
clears AA, the focus ring clears 3:1 on the canvas and on a card, and the two
pairs that do not clear AA (coral on white in light, coral on the dark canvas)
are recorded there with their measured ratios as a known, decided gap rather
than a surprise.

## Typography

One family, IBM Plex Sans Arabic, at four weights (400, 500, 600, 700). It is
the guide's Arabic choice and it carries Latin well, which matters because the
app is bilingual: a task typed in Arabic in an English window has to look
right, and `BidiText` handles the direction.

`AppTypography.textTheme()` builds the `TextTheme` from the tokens, with the
sizes the app uses: `displaySmall` for the day header, `titleLarge` for a
dialog title, `bodyLarge` for a task title, `bodyMedium` for body and fields,
`bodySmall` for captions and meta, `labelSmall` for key caps.

The three Latin faces the guide names (Space Grotesk, Plus Jakarta Sans,
JetBrains Mono) are not bundled; the app uses Plex for all three roles so that
Arabic and Latin never mix families on one line. Recorded in
`ARCHITECTURE_AUDIT.md`.

## Spacing, radius, sizes

`AppSpacing` is a 2px grid up to 8, then 12, 14, 16, 20, 24, 32.
`AppRadius` has exactly four values: `card` (16), `control` (12), `small` (8),
`pill` (999). `AppSizes` fixes the icon sizes (20, 16, 12.5), the hairline (1)
and `compactBreakpoint` (720), below which the sidebar becomes a drawer.

A gap that is specific to one screen's layout stays a literal in that screen.
Forcing it into a token would make the token list claim the system has thirty
spacing values when it has nine.

## Components

| Component | Where | Notes |
| --- | --- | --- |
| `FieldLabel` | `shared/widgets/inputs` | the caption above a field |
| `BidiText` | `shared/widgets/inputs` | text whose direction comes from its content |
| `KeyCap` | `shared/widgets/inputs` | a shortcut key |
| `Pill` | `shared/widgets/feedback` | a small label with an icon |
| `CountBadge` | `shared/widgets/feedback` | the count beside a view |
| `PriorityFlag` | `shared/widgets/feedback` | a task's priority |
| `EmptyState` | `shared/widgets/feedback` | "nothing here" with one action |
| `ConfirmDialog` | `shared/widgets/feedback` | a question with a destructive option |
| `DialogFrame` | `shared/widgets/layouts` | the frame every dialog uses |

A widget used by one feature stays in that feature. `shared/` is for things
that genuinely cross features, and each one takes its data and callbacks
through its constructor.

## Adding a component

1. Read `context.colors` and `Theme.of(context).textTheme`; never a raw colour
   or a font size.
2. Use `AppRadius` and `AppSpacing` for anything that is a system value.
3. If it needs a new theme value, add it to the relevant file in
   `theme/components/`, not to the widget.
4. If it is a new colour role, add it to `AppColorTokens`, both palettes and
   `app_colors_copy.dart`, then run the contrast tests.
5. Add it to the screenshot harness if it is a surface a person sees.
