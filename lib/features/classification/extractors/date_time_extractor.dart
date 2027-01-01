import '../../../core/database/models/screenshot_enums.dart';

/// Parsed date/time signal along with its generated calendar action.
class DateTimeExtractionResult {
  const DateTimeExtractionResult({
    required this.actions,
    required this.primaryEventDate,
  });

  final List<ExtractedAction> actions;
  final DateTime? primaryEventDate;
}

/// Pure-Dart date & time extractor supporting ISO dates, month names (with or
/// without years), slash dates, 12h/24h times, relative dates (`Today`,
/// `Tomorrow`), leap-year validation, and explicit timezone offsets.
class DateTimeExtractor {
  const DateTimeExtractor();

  static const Map<String, int> _monthMap = <String, int>{
    'jan': 1,
    'january': 1,
    'feb': 2,
    'february': 2,
    'mar': 3,
    'march': 3,
    'apr': 4,
    'april': 4,
    'may': 5,
    'jun': 6,
    'june': 6,
    'jul': 7,
    'july': 7,
    'aug': 8,
    'august': 8,
    'sep': 9,
    'sept': 9,
    'september': 9,
    'oct': 10,
    'october': 10,
    'nov': 11,
    'november': 11,
    'dec': 12,
    'december': 12,
  };

  static const List<String> _shortMonths = <String>[
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];

  static final RegExp _isoDateRegex = RegExp(
    r'\b(20\d{2})-(0?[1-9]|1[0-2])-(0?[1-9]|[12]\d|3[01])\b',
  );

  static final RegExp _monthFirstRegex = RegExp(
    r'\b(Jan(?:uary)?|Feb(?:ruary)?|Mar(?:ch)?|Apr(?:il)?|May|Jun(?:e)?|Jul(?:y)?|Aug(?:ust)?|Sep(?:t|tember)?|Oct(?:ober)?|Nov(?:ember)?|Dec(?:ember)?)\.?\s+(\d{1,2})(?:st|nd|rd|th)?(?:(?:,?\s+|\s+)(20\d{2}))?\b',
    caseSensitive: false,
  );

  static final RegExp _dayFirstRegex = RegExp(
    r'\b(\d{1,2})(?:st|nd|rd|th)?\s+(Jan(?:uary)?|Feb(?:ruary)?|Mar(?:ch)?|Apr(?:il)?|May|Jun(?:e)?|Jul(?:y)?|Aug(?:ust)?|Sep(?:t|tember)?|Oct(?:ober)?|Nov(?:ember)?|Dec(?:ember)?)\.?(?:(?:,?\s+|\s+)(20\d{2}))?\b',
    caseSensitive: false,
  );

  static final RegExp _slashDateRegex = RegExp(
    r'\b(\d{1,2})/(\d{1,2})/(\d{2,4})\b',
  );

  static final RegExp _relativeDateRegex = RegExp(
    r'\b(tomorrow|today)\b',
    caseSensitive: false,
  );

  static final RegExp _time12hRegex = RegExp(
    r'\b(1[0-2]|0?[1-9])(?::([0-5]\d))?\s*(am|pm)\b',
    caseSensitive: false,
  );

  static final RegExp _time24hContextRegex = RegExp(
    r'\b(?:at|@|starts?|from|time[:\s])\s*([01]?\d|2[0-3]):([0-5]\d)\b',
    caseSensitive: false,
  );

