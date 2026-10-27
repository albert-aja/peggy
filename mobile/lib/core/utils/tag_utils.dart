/// Hashtag helpers for transaction notes (`#vacation2026`, `#reimbursable`, ...).
/// Tags are derived from note text, so no schema change or sync migration is needed.
class TagUtils {
  TagUtils._();

  // `#` must start a word (so `page#anchor` and `##` are ignored) and the tag
  // must contain at least one letter (so "item #1" is not a tag).
  static final RegExp _tagPattern = RegExp(
    r'(?<![\p{L}\p{N}_#&/])#([\p{L}\p{N}_]{1,40})',
    unicode: true,
  );
  static final RegExp _hasLetter = RegExp(r'\p{L}', unicode: true);

  /// Canonical form used for storage-free comparison: lowercase, no leading `#`.
  static String normalize(String tag) {
    var t = tag.trim().toLowerCase();
    while (t.startsWith('#')) {
      t = t.substring(1);
    }
    return t;
  }

  /// Unique normalized tags in order of first appearance.
  static List<String> extract(String? text) {
    if (text == null || text.isEmpty) return const [];
    final seen = <String>{};
    for (final m in _tagPattern.allMatches(text)) {
      final raw = m.group(1)!;
      if (!_hasLetter.hasMatch(raw)) continue;
      seen.add(raw.toLowerCase());
    }
    return seen.toList();
  }

  /// Appends `#tag` to [text] unless it is already present.
  static String append(String text, String tag) {
    final normalized = normalize(tag);
    if (normalized.isEmpty || extract(text).contains(normalized)) return text;
    final trimmed = text.trimRight();
    return trimmed.isEmpty ? '#$normalized' : '$trimmed #$normalized';
  }
}
