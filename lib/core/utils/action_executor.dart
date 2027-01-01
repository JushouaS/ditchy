import 'package:add_2_calendar/add_2_calendar.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../database/models/screenshot_enums.dart';

/// Outcome returned after executing an [ExtractedAction] chip.
class ActionExecutionResult {
  const ActionExecutionResult({required this.success, required this.message});

  final bool success;
  final String message;
}

/// Executes extracted screenshot actions (`copy`, `url`, `calendar`) cleanly
/// across Android & iOS.
class ActionExecutor {
  const ActionExecutor();

  Future<ActionExecutionResult> execute(
    ExtractedAction action, {
    String? screenshotSnippet,
  }) async {
    switch (action.type) {
      case ExtractedActionType.copy:
        await Clipboard.setData(ClipboardData(text: action.value));
        return ActionExecutionResult(
          success: true,
          message: 'Copied "${action.value}"',
        );

      case ExtractedActionType.url:
        final uri = Uri.tryParse(action.value);
        if (uri == null || (uri.scheme != 'http' && uri.scheme != 'https')) {
          return const ActionExecutionResult(
            success: false,
            message: 'Invalid link format',
          );
        }
        try {
          final launched = await launchUrl(
            uri,
            mode: LaunchMode.externalApplication,
          );
          return ActionExecutionResult(
            success: launched,
            message: launched
                ? 'Opened ${uri.host}'
                : 'No app available to open link',
          );
        } on PlatformException {
          return const ActionExecutionResult(
            success: false,
            message: 'Could not open link',
          );
        }

      case ExtractedActionType.calendar:
        final parsedStart = DateTime.tryParse(action.value);
        if (parsedStart == null) {
          return const ActionExecutionResult(
            success: false,
            message: 'Could not parse event date',
          );
        }
        final localStart = parsedStart.toLocal();
        final event = Event(
          title: _deriveEventTitle(screenshotSnippet),
          description: screenshotSnippet,
          startDate: localStart,
          endDate: localStart.add(const Duration(hours: 1)),
        );
        try {
          final added = await Add2Calendar.addEvent2Cal(event);
          return ActionExecutionResult(
            success: added,
            message: added
                ? 'Opened calendar event'
                : 'Calendar access unavailable',
          );
        } on PlatformException {
          return const ActionExecutionResult(
            success: false,
            message: 'Could not open calendar',
          );
        }
    }
  }

  String _deriveEventTitle(String? snippet) {
    if (snippet == null || snippet.trim().isEmpty) {
      return 'Screenshot Event';
    }
    final firstLine = snippet
        .split(RegExp(r'\r?\n'))
        .map((line) => line.trim())
        .firstWhere(
          (line) => line.isNotEmpty,
          orElse: () => 'Screenshot Event',
        );
    if (firstLine.length <= 48) {
      return firstLine;
    }
    return '${firstLine.substring(0, 45)}...';
  }
}

final actionExecutorProvider = Provider<ActionExecutor>((ref) {
  return const ActionExecutor();
});
