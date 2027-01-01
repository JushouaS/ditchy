import '../../../core/database/models/screenshot_enums.dart';

/// Extracts and validates HTTP/HTTPS and `www.` URLs from OCR text.
class UrlExtractor {
  const UrlExtractor();

  // Matches http://, https://, or standalone www. URLs.
  static final RegExp _candidateRegex = RegExp(
    r'(?:https?://|(?<![\w@./])www\.)[^\s<>"\x27`]+',
    caseSensitive: false,
  );

  // Validates hostname labels (RFC-like domain with at least one dot and a
  // 2+ alphabetic TLD) or IPv4 address.
  static final RegExp _validDomainRegex = RegExp(
    r'^(?:[a-z0-9](?:[a-z0-9-]{0,61}[a-z0-9])?\.)+[a-z]{2,24}$',
    caseSensitive: false,
  );

  static final RegExp _ipv4Regex = RegExp(
    r'^(?:25[0-5]|2[0-4]\d|1\d\d|[1-9]?\d)(?:\.(?:25[0-5]|2[0-4]\d|1\d\d|[1-9]?\d)){3}$',
  );

  /// Extracts deduplicated, well-formed URL actions from [text].
  List<ExtractedAction> extract(String text) {
    if (text.trim().isEmpty) {
      return const <ExtractedAction>[];
    }

    final results = <ExtractedAction>[];
    final seenNormalized = <String>{};

    for (final match in _candidateRegex.allMatches(text)) {
      final raw = _trimTrailingPunctuation(match.group(0)!);
      if (raw.isEmpty) {
        continue;
      }

      final normalized = raw.toLowerCase().startsWith('www.')
          ? 'https://$raw'
          : raw;

      final uri = Uri.tryParse(normalized);
      if (uri == null ||
          (uri.scheme != 'http' && uri.scheme != 'https') ||
          !uri.hasAuthority) {
        continue;
      }

      final host = uri.host.toLowerCase();
      if (!_isValidHost(host)) {
        continue;
      }

      // Reject URLs containing invalid whitespace or double-dot hosts.
      if (host.contains('..') || normalized.contains(' ')) {
        continue;
      }

      final canonicalKey =
          '${uri.scheme.toLowerCase()}://$host${uri.hasPort ? ':${uri.port}' : ''}${uri.path}${uri.hasQuery ? '?${uri.query}' : ''}';
      if (!seenNormalized.add(canonicalKey)) {
        continue;
      }

      final displayHost = host.startsWith('www.') ? host.substring(4) : host;
      results.add(
        ExtractedAction(
          type: ExtractedActionType.url,
          label: 'Open $displayHost',
          value: normalized,
        ),
      );
    }

    return List<ExtractedAction>.unmodifiable(results);
  }

  bool _isValidHost(String host) {
    if (host.isEmpty || host.length > 253) {
      return false;
    }
    return _validDomainRegex.hasMatch(host) || _ipv4Regex.hasMatch(host);
  }

  String _trimTrailingPunctuation(String input) {
    var result = input;
    while (result.isNotEmpty) {
      final last = result[result.length - 1];
      if ('. , ; : ! ? \' " ] } >'.contains(last) && last != ' ') {
        result = result.substring(0, result.length - 1);
      } else if (last == ')') {
        final opens = '('.allMatches(result).length;
        final closes = ')'.allMatches(result).length;
        if (closes > opens) {
          result = result.substring(0, result.length - 1);
        } else {
          break;
        }
      } else {
        break;
      }
    }
    return result;
  }
}
