import 'package:ditchy/core/utils/formatters.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('formatBytes', () {
    test('handles zero and negative values cleanly', () {
      expect(formatBytes(0), '0 B');
      expect(formatBytes(-512), '0 B');
    });

    test('formats bytes, KB, MB, and GB', () {
      expect(formatBytes(512), '512 B');
      expect(formatBytes(1024), '1 KB');
      expect(formatBytes(420 * 1024), '420 KB');
      expect(formatBytes((12.4 * 1024 * 1024).round()), '12.4 MB');
      expect(formatBytes((1.28 * 1024 * 1024 * 1024).round()), '1.28 GB');
    });
  });

  group('formatRelativeAge', () {
    final now = DateTime.utc(2026, 12, 30, 12, 0);

    test('formats same-day and future timestamps safely', () {
      expect(formatRelativeAge(now, now: now), 'Today');
      expect(
        formatRelativeAge(now.add(const Duration(hours: 2)), now: now),
        'Today',
      );
      expect(
        formatRelativeAge(now.subtract(const Duration(hours: 5)), now: now),
        '5h ago',
      );
    });

    test('formats days, months, and years', () {
      expect(
        formatRelativeAge(now.subtract(const Duration(days: 1)), now: now),
        '1d ago',
      );
      expect(
        formatRelativeAge(now.subtract(const Duration(days: 14)), now: now),
        '14d ago',
      );
      expect(
        formatRelativeAge(now.subtract(const Duration(days: 95)), now: now),
        '3mo ago',
      );
      expect(
        formatRelativeAge(now.subtract(const Duration(days: 400)), now: now),
        '1y ago',
      );
    });
  });
}
