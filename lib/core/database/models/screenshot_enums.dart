import 'dart:convert';

/// OCR processing lifecycle state for a screenshot record.
enum OcrStatus {
  pending('pending'),
  done('done'),
  failed('failed'),
  deferredIcloud('deferred_icloud');

  const OcrStatus(this.dbValue);

  final String dbValue;

  static OcrStatus fromDb(String value) {
    return OcrStatus.values.firstWhere(
      (status) => status.dbValue == value,
      orElse: () => OcrStatus.pending,
    );
  }
}

/// Deterministic screenshot classification categories.
enum ScreenshotCategory {
  codes('codes', 'Codes', 7),
  events('events', 'Events', 14),
  links('links', 'Links', 14),
  credentials('credentials', 'Credentials', null),
  protected('protected', 'Protected', null),
  quotes('quotes', 'Quotes', 30),
  visuals('visuals', 'Visuals', 30);

  const ScreenshotCategory(this.dbValue, this.displayName, this.defaultTtlDays);

  final String dbValue;
  final String displayName;

  /// Default auto-expiration lifespan in days (`null` = never expires).
  final int? defaultTtlDays;

  static ScreenshotCategory fromDb(String value) {
    return ScreenshotCategory.values.firstWhere(
      (category) => category.dbValue == value,
      orElse: () => ScreenshotCategory.visuals,
    );
  }
}

/// User review lifecycle state for a screenshot.
enum ScreenshotStatus {
  active('active'),
  pinned('pinned'),
  queuedForDelete('queued_for_delete');

  const ScreenshotStatus(this.dbValue);

  final String dbValue;

  static ScreenshotStatus fromDb(String value) {
    return ScreenshotStatus.values.firstWhere(
      (status) => status.dbValue == value,
      orElse: () => ScreenshotStatus.active,
    );
  }
}

/// Supported extracted action chip types.
enum ExtractedActionType {
  url('url'),
  calendar('calendar'),
  copy('copy');

  const ExtractedActionType(this.jsonValue);

  final String jsonValue;

  static ExtractedActionType fromJson(String value) {
    return ExtractedActionType.values.firstWhere(
      (type) => type.jsonValue == value,
      orElse: () => ExtractedActionType.copy,
    );
  }
}

/// An actionable item extracted on-device from OCR text (`{type, label, value}`).
class ExtractedAction {
  const ExtractedAction({
    required this.type,
    required this.label,
    required this.value,
  });

  factory ExtractedAction.fromJson(Map<String, dynamic> json) {
    return ExtractedAction(
      type: ExtractedActionType.fromJson(json['type'] as String? ?? 'copy'),
      label: json['label'] as String? ?? '',
      value: json['value'] as String? ?? '',
    );
  }

  final ExtractedActionType type;
  final String label;
  final String value;

  Map<String, dynamic> toJson() => <String, dynamic>{
    'type': type.jsonValue,
    'label': label,
    'value': value,
  };

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other is ExtractedAction &&
            other.type == type &&
            other.label == label &&
            other.value == value);
  }

  @override
  int get hashCode => Object.hash(type, label, value);

  @override
  String toString() =>
      'ExtractedAction(type: ${type.jsonValue}, label: $label, value: $value)';
}

/// Serializes extracted actions into the `extracted_actions_json` text column.
String encodeExtractedActions(List<ExtractedAction> actions) {
  return jsonEncode(actions.map((action) => action.toJson()).toList());
}

/// Deserializes `extracted_actions_json`, safely falling back to an empty list
/// on blank or malformed JSON.
List<ExtractedAction> decodeExtractedActions(String? rawJson) {
  if (rawJson == null || rawJson.trim().isEmpty) {
    return const <ExtractedAction>[];
  }
  try {
    final decoded = jsonDecode(rawJson);
    if (decoded is! List) {
      return const <ExtractedAction>[];
    }
    return decoded
        .whereType<Map<String, dynamic>>()
        .map(ExtractedAction.fromJson)
        .where((action) => action.value.trim().isNotEmpty)
        .toList(growable: false);
  } on FormatException {
    return const <ExtractedAction>[];
  }
}
