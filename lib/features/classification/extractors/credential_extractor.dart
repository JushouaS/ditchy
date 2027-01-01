import '../../../core/database/models/screenshot_enums.dart';

/// Extraction output for Wi-Fi / password / credential screenshots.
class CredentialExtractionResult {
  const CredentialExtractionResult({
    required this.isCredential,
    required this.actions,
  });

  final bool isCredential;
  final List<ExtractedAction> actions;
}

/// Extracts single-line and multi-line Wi-Fi credentials, passwords, passcodes,
/// and recovery keys from OCR text.
class CredentialExtractor {
  const CredentialExtractor();

  static final RegExp _credentialContextRegex = RegExp(
    r'\b(wi-?fi|ssid|password|passcode|passphrase|wpa2?|wpa3|recovery\s+(?:key|code)|backup\s+codes?|api\s+key)\b',
    caseSensitive: false,
  );

  static final RegExp _wifiContextRegex = RegExp(
    r'\b(wi-?fi|ssid|wpa2?|wpa3|hotspot|guest\s+network)\b',
    caseSensitive: false,
  );

  // Same-line label: value patterns for password/passcode/passphrase/key.
  static final RegExp _sameLinePasswordRegex = RegExp(
    r'\b(wi-?fi\s+password|password|passcode|passphrase|pwd|pass|security\s+key|recovery\s+key)\b\s*[:=\-]\s*([^\r\n]+)',
    caseSensitive: false,
  );

  static final RegExp _sameLineSsidRegex = RegExp(
    r'\b(ssid|wi-?fi(?:\s+name)?|network(?:\s+name)?)\b\s*[:=\-]\s*([^\r\n]+)',
    caseSensitive: false,
  );

  // Standalone label lines whose value sits on the immediately following line.
  static final RegExp _headerOnlyPasswordLine = RegExp(
    r'^\s*(?:wi-?fi\s+password|password|passcode|passphrase|pwd|pass|security\s+key|recovery\s+key)\s*[:=\-]?\s*$',
    caseSensitive: false,
  );

  static final RegExp _headerOnlySsidLine = RegExp(
    r'^\s*(?:ssid|wi-?fi\s+name|network(?:\s*/\s*ssid|\s+name)?)\s*[:=\-]?\s*$',
    caseSensitive: false,
  );

  // Matches another known field label so next-line lookahead does not swallow
  // an adjacent label when a field is empty.
  static final RegExp _anyFieldHeader = RegExp(
    r'^\s*(?:ssid|wi-?fi|network|password|passcode|passphrase|pwd|username|user|email|security|encryption)\b.*[:=\-]?\s*$',
    caseSensitive: false,
  );

  static final RegExp _oneTimePasswordRegex = RegExp(
    r'\bone[\s-]?time\s+(?:password|passcode)\b',
    caseSensitive: false,
  );

  /// Extracts Wi-Fi / password actions, supporting both single-line and
  /// multi-line layouts (e.g., `Password:\nSecret123`).
  CredentialExtractionResult extract(String text) {
    final scrubbed = text.replaceAll(_oneTimePasswordRegex, 'otp');
    if (scrubbed.trim().isEmpty ||
        !_credentialContextRegex.hasMatch(scrubbed)) {
      return const CredentialExtractionResult(
        isCredential: false,
        actions: <ExtractedAction>[],
      );
    }

    final isWifi = _wifiContextRegex.hasMatch(scrubbed);
    final actions = <ExtractedAction>[];
    final seenValues = <String>{};

    void addAction(String label, String rawValue) {
      final cleaned = _cleanCredentialValue(rawValue);
      if (cleaned.length < 3) {
        return;
      }
      if (!seenValues.add(cleaned)) {
        return;
      }
      actions.add(
        ExtractedAction(
          type: ExtractedActionType.copy,
          label: label,
          value: cleaned,
        ),
      );
    }

    final lines = scrubbed.split(RegExp(r'\r?\n'));

    // Pass 1: Extract passwords first (highest user utility in action chips).
    for (var i = 0; i < lines.length; i++) {
      final line = lines[i];

      final sameLine = _sameLinePasswordRegex.firstMatch(line);
      if (sameLine != null) {
        final rawValue = _stripInlinePeerField(sameLine.group(2)!);
        addAction(isWifi ? 'Copy Wi-Fi password' : 'Copy password', rawValue);
        continue;
      }

      if (_headerOnlyPasswordLine.hasMatch(line)) {
        final nextValue = _findNextValueLine(lines, i + 1);
        if (nextValue != null) {
          addAction(
            isWifi ? 'Copy Wi-Fi password' : 'Copy password',
            nextValue,
          );
        }
      }
    }

    // Pass 2: Extract SSID / network name when in a Wi-Fi context.
    if (isWifi) {
      for (var i = 0; i < lines.length; i++) {
        final line = lines[i];

        final sameLine = _sameLineSsidRegex.firstMatch(line);
        if (sameLine != null) {
          final rawValue = _stripInlinePeerField(sameLine.group(2)!);
          addAction('Copy Wi-Fi SSID', rawValue);
          continue;
        }

        if (_headerOnlySsidLine.hasMatch(line)) {
          final nextValue = _findNextValueLine(lines, i + 1);
          if (nextValue != null) {
            addAction('Copy Wi-Fi SSID', nextValue);
          }
        }
      }
    }

    return CredentialExtractionResult(
      isCredential: true,
      actions: List<ExtractedAction>.unmodifiable(actions),
    );
  }

  String? _findNextValueLine(List<String> lines, int startIndex) {
    for (var j = startIndex; j < lines.length && j <= startIndex + 1; j++) {
      final candidate = lines[j].trim();
      if (candidate.isEmpty) {
        continue;
      }
      if (_anyFieldHeader.hasMatch(candidate) && candidate.endsWith(':')) {
        return null;
      }
      return candidate;
    }
    return null;
  }

  String _stripInlinePeerField(String value) {
    // Handle inline delimiters like "SSID: CafeNet | Password: secret" or
    // "SSID: CafeNet Password: secret".
    final split = value.split(
      RegExp(
        r'\s*\|\s*|\s+(?=(?:wi-?fi\s+password|password|passcode|passphrase|pwd|pass|ssid|network)\s*[:=\-])',
        caseSensitive: false,
      ),
    );
    return split.first.trim();
  }

  String _cleanCredentialValue(String raw) {
    var cleaned = raw.trim();
    if ((cleaned.startsWith('"') && cleaned.endsWith('"')) ||
        (cleaned.startsWith("'") && cleaned.endsWith("'"))) {
      if (cleaned.length >= 2) {
        cleaned = cleaned.substring(1, cleaned.length - 1).trim();
      }
    }
    return cleaned;
  }
}
