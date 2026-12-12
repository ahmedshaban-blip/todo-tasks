import 'package:material_ui/material_ui.dart';

/// Arabic text handling: normalisation for search, and direction detection for
/// content that is not in the interface language.
class ArabicText {
  const ArabicText._();

  /// Arabic-Indic and Eastern Arabic-Indic digits to ASCII, so a number typed
  /// on an Arabic keyboard matches the same number typed on a Latin one.
  static const Map<String, String> _digitMap = <String, String>{
    '٠': '0',
    '١': '1',
    '٢': '2',
    '٣': '3',
    '٤': '4',
    '٥': '5',
    '٦': '6',
    '٧': '7',
    '٨': '8',
    '٩': '9',
    '۰': '0',
    '۱': '1',
    '۲': '2',
    '۳': '3',
    '۴': '4',
    '۵': '5',
    '۶': '6',
    '۷': '7',
    '۸': '8',
    '۹': '9',
  };

  static String toLatinDigits(String input) {
    if (input.isEmpty) return input;
    final buffer = StringBuffer();
    for (final rune in input.runes) {
      final char = String.fromCharCode(rune);
      buffer.write(_digitMap[char] ?? char);
    }
    return buffer.toString();
  }

  static final RegExp _tashkeel = RegExp(
    '[\u0610-\u061A\u064B-\u065F\u0670\u06D6-\u06ED\u0640]',
  );
  static final RegExp _alef = RegExp('[أإآٱ]');
  static final RegExp _spaces = RegExp(r'\s+');

  /// Folds the differences Arabic readers ignore when searching: diacritics,
  /// tatweel, alef forms, alef maqsura, ta marbuta, hamza carriers, and digit
  /// shapes. Case is folded too, for Latin text in the same field.
  static String normalize(String input) {
    var value = input;
    value = value.replaceAll(_tashkeel, '');
    value = value.replaceAll(_alef, 'ا');
    value = value.replaceAll('ى', 'ي');
    value = value.replaceAll('ة', 'ه');
    value = value.replaceAll('ؤ', 'و');
    value = value.replaceAll('ئ', 'ي');
    value = value.replaceAll(_spaces, ' ');
    value = toLatinDigits(value);
    return value.toLowerCase().trim();
  }

  /// True when [text] contains [query] after normalisation. An empty query
  /// matches everything.
  static bool matches(String text, String query) {
    final needle = normalize(query);
    if (needle.isEmpty) return true;
    return normalize(text).contains(needle);
  }

  static bool _isStrongRtl(int rune) {
    return (rune >= 0x0590 && rune <= 0x05FF) ||
        (rune >= 0x0600 && rune <= 0x06FF) ||
        (rune >= 0x0700 && rune <= 0x074F) ||
        (rune >= 0x0750 && rune <= 0x077F) ||
        (rune >= 0x08A0 && rune <= 0x08FF) ||
        (rune >= 0xFB1D && rune <= 0xFDFF) ||
        (rune >= 0xFE70 && rune <= 0xFEFF);
  }

  static bool _isStrongLtr(int rune) {
    if (rune >= 0x0041 && rune <= 0x005A) return true;
    if (rune >= 0x0061 && rune <= 0x007A) return true;
    if (rune >= 0x00C0 && rune <= 0x02B8) return true;
    if (rune >= 0x0370 && rune <= 0x058F) return true;
    if (rune >= 0x0900 && rune <= 0x1FFF) return true;
    if (rune >= 0x2C00 && rune <= 0xD7FF) return true;
    return false;
  }

  /// The direction of [text] from its first strong character, the way a
  /// paragraph direction is chosen in the Unicode bidi algorithm.
  ///
  /// This is deliberately about the *content*, not the interface language: an
  /// Arabic task title keeps its right-to-left shape when the app is in
  /// English, and an English title keeps its left-to-right shape in Arabic.
  static TextDirection directionOf(String text) {
    for (final rune in text.runes) {
      if (_isStrongRtl(rune)) return TextDirection.rtl;
      if (_isStrongLtr(rune)) return TextDirection.ltr;
    }
    return TextDirection.ltr;
  }

  /// Wraps [value] in first-strong isolates so a mixed run such as a date or a
  /// number cannot reorder the words around it.
  static String isolate(String value) => '\u2068$value\u2069';
}
