import '../../../core/database/models/screenshot_enums.dart';

/// Extracts OTP, verification, tracking, order, and reference codes strictly
/// when anchored near relevant keywords to prevent false positives on arbitrary
/// numbers.
class CodeExtractor {
  const CodeExtractor();

  // Keyword anchor immediately before a numeric OTP/ref/tracking/order code
  // (up to 40 chars away, without crossing blank lines).
  static final RegExp _keywordBeforeNumericCode = RegExp(
    r'\b(otp|one[\s-]?time(?:\s+(?:code|pin|password))?|verification\s+code|security\s+code|auth(?:entication)?\s+code|login\s+code|2fa|confirmation\s+(?:code|no|number)|tracking(?:\s+(?:no|number|id|code))?|order(?:\s+(?:no|number|id|#))?|ref(?:erence)?(?:\s+(?:no|number|id|code|#))?|code)\b[^\n]{0,36}?(?<![\$\€\£\¥\d/])(?<!\d[.,])(\d{3}[\s-]\d{3}|\d{4,8})(?![\d/%])(?![.,]\d)',
    caseSensitive: false,
  );

  // Numeric code shortly before an explicit code keyword on the same line
  // (e.g., "482910 is your verification code").
  static final RegExp _numericCodeBeforeKeyword = RegExp(
    r'(?<![\$\€\£\¥\d/])(?<!\d[.,])(\d{3}[\s-]\d{3}|\d{4,8})(?![\d/%])(?![.,]\d)[^\n]{0,30}\b(is\s+your\s+(?:otp|verification|security|login|one[\s-]?time)?\s*code|otp|verification\s+code|security\s+code|2fa\s+code)\b',
    caseSensitive: false,
  );

  // Alphanumeric tracking / order / reference IDs containing at least two
  // digits (e.g. "Tracking #: TRK-884920", "Ref: AB92841").
  static final RegExp _keywordBeforeAlphaNumRef = RegExp(
    r'\b(tracking(?:\s+(?:no|number|id|#))?|order(?:\s+(?:no|number|id|#))?|ref(?:erence)?(?:\s+(?:no|number|id|#))?|confirmation(?:\s+(?:no|number|code|#))?)\s*(?:[:#=-]|\bis\b)\s*([A-Z]{1,6}[-_]?[A-Z0-9-]{4,16})\b',
    caseSensitive: false,
  );

  static final RegExp _nextLineKeyword = RegExp(
    r'^\s*(otp|verification\s+code|security\s+code|one[\s-]?time\s+code|tracking(?:\s+(?:no|number|id))?|order(?:\s+(?:no|number|id))?|ref(?:erence)?(?:\s+(?:no|number|code))?|code)\s*[:#-]?\s*$',
    caseSensitive: false,
  );

  static final RegExp _standaloneNumericLine = RegExp(
    r'^\s*(\d{4,8}|\d{3}[\s-]\d{3})\s*$',
  );

  /// Extracts deduplicated copy actions for OTP / tracking / reference codes.
  List<ExtractedAction> extract(String text) {
    if (text.trim().isEmpty) {
      return const <ExtractedAction>[];
    }

    final actions = <ExtractedAction>[];
    final seenValues = <String>{};

    void addCode(String rawKeyword, String rawCode) {
      final normalized = rawCode.replaceAll(RegExp(r'[\s-]+'), '');
      if (normalized.isEmpty) {
        return;
      }

      // Reject pure year numbers unless tightly prefixed by explicit OTP/code
      // keyword with colon/is syntax (e.g. avoid "Order placed 2026").
      if (_looksLikeBareYear(normalized) &&
          !_isExplicitOtpKeyword(rawKeyword)) {
        return;
      }

      if (!seenValues.add(normalized.toUpperCase())) {
        return;
      }

      actions.add(
        ExtractedAction(
          type: ExtractedActionType.copy,
          label: _buildLabel(rawKeyword, normalized),
          value: normalized,
        ),
      );
    }

    // 1. Same-line keyword -> numeric code.
    for (final match in _keywordBeforeNumericCode.allMatches(text)) {
      final keyword = match.group(1)!;
      final code = match.group(2)!;
      addCode(keyword, code);
    }

    // 2. Same-line numeric code -> keyword ("482910 is your verification code").
    for (final match in _numericCodeBeforeKeyword.allMatches(text)) {
      final code = match.group(1)!;
      final keyword = match.group(2)!;
      addCode(keyword, code);
    }

    // 3. Same-line tracking/order/reference alphanumeric IDs.
    for (final match in _keywordBeforeAlphaNumRef.allMatches(text)) {
      final keyword = match.group(1)!;
      final candidate = match.group(2)!;
      final digitCount = RegExp(r'\d').allMatches(candidate).length;
      if (digitCount < 2) {
        continue;
      }
      if (!seenValues.add(candidate.toUpperCase())) {
        continue;
      }
      actions.add(
        ExtractedAction(
          type: ExtractedActionType.copy,
          label: _buildLabel(keyword, candidate),
          value: candidate,
        ),
      );
    }

    // 4. Two-line label -> standalone code ("Verification Code:\n482 910").
    final lines = text.split(RegExp(r'\r?\n'));
    for (var i = 0; i < lines.length - 1; i++) {
      final labelMatch = _nextLineKeyword.firstMatch(lines[i]);
      if (labelMatch == null) {
        continue;
      }
      final nextLine = lines[i + 1];
      final codeMatch = _standaloneNumericLine.firstMatch(nextLine);
      if (codeMatch != null) {
        addCode(labelMatch.group(1)!, codeMatch.group(1)!);
      }
    }

    return List<ExtractedAction>.unmodifiable(actions);
  }

  bool _looksLikeBareYear(String digits) {
    if (digits.length != 4) {
      return false;
    }
    final year = int.tryParse(digits);
    return year != null && year >= 1990 && year <= 2099;
  }

  bool _isExplicitOtpKeyword(String keyword) {
    final lower = keyword.toLowerCase();
    return lower.contains('otp') ||
        lower.contains('verification') ||
        lower.contains('security') ||
        lower.contains('2fa') ||
        lower.contains('one');
  }

  String _buildLabel(String keyword, String value) {
    final lower = keyword.toLowerCase();
    if (lower.contains('tracking')) {
      return 'Copy tracking $value';
    }
    if (lower.contains('order')) {
      return 'Copy order $value';
    }
    if (lower.contains('ref')) {
      return 'Copy ref $value';
    }
    if (lower.contains('otp') ||
        lower.contains('verification') ||
        lower.contains('2fa')) {
      return 'Copy OTP $value';
    }
    return 'Copy code $value';
  }
}
