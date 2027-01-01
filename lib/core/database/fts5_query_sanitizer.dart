/// Sanitizes arbitrary user text into a safe SQLite FTS5 `MATCH` expression.
///
/// Extracts Unicode letter/digit runs, wraps each token in double quotes to
/// neutralize FTS5 operators (`AND`, `OR`, `NOT`, `NEAR`, `-`, `:`, `^`, `*`,
/// brackets, quotes, and parens), and appends `*` for responsive prefix search.
///
/// Returns `null` when the input contains no searchable tokens so callers can
/// skip the `MATCH` clause instead of passing an empty string to SQLite.
String? sanitizeFts5Query(String rawQuery) {
  final trimmed = rawQuery.trim();
  if (trimmed.isEmpty) {
    return null;
  }

  final tokenMatches = RegExp(r'[\p{L}\p{N}]+', unicode: true)
      .allMatches(trimmed)
      .map((match) => match.group(0)!)
      .where((token) => token.isNotEmpty)
      .toList(growable: false);

  if (tokenMatches.isEmpty) {
    return null;
  }

  // Cap token count defensively so pathological pasted paragraphs cannot
  // produce huge FTS5 expressions.
  final cappedTokens = tokenMatches.take(16);
  return cappedTokens
      .map((token) {
        final escaped = token.replaceAll('"', '""');
        return '"$escaped"*';
      })
      .join(' ');
}