  /// Extracts calendar dates/times anchored to [referenceDate].
  ///
  /// When [timezoneOffset] is supplied, calendar math (`Today`, `Tomorrow`,
  /// missing-year inference) is computed in that wall-clock offset and
  /// returned as an accurate UTC [DateTime].
  DateTimeExtractionResult extract(
    String text, {
    required DateTime referenceDate,
    Duration? timezoneOffset,
  }) {
    if (text.trim().isEmpty) {
      return const DateTimeExtractionResult(
        actions: <ExtractedAction>[],
        primaryEventDate: null,
      );
    }

    final refWall = _toWallClock(referenceDate, timezoneOffset);
    final extractedTime = _extractTime(text);
    final candidates = <_ParsedDateCandidate>[];

    // 1. ISO dates: 2026-12-30
    for (final match in _isoDateRegex.allMatches(text)) {
      final year = int.parse(match.group(1)!);
      final month = int.parse(match.group(2)!);
      final day = int.parse(match.group(3)!);
      final dt = _buildValidDate(
        year: year,
        month: month,
        day: day,
        time: extractedTime,
        asUtc: timezoneOffset != null || referenceDate.isUtc,
        timezoneOffset: timezoneOffset,
      );
      if (dt != null) {
        candidates.add(
          _ParsedDateCandidate(dateTime: dt, hasTime: extractedTime != null),
        );
      }
    }

    // 2. Month-first dates: Dec 30, Dec 30, 2026, February 29, 2028
    for (final match in _monthFirstRegex.allMatches(text)) {
      final monthKey = match.group(1)!.toLowerCase();
      final month = _monthMap[monthKey];
      final day = int.tryParse(match.group(2)!);
      final explicitYear = match.group(3) != null
          ? int.tryParse(match.group(3)!)
          : null;
      if (month == null || day == null) {
        continue;
      }
      final resolvedYear =
          explicitYear ??
          _inferYearForMonthDay(month: month, day: day, refWall: refWall);
      if (resolvedYear == null) {
        continue;
      }
      final dt = _buildValidDate(
        year: resolvedYear,
        month: month,
        day: day,
        time: extractedTime,
        asUtc: timezoneOffset != null || referenceDate.isUtc,
        timezoneOffset: timezoneOffset,
      );
      if (dt != null) {
        candidates.add(
          _ParsedDateCandidate(dateTime: dt, hasTime: extractedTime != null),
        );
      }
    }

    // 3. Day-first dates: 30 Dec 2026, 15 Mar
    for (final match in _dayFirstRegex.allMatches(text)) {
      final day = int.tryParse(match.group(1)!);
      final month = _monthMap[match.group(2)!.toLowerCase()];
      final explicitYear = match.group(3) != null
          ? int.tryParse(match.group(3)!)
          : null;
      if (month == null || day == null) {
        continue;
      }
      final resolvedYear =
          explicitYear ??
          _inferYearForMonthDay(month: month, day: day, refWall: refWall);
      if (resolvedYear == null) {
        continue;
      }
      final dt = _buildValidDate(
        year: resolvedYear,
        month: month,
        day: day,
        time: extractedTime,
        asUtc: timezoneOffset != null || referenceDate.isUtc,
        timezoneOffset: timezoneOffset,
      );
      if (dt != null) {
        candidates.add(
          _ParsedDateCandidate(dateTime: dt, hasTime: extractedTime != null),
        );
      }
    }

    // 4. Numeric slash dates: 12/30/2026 or 30/12/2026
    for (final match in _slashDateRegex.allMatches(text)) {
      final first = int.parse(match.group(1)!);
      final second = int.parse(match.group(2)!);
      var year = int.parse(match.group(3)!);
      if (year < 100) {
        year += 2000;
      }
      if (year < 1990 || year > 2100) {
        continue;
      }

      int month;
      int day;
      if (first > 12 && second <= 12) {
        day = first;
        month = second;
      } else {
        month = first;
        day = second;
      }

      final dt = _buildValidDate(
        year: year,
        month: month,
        day: day,
        time: extractedTime,
        asUtc: timezoneOffset != null || referenceDate.isUtc,
        timezoneOffset: timezoneOffset,
      );
      if (dt != null) {
        candidates.add(
          _ParsedDateCandidate(dateTime: dt, hasTime: extractedTime != null),
        );
      }
    }

    // 5. Relative dates: Tomorrow / Today (only if no explicit date already matched
    // or as an additional distinct date).
    for (final match in _relativeDateRegex.allMatches(text)) {
      final keyword = match.group(1)!.toLowerCase();
      final offsetDays = keyword == 'tomorrow' ? 1 : 0;
      final targetWall = DateTime.utc(
        refWall.year,
        refWall.month,
        refWall.day + offsetDays,
      );
      final dt = _buildValidDate(
        year: targetWall.year,
        month: targetWall.month,
        day: targetWall.day,
        time: extractedTime,
        asUtc: timezoneOffset != null || referenceDate.isUtc,
        timezoneOffset: timezoneOffset,
      );
      if (dt != null) {
        candidates.add(
          _ParsedDateCandidate(dateTime: dt, hasTime: extractedTime != null),
        );
      }
    }

    // 6. Standalone explicit 12h time (e.g. "7:00 PM") when no date was present.
    if (candidates.isEmpty && extractedTime != null) {
      final dt = _buildValidDate(
        year: refWall.year,
        month: refWall.month,
        day: refWall.day,
        time: extractedTime,
        asUtc: timezoneOffset != null || referenceDate.isUtc,
        timezoneOffset: timezoneOffset,
      );
      if (dt != null) {
        candidates.add(_ParsedDateCandidate(dateTime: dt, hasTime: true));
      }
    }

    if (candidates.isEmpty) {
      return const DateTimeExtractionResult(
        actions: <ExtractedAction>[],
        primaryEventDate: null,
      );
    }

    final actions = <ExtractedAction>[];
    final seenIso = <String>{};

    for (final candidate in candidates) {
      final isoValue = candidate.dateTime.toIso8601String();
      if (!seenIso.add(isoValue)) {
        continue;
      }

      final displayWall = _toWallClock(candidate.dateTime, timezoneOffset);
      final label = _formatActionLabel(displayWall, hasTime: candidate.hasTime);
      actions.add(
        ExtractedAction(
          type: ExtractedActionType.calendar,
          label: label,
          value: isoValue,
        ),
      );
    }

    return DateTimeExtractionResult(
      actions: List<ExtractedAction>.unmodifiable(actions),
      primaryEventDate: candidates.first.dateTime,
    );
  }

