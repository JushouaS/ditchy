/// Formats raw byte counts into compact human-readable storage strings.
///
/// Designed for use alongside `FontFeature.tabularFigures()`.
String formatBytes(int bytes) {
  if (bytes <= 0) {
    return '0 B';
  }
  const kb = 1024;
  const mb = kb * 1024;
  const gb = mb * 1024;

  if (bytes >= gb) {
    return '${(bytes / gb).toStringAsFixed(2)} GB';
  }
  if (bytes >= mb) {
    return '${(bytes / mb).toStringAsFixed(1)} MB';
  }
  if (bytes >= kb) {
    return '${(bytes / kb).toStringAsFixed(0)} KB';
  }
  return '$bytes B';
}

/// Formats the relative age of a screenshot for compact metadata headers.
String formatRelativeAge(DateTime createdAt, {DateTime? now}) {
  final reference = now ?? DateTime.now();
  final diff = reference.difference(createdAt);

  if (diff.isNegative || diff.inDays == 0) {
    if (diff.inHours >= 1) {
      return '${diff.inHours}h ago';
    }
    return 'Today';
  }
  if (diff.inDays == 1) {
    return '1d ago';
  }
  if (diff.inDays < 30) {
    return '${diff.inDays}d ago';
  }
  final months = diff.inDays ~/ 30;
  if (months < 12) {
    return '${months}mo ago';
  }
  final years = diff.inDays ~/ 365;
  return '${years}y ago';
}
