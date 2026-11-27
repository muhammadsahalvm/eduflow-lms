import 'package:intl/intl.dart';

abstract final class Fmt {
  static String date(Object? value, {String pattern = 'd MMM y'}) {
    final parsed = parseDate(value);
    return parsed == null ? '—' : DateFormat(pattern).format(parsed);
  }

  static String dateTime(Object? value) =>
      date(value, pattern: 'd MMM, h:mm a');

  static DateTime? parseDate(Object? value) {
    if (value == null) return null;
    if (value is DateTime) return value;
    if (value is String && value.isNotEmpty) {
      return DateTime.tryParse(value)?.toLocal();
    }
    return null;
  }

  static String initials(String name) {
    final parts = name
        .trim()
        .split(RegExp(r'\s+'))
        .where((p) => p.isNotEmpty)
        .toList();
    if (parts.isEmpty) return '?';
    if (parts.length == 1) return parts.first.substring(0, 1).toUpperCase();
    return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }

  static String relative(Object? value) {
    final parsed = parseDate(value);
    if (parsed == null) return '—';
    final difference = DateTime.now().difference(parsed);
    if (difference.isNegative) return date(parsed);
    if (difference.inMinutes < 1) return 'just now';
    if (difference.inMinutes < 60) return '${difference.inMinutes}m ago';
    if (difference.inHours < 24) return '${difference.inHours}h ago';
    if (difference.inDays < 30) return '${difference.inDays}d ago';
    return date(parsed);
  }

  static String percent(num value) => '${value.round()}%';
}
