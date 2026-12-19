/// Shared text, made safe to drop into the quick add field.
///
/// A share can be a whole paragraph, a link, or a line of whitespace. The field
/// is one line, so the text is trimmed and collapsed, and cut at a length the
/// task title and the parser can still handle. Nothing is opened and nothing is
/// logged.
String trimSharedText(String raw, {int maxLength = 500}) {
  final collapsed = raw.replaceAll(RegExp(r'\s+'), ' ').trim();
  if (collapsed.length <= maxLength) return collapsed;
  return collapsed.substring(0, maxLength).trimRight();
}
