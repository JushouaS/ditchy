/// Evaluates the High-Stakes Safety Net FIRST before any other classification.
///
/// Any screenshot matching high-stakes identity, travel, or financial keywords
/// MUST bypass 7-day expiry and classify as `protected` (`expiresAt = null`).
class HighStakesDetector {
  const HighStakesDetector();

  static final List<_KeywordRule> _rules = <_KeywordRule>[
    _KeywordRule(
      label: 'passport',
      pattern: RegExp(r'\bpassport\b', caseSensitive: false),
    ),
    _KeywordRule(
      label: 'national id',
      pattern: RegExp(
        r'\bnational\s+(?:id|identity)(?:\s+(?:card|no|number))?\b',
        caseSensitive: false,
      ),
    ),
    _KeywordRule(
      label: "driver's license",
      pattern: RegExp(
        r"\bdriver(?:['’]s|s)?\s+licen[cs]e\b|\bdriving\s+licen[cs]e\b",
        caseSensitive: false,
      ),
    ),
    _KeywordRule(
      label: 'boarding pass',
      pattern: RegExp(r'\bboarding\s+pass\b', caseSensitive: false),
    ),
    _KeywordRule(
      label: 'ticket',
      pattern: RegExp(r'\b(?:e-?ticket|tickets?)\b', caseSensitive: false),
    ),
    _KeywordRule(
      label: 'invoice',
      pattern: RegExp(r'\binvoices?\b', caseSensitive: false),
    ),
    _KeywordRule(
      label: 'receipt',
      pattern: RegExp(r'\breceipts?\b', caseSensitive: false),
    ),
    _KeywordRule(
      label: 'proof of payment',
      pattern: RegExp(r'\bproof\s+of\s+payment\b', caseSensitive: false),
    ),
    _KeywordRule(
      label: 'bank transfer',
      pattern: RegExp(r'\b(?:bank|wire)\s+transfer\b', caseSensitive: false),
    ),
  ];

  /// Returns the matched high-stakes keyword label, or `null` if none matched.
  String? detectKeyword(String text) {
    if (text.trim().isEmpty) {
      return null;
    }
    for (final rule in _rules) {
      if (rule.pattern.hasMatch(text)) {
        return rule.label;
      }
    }
    return null;
  }
}

class _KeywordRule {
  const _KeywordRule({required this.label, required this.pattern});

  final String label;
  final RegExp pattern;
}
