import 'package:ditchy/core/database/models/screenshot_enums.dart';
import 'package:ditchy/features/classification/classification.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const classifier = ScreenshotClassifier();
  const ttlCalculator = TtlCalculator();
  const urlExtractor = UrlExtractor();
  const dateTimeExtractor = DateTimeExtractor();
  const codeExtractor = CodeExtractor();
  const credentialExtractor = CredentialExtractor();

  final baseDate = DateTime.utc(2026, 12, 20, 10, 0);

  group('High-Stakes Safety Net (protected)', () {
    const highStakesSamples = <String, String>{
      'passport': 'Republic Passport No. P9928412 expires 2032',
      'national id': 'National ID Card #4412-9810-22',
      "driver's license": "State Driver's License Class C",
      'curly apostrophe license': 'State Driver’s License Class C',
      'driving licence': 'UK Driving Licence photo card',
      'boarding pass': 'BOARDING PASS Flight SQ321 Gate B12',
      'ticket': 'E-Ticket confirmation Seat 14A',
      'invoice': 'INVOICE #INV-2026-0091 Total Due \$480.00',
      'receipt': 'Official Receipt for Order #88210',
      'proof of payment': 'Proof of Payment — Ref 991204',
      'bank transfer': 'Bank Transfer Successful — Ref 554120',
    };

    for (final entry in highStakesSamples.entries) {
      test('classifies "${entry.key}" as protected with null expiresAt', () {
        final result = classifier.classify(
          rawText: entry.value,
          createdAt: baseDate,
        );

        expect(result.category, ScreenshotCategory.protected);
        expect(result.expiresAt, isNull);
        expect(result.matchedHighStakesKeyword, isNotNull);
      });
    }

    test('mixed-signal invoice with URL + 6-digit OTP code + date MUST stay protected', () {
      const text = '''
ACME Cloud Invoice #INV-9921
Pay online at https://billing.acme.example/inv/9921
Due Dec 30, 2026
Verification OTP code: 482910
''';
      final result = classifier.classify(rawText: text, createdAt: baseDate);

      expect(result.category, ScreenshotCategory.protected);
      expect(result.expiresAt, isNull);
      expect(result.matchedHighStakesKeyword, 'invoice');
      // Useful actions are still preserved for Vault inspection.
      expect(
        result.actions.any(
          (a) =>
              a.type == ExtractedActionType.url &&
              a.value == 'https://billing.acme.example/inv/9921',
        ),
        isTrue,
      );
      expect(
        result.actions.any(
          (a) => a.type == ExtractedActionType.copy && a.value == '482910',
        ),
        isTrue,
      );
    });

    test('boarding pass with flight date and check-in URL stays protected, never events', () {
      const text = '''
Boarding Pass — Gate C4
Departure: Dec 30, 2026 at 7:00 PM
Check in: www.flyexample.com/checkin
''';
      final result = classifier.classify(rawText: text, createdAt: baseDate);

      expect(result.category, ScreenshotCategory.protected);
      expect(result.expiresAt, isNull);
    });
  });

  group('All 7 categories classification', () {
    test('classifies codes (OTP / tracking / ref) with 7-day TTL', () {
      final result = classifier.classify(
        rawText: 'Your verification code is 482-910. Valid for 5 minutes.',
        createdAt: baseDate,
      );

      expect(result.category, ScreenshotCategory.codes);
      expect(result.expiresAt, DateTime.utc(2026, 12, 27, 10, 0));
      expect(result.actions, hasLength(1));
      expect(result.actions.first.type, ExtractedActionType.copy);
      expect(result.actions.first.value, '482910');
    });

    test('one-time password classifies as codes (7d), NOT credentials', () {
      final result = classifier.classify(
        rawText: 'Your One-Time Password (OTP) is 739201. Do not share.',
        createdAt: baseDate,
      );

      expect(result.category, ScreenshotCategory.codes);
      expect(result.expiresAt, DateTime.utc(2026, 12, 27, 10, 0));
      expect(result.actions.first.value, '739201');
    });

    test('classifies events with eventDate + 1d TTL', () {
      final result = classifier.classify(
        rawText: 'Design Sync on Dec 30, 2026 at 7:00 PM\nhttps://meet.example.com/sync',
        createdAt: baseDate,
      );

      expect(result.category, ScreenshotCategory.events);
      expect(result.eventDate, DateTime.utc(2026, 12, 30, 19, 0));
      expect(result.expiresAt, DateTime.utc(2026, 12, 31, 19, 0));
      expect(
        result.actions.any((a) => a.type == ExtractedActionType.calendar),
        isTrue,
      );
      expect(
        result.actions.any((a) => a.type == ExtractedActionType.url),
        isTrue,
      );
    });

    test('classifies links with 14-day TTL', () {
      final result = classifier.classify(
        rawText:
            'Read later: https://docs.flutter.dev/perf/rendering-performance',
        createdAt: baseDate,
      );

      expect(result.category, ScreenshotCategory.links);
      expect(result.expiresAt, DateTime.utc(2027, 1, 3, 10, 0));
      expect(result.actions, hasLength(1));
      expect(result.actions.first.type, ExtractedActionType.url);
    });

    test('classifies credentials (Wi-Fi / passwords) with null expiresAt', () {
      const multiLineWifi = '''
Studio Guest Wi-Fi
Network / SSID:
Studio_5G_Fast
Password:
Coffee&Pixels99
''';
      final result = classifier.classify(
        rawText: multiLineWifi,
        createdAt: baseDate,
      );

      expect(result.category, ScreenshotCategory.credentials);
      expect(result.expiresAt, isNull);
      expect(
        result.actions.map((a) => a.value),
        containsAll(<String>['Coffee&Pixels99', 'Studio_5G_Fast']),
      );
    });

    test('classifies readable prose passages as quotes with 30-day TTL', () {
      const quote =
          '"Simplicity is prerequisite for reliability." — Edsger Dijkstra. '
          'Software systems endure when unnecessary complexity is systematically removed.';
      final result = classifier.classify(rawText: quote, createdAt: baseDate);

      expect(result.category, ScreenshotCategory.quotes);
      expect(result.expiresAt, DateTime.utc(2027, 1, 19, 10, 0));
      expect(result.actions, isEmpty);
    });

    test('empty, null, non-Latin, and OCR garbage fall back cleanly to visuals (30d)', () {
      const visualInputs = <String?>[
        null,
        '',
        '    \n\t  ',
        'Menu',
        'こんにちは世界テスト画面キャプチャ',
        '||| /// ___ ### @@@ %%% 12 !? []',
      ];

      for (final input in visualInputs) {
        final result = classifier.classify(rawText: input, createdAt: baseDate);
        expect(
          result.category,
          ScreenshotCategory.visuals,
          reason: 'Expected visuals fallback for input: "$input"',
        );
        expect(result.actions, isEmpty);
        expect(result.expiresAt, DateTime.utc(2027, 1, 19, 10, 0));
      }
    });
  });

  group('URL extractor edge cases', () {
    test('normalizes www URLs, trims trailing punctuation, and rejects malformed URLs', () {
      const text = '''
Visit www.example.com/deals?ref=123, or (https://en.wikipedia.org/wiki/Flutter_(software)).
Duplicate: https://www.example.com/deals?ref=123
Bad links: http:// https:// www. https://invalid https://foo..bar/test
''';
      final actions = urlExtractor.extract(text);

      expect(actions.map((a) => a.value), [
        'https://www.example.com/deals?ref=123',
        'https://en.wikipedia.org/wiki/Flutter_(software)',
      ]);
      expect(actions.first.label, 'Open example.com');
    });
  });

  group('Code extractor false-positive resistance', () {
    test(
      'ignores random numbers far from OTP/ref keywords, years, and currency',
      () {
        const noisy = '''
The gallery exhibition features 12450 visitors and 482910 brushstrokes.
Total budget: \$4500.00 across 12 rooms. Copyright 2026 Studio Arts.
The dress code is smart casual for the evening gala hosted at the grand ballroom near avenue 994411.
''';
        expect(codeExtractor.extract(noisy), isEmpty);
      },
    );

    test('extracts reverse-ordered OTP, two-line OTP, and alphanumeric tracking IDs', () {
      const text = '''
819204 is your security code
Tracking #: TRK-884920
Verification Code:
551 902
''';
      final values = codeExtractor.extract(text).map((a) => a.value).toList();
      expect(values, containsAll(<String>['819204', 'TRK-884920', '551902']));
    });
  });

  group('Credential extractor single-line and multi-line layouts', () {
    test('extracts inline SSID and Password on the same line', () {
      final result = credentialExtractor.extract(
        'Wi-Fi SSID: CafeNorth Password: Espresso2026!',
      );
      expect(result.isCredential, isTrue);
      expect(
        result.actions.map((a) => a.value),
        containsAll(<String>['Espresso2026!', 'CafeNorth']),
      );
    });

    test('handles empty label line followed by another header without swallowing header', () {
      const text = '''
Wi-Fi
SSID:
Password:
RealPass123
''';
      final result = credentialExtractor.extract(text);
      expect(result.isCredential, isTrue);
      expect(result.actions.map((a) => a.value), ['RealPass123']);
    });
  });

  group(
    'Date/Time extractor formats, relative dates, missing years & leap years',
    () {
      test('parses Dec 30, 12/30/2026, 30/12/2026, ISO, and 7:00 PM', () {
        final dec30 = dateTimeExtractor.extract(
          'Dinner on Dec 30 at 7:00 PM',
          referenceDate: DateTime.utc(2026, 12, 20),
        );
        expect(dec30.primaryEventDate, DateTime.utc(2026, 12, 30, 19, 0));

        final slashUs = dateTimeExtractor.extract(
          'Launch date 12/30/2026',
          referenceDate: baseDate,
        );
        expect(slashUs.primaryEventDate, DateTime.utc(2026, 12, 30, 9, 0));

        final slashEu = dateTimeExtractor.extract(
          'Launch date 30/12/2026',
          referenceDate: baseDate,
        );
        expect(slashEu.primaryEventDate, DateTime.utc(2026, 12, 30, 9, 0));

        final iso = dateTimeExtractor.extract(
          'Reminder: 2026-12-30 at 19:30',
          referenceDate: baseDate,
        );
        expect(iso.primaryEventDate, DateTime.utc(2026, 12, 30, 19, 30));

        final timeOnly = dateTimeExtractor.extract(
          'Standup at 7:00 PM',
          referenceDate: DateTime.utc(2026, 12, 20, 8, 0),
        );
        expect(timeOnly.primaryEventDate, DateTime.utc(2026, 12, 20, 19, 0));
      });

      test('resolves missing year across Dec -> Jan year boundary', () {
        final nextYear = dateTimeExtractor.extract(
          'Dentist appointment Jan 5 at 10:30 AM',
          referenceDate: DateTime.utc(2026, 12, 28, 12, 0),
        );
        expect(nextYear.primaryEventDate, DateTime.utc(2027, 1, 5, 10, 30));
      });

      test('resolves relative Tomorrow accurately with timezone offsets & leap years', () {
        // 2026-12-30 23:30 in UTC-05:00 is 2026-12-31 04:30 UTC.
        // "Tomorrow at 7:00 PM" in UTC-05:00 must be 2026-12-31 19:00 -05:00 = 2027-01-01 00:00 UTC.
        const estOffset = Duration(hours: -5);
        final lateNightEstUtc = DateTime.utc(2026, 12, 31, 4, 30);

        final result = dateTimeExtractor.extract(
          'Party Tomorrow at 7:00 PM',
          referenceDate: lateNightEstUtc,
          timezoneOffset: estOffset,
        );
        expect(result.primaryEventDate, DateTime.utc(2027, 1, 1, 0, 0));

        // Leap year: Feb 28, 2028 -> Tomorrow is Feb 29, 2028.
        final leapTomorrow = dateTimeExtractor.extract(
          'Leap day meetup Tomorrow',
          referenceDate: DateTime.utc(2028, 2, 28, 12, 0),
        );
        expect(leapTomorrow.primaryEventDate, DateTime.utc(2028, 2, 29, 9, 0));

        // Non-leap year: Feb 28, 2026 -> Tomorrow is Mar 1, 2026.
        final nonLeapTomorrow = dateTimeExtractor.extract(
          'Meetup Tomorrow',
          referenceDate: DateTime.utc(2026, 2, 28, 12, 0),
        );
        expect(
          nonLeapTomorrow.primaryEventDate,
          DateTime.utc(2026, 3, 1, 9, 0),
        );
      });

      test(
        'rejects invalid calendar dates like Feb 29 on non-leap year 2026',
        () {
          final invalidIso = dateTimeExtractor.extract(
            'Meeting on 2026-02-29',
            referenceDate: baseDate,
          );
          expect(invalidIso.primaryEventDate, isNull);

          final invalidNamed = dateTimeExtractor.extract(
            'Meeting on Feb 29, 2026',
            referenceDate: baseDate,
          );
          expect(invalidNamed.primaryEventDate, isNull);

          final validLeap = dateTimeExtractor.extract(
            'Meeting on Feb 29, 2028',
            referenceDate: baseDate,
          );
          expect(validLeap.primaryEventDate, DateTime.utc(2028, 2, 29, 9, 0));
        },
      );
    },
  );

  group('TtlCalculator leap years, timezone offsets, pinned overrides & past events', () {
    test('pinned override ALWAYS returns null regardless of category', () {
      for (final category in ScreenshotCategory.values) {
        final expiry = ttlCalculator.computeExpiresAt(
          category: category,
          createdAt: baseDate,
          eventDate: DateTime.utc(2026, 12, 1),
          isPinned: true,
        );
        expect(expiry, isNull);
      }
    });

    test('past event dates expire at eventDate + 1d (already expired)', () {
      final pastEvent = DateTime.utc(2026, 12, 1, 18, 0);
      final expiry = ttlCalculator.computeExpiresAt(
        category: ScreenshotCategory.events,
        createdAt: DateTime.utc(2026, 12, 20, 10, 0),
        eventDate: pastEvent,
      );
      expect(expiry, DateTime.utc(2026, 12, 2, 18, 0));
      expect(expiry!.isBefore(baseDate), isTrue);
    });

    test('events without concrete eventDate fall back to 14d TTL', () {
      final expiry = ttlCalculator.computeExpiresAt(
        category: ScreenshotCategory.events,
        createdAt: baseDate,
        eventDate: null,
      );
      expect(expiry, DateTime.utc(2027, 1, 3, 10, 0));
    });

    test(
      'handles leap year transitions and explicit timezone offsets accurately',
      () {
        // Leap year: 2028-02-28 + 1d = 2028-02-29
        expect(
          ttlCalculator.computeExpiresAt(
            category: ScreenshotCategory.events,
            createdAt: DateTime.utc(2028, 2, 20),
            eventDate: DateTime.utc(2028, 2, 28, 19, 0),
          ),
          DateTime.utc(2028, 2, 29, 19, 0),
        );

        // Non-leap year: 2026-02-28 + 1d = 2026-03-01
        expect(
          ttlCalculator.computeExpiresAt(
            category: ScreenshotCategory.events,
            createdAt: DateTime.utc(2026, 2, 20),
            eventDate: DateTime.utc(2026, 2, 28, 19, 0),
          ),
          DateTime.utc(2026, 3, 1, 19, 0),
        );

        // Timezone offset (+08:00): 2028-02-28 23:00+08:00 (= 2028-02-28 15:00Z) + 1d
        // -> 2028-02-29 23:00+08:00 (= 2028-02-29 15:00Z).
        const sgOffset = Duration(hours: 8);
        final expiryTz = ttlCalculator.computeExpiresAt(
          category: ScreenshotCategory.events,
          createdAt: DateTime.utc(2028, 2, 20, 15, 0),
          eventDate: DateTime.utc(2028, 2, 28, 15, 0),
          timezoneOffset: sgOffset,
        );
        expect(expiryTz, DateTime.utc(2028, 2, 29, 15, 0));
      },
    );

    test(
      'honors custom ruleOverrides including never-expire null override',
      () {
        final neverLinks = ttlCalculator.computeExpiresAt(
          category: ScreenshotCategory.links,
          createdAt: baseDate,
          ruleOverrides: const <ScreenshotCategory, int?>{
            ScreenshotCategory.links: null,
          },
        );
        expect(neverLinks, isNull);

        final customCodes = ttlCalculator.computeExpiresAt(
          category: ScreenshotCategory.codes,
          createdAt: baseDate,
          ruleOverrides: const <ScreenshotCategory, int?>{
            ScreenshotCategory.codes: 3,
          },
        );
        expect(customCodes, DateTime.utc(2026, 12, 23, 10, 0));
      },
    );
  });
}
