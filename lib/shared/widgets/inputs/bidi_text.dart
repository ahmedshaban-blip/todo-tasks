import 'package:material_ui/material_ui.dart';

import 'package:todo_tasks/core/utils/arabic_text.dart';

/// Text whose bidi base direction comes from the content, while its alignment
/// follows the interface.
///
/// That combination is what keeps an Arabic title reading right-to-left in an
/// English window without dragging it to the other edge of the row, and it is
/// what stops mixed Arabic and Latin text from reordering itself when the
/// interface language changes.
class BidiText extends StatelessWidget {
  const BidiText(
    this.text, {
    super.key,
    this.style,
    this.maxLines,
    this.overflow = TextOverflow.ellipsis,
    this.softWrap = true,
    this.textAlign,
  });

  final String text;
  final TextStyle? style;
  final int? maxLines;
  final TextOverflow overflow;
  final bool softWrap;
  final TextAlign? textAlign;

  @override
  Widget build(BuildContext context) {
    final ambient = Directionality.of(context);
    final align =
        textAlign ??
        (ambient == TextDirection.rtl ? TextAlign.right : TextAlign.left);
    return Text(
      text,
      style: style,
      maxLines: maxLines,
      overflow: overflow,
      softWrap: softWrap,
      textAlign: align,
      textDirection: ArabicText.directionOf(text),
    );
  }
}
