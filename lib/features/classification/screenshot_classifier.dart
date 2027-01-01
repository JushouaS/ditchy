import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/models/screenshot_enums.dart';
import 'extractors/code_extractor.dart';
import 'extractors/credential_extractor.dart';
import 'extractors/date_time_extractor.dart';
import 'extractors/url_extractor.dart';
import 'high_stakes_detector.dart';
import 'models/classification_result.dart';
import 'ttl_calculator.dart';

/// Deterministic, 100% pure-Dart screenshot classifier & action extractor.
///
/// Precedence:
/// 1. High-Stakes Safety Net (`protected`, `expiresAt = null`) — evaluated FIRST.
/// 2. Credentials (`credentials`, default `expiresAt = null`).
/// 3. Codes (`codes`, default 7d).
/// 4. Events (`events`, `eventDate + 1d` or fallback 14d).
/// 5. Links (`links`, default 14d).
/// 6. Quotes (`quotes`, default 30d) for substantial readable Latin prose.
/// 7. Visuals (`visuals`, default 30d) fallback for empty / non-Latin / noisy OCR.
class ScreenshotClassifier {
  const ScreenshotClassifier({
    this.highStakesDetector = const HighStakesDetector(),
    this.urlExtractor = const UrlExtractor(),
    this.dateTimeExtractor = const DateTimeExtractor(),
    this.codeExtractor = const CodeExtractor(),
    this.credentialExtractor = const CredentialExtractor(),
    this.ttlCalculator = const TtlCalculator(),
  });

  final HighStakesDetector highStakesDetector;
  final UrlExtractor urlExtractor;
  final DateTimeExtractor dateTimeExtractor;
  final CodeExtractor codeExtractor;
  final CredentialExtractor credentialExtractor;
  final TtlCalculator ttlCalculator;

  static final RegExp _latinLetterRegex = RegExp(r'[A-Za-z\u00C0-\u024F]');
  static final RegExp _latinWordRegex = RegExp(r'[A-Za-z\u00C0-\u024F]{2,}');
  static final RegExp _quoteMarkerRegex = RegExp(r'["“”]');
  static final RegExp _otpFallbackRegex = RegExp(
    r'\b(one[\s-]?time\s+(?:password|passcode|code)|verification\s+code|security\s+code|2fa)\b',
    caseSensitive: false,
  );

  /// Classifies [rawText] captured at [createdAt], returning category,
  /// deduplicated actions, and computed expiration timestamp.
  ClassificationResult classify({
    required String? rawText,
    required DateTime createdAt,
    bool isPinned = false,
    Map<ScreenshotCategory, int?>? ruleOverrides,
    Duration? timezoneOffset,
  }) {
    final text = rawText?.trim() ?? '';
    if (text.isEmpty) {
      return ClassificationResult(
        category: ScreenshotCategory.visuals,
        actions: const <ExtractedAction>[],
        expiresAt: ttlCalculator.computeExpiresAt(
          category: ScreenshotCategory.visuals,
          createdAt: createdAt,
          isPinned: isPinned,
          ruleOverrides: ruleOverrides,
          timezoneOffset: timezoneOffset,
        ),
      );
    }

    // Step 1: High-Stakes Safety Net MUST be evaluated FIRST.
    final highStakesKeyword = highStakesDetector.detectKeyword(text);

    // Run all structured extractors so helpful action chips are available
    // across all categories (including protected documents like boarding passes).
    final urlActions = urlExtractor.extract(text);
    final dateResult = dateTimeExtractor.extract(
      text,
      referenceDate: createdAt,
      timezoneOffset: timezoneOffset,
    );
    final codeActions = codeExtractor.extract(text);
    final credentialResult = credentialExtractor.extract(text);

    final ScreenshotCategory category;
    final List<ExtractedAction> orderedActions;

    if (highStakesKeyword != null) {
      category = ScreenshotCategory.protected;
      orderedActions = _dedupeActions([
        ...urlActions,
        ...dateResult.actions,
        ...codeActions,
      ]);
    } else if (credentialResult.isCredential) {
      category = ScreenshotCategory.credentials;
      orderedActions = _dedupeActions([
        ...credentialResult.actions,
        ...urlActions,
      ]);
    } else if (codeActions.isNotEmpty || _otpFallbackRegex.hasMatch(text)) {
      category = ScreenshotCategory.codes;
      orderedActions = _dedupeActions([...codeActions, ...urlActions]);
    } else if (dateResult.primaryEventDate != null) {
      category = ScreenshotCategory.events;
      orderedActions = _dedupeActions([...dateResult.actions, ...urlActions]);
    } else if (urlActions.isNotEmpty) {
      category = ScreenshotCategory.links;
      orderedActions = _dedupeActions(urlActions);
    } else if (_looksLikeQuoteOrNote(text)) {
      category = ScreenshotCategory.quotes;
      orderedActions = const <ExtractedAction>[];
    } else {
      category = ScreenshotCategory.visuals;
      orderedActions = const <ExtractedAction>[];
    }

    final expiresAt = ttlCalculator.computeExpiresAt(
      category: category,
      createdAt: createdAt,
      eventDate: category == ScreenshotCategory.events
          ? dateResult.primaryEventDate
          : null,
      isPinned: isPinned,
      ruleOverrides: ruleOverrides,
      timezoneOffset: timezoneOffset,
    );

    return ClassificationResult(
      category: category,
      actions: orderedActions,
      expiresAt: expiresAt,
      eventDate: dateResult.primaryEventDate,
      matchedHighStakesKeyword: highStakesKeyword,
    );
  }

  bool _looksLikeQuoteOrNote(String text) {
    final compact = text.replaceAll(RegExp(r'\s+'), '');
    if (compact.isEmpty) {
      return false;
    }

    final latinLetters = _latinLetterRegex.allMatches(text).length;
    final latinRatio = latinLetters / compact.length;

    // Non-Latin-only or symbol-heavy OCR garbage falls back cleanly to visuals.
    if (latinRatio < 0.55) {
      return false;
    }

    final words = _latinWordRegex.allMatches(text).toList(growable: false);
    if (words.length >= 7 && latinLetters >= 35) {
      return true;
    }
    if (_quoteMarkerRegex.hasMatch(text) && words.length >= 4) {
      return true;
    }
    return false;
  }

  List<ExtractedAction> _dedupeActions(List<ExtractedAction> actions) {
    final result = <ExtractedAction>[];
    final seen = <String>{};
    for (final action in actions) {
      final key = '${action.type.jsonValue}:${action.value.toLowerCase()}';
      if (seen.add(key)) {
        result.add(action);
      }
    }
    return List<ExtractedAction>.unmodifiable(result);
  }
}

final screenshotClassifierProvider = Provider<ScreenshotClassifier>((ref) {
  return const ScreenshotClassifier();
});