  _TimeOfDay? _extractTime(String text) {
    final match12 = _time12hRegex.firstMatch(text);
    if (match12 != null) {
      var hour = int.parse(match12.group(1)!);
      final minute = match12.group(2) != null
          ? int.parse(match12.group(2)!)
          : 0;
      final meridiem = match12.group(3)!.toLowerCase();
      if (meridiem == 'pm' && hour < 12) {
        hour += 12;
      } else if (meridiem == 'am' && hour == 12) {
        hour = 0;
      }
      return _TimeOfDay(hour: hour, minute: minute);
    }

    final match24 = _time24hContextRegex.firstMatch(text);
    if (match24 != null) {
      return _TimeOfDay(
        hour: int.parse(match24.group(1)!),
        minute: int.parse(match24.group(2)!),
      );
    }

    return null;
  }

  int? _inferYearForMonthDay({
    required int month,
    required int day,
    required DateTime refWall,
  }) {
    // Handle Feb 29 when year is omitted: pick reference year if leap, else next
    // leap year only if within the next year; otherwise reject ambiguous Feb 29.
    if (month == 2 && day == 29) {
      if (_isValidCalendarDate(refWall.year, 2, 29)) {
        return refWall.year;
      }
      if (_isValidCalendarDate(refWall.year + 1, 2, 29)) {
        return refWall.year + 1;
      }
      return null;
    }

    if (!_isValidCalendarDate(refWall.year, month, day)) {
      return null;
    }

    final sameYear = DateTime.utc(refWall.year, month, day);
    final refDateOnly = DateTime.utc(refWall.year, refWall.month, refWall.day);

    // If a yearless date is > 180 days earlier than the screenshot date (e.g.,
    // "Jan 5" captured on "Dec 28"), treat it as upcoming next year.
    if (refDateOnly.difference(sameYear).inDays > 180) {
      return refWall.year + 1;
    }
    return refWall.year;
  }

  DateTime? _buildValidDate({
    required int year,
    required int month,
    required int day,
    required _TimeOfDay? time,
    required bool asUtc,
    required Duration? timezoneOffset,
  }) {
    if (!_isValidCalendarDate(year, month, day)) {
      return null;
    }
    final hour = time?.hour ?? 9;
    final minute = time?.minute ?? 0;

    if (timezoneOffset != null) {
      final wallUtc = DateTime.utc(year, month, day, hour, minute);
      return wallUtc.subtract(timezoneOffset);
    }
    if (asUtc) {
      return DateTime.utc(year, month, day, hour, minute);
    }
    return DateTime(year, month, day, hour, minute);
  }

  bool _isValidCalendarDate(int year, int month, int day) {
    if (month < 1 || month > 12 || day < 1 || day > 31) {
      return false;
    }
    final check = DateTime.utc(year, month, day);
    return check.year == year && check.month == month && check.day == day;
  }

  DateTime _toWallClock(DateTime dt, Duration? timezoneOffset) {
    if (timezoneOffset != null) {
      return dt.toUtc().add(timezoneOffset);
    }
    return dt;
  }

  String _formatActionLabel(DateTime wallDate, {required bool hasTime}) {
    final monthName = _shortMonths[wallDate.month - 1];
    final datePart = '$monthName ${wallDate.day}';
    if (!hasTime) {
      return 'Add $datePart';
    }
    final hour24 = wallDate.hour;
    final meridiem = hour24 >= 12 ? 'PM' : 'AM';
    final hour12 = hour24 == 0 ? 12 : (hour24 > 12 ? hour24 - 12 : hour24);
    final minStr = wallDate.minute.toString().padLeft(2, '0');
    return 'Add $datePart, $hour12:$minStr $meridiem';
  }
}

class _TimeOfDay {
  const _TimeOfDay({required this.hour, required this.minute});

  final int hour;
  final int minute;
}

class _ParsedDateCandidate {
  const _ParsedDateCandidate({required this.dateTime, required this.hasTime});

  final DateTime dateTime;
  final bool hasTime;
}
