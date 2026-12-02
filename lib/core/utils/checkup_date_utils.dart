import 'package:intl/intl.dart';

/// Utilities for parsing and formatting extracted checkup dates and phone numbers.
abstract final class CheckupDateUtils {
  static final List<DateFormat> _textDateFormats = <DateFormat>[
    DateFormat('dd/MM/yyyy'),
    DateFormat('dd-MM-yyyy'),
    DateFormat('yyyy/MM/dd'),
    DateFormat('dd MMM yyyy'),
    DateFormat('d MMM yyyy'),
    DateFormat('MMM d, yyyy'),
    DateFormat('dd MMMM yyyy'),
    DateFormat('d MMMM yyyy'),
    DateFormat('MMMM d, yyyy'),
    DateFormat('MM/dd/yyyy'),
  ];

  /// Attempts to parse [rawDate] into a local [DateTime].
  /// Supports ISO strings, common numeric/named date formats, and relative phrases.
  static DateTime? parseCheckupDate(
    String? rawDate, {
    DateTime? referenceDate,
  }) {
    final trimmed = rawDate?.trim() ?? '';
    if (trimmed.isEmpty) return null;

    // 1. ISO 8601 (e.g. "2026-12-10" or "2026-12-10 10:30").
    final isoCandidate = DateTime.tryParse(trimmed);
    if (isoCandidate != null) {
      return isoCandidate.isUtc ? isoCandidate.toLocal() : isoCandidate;
    }

    // 2. Explicit DD/MM/YYYY or DD-MM-YYYY with optional short 2-digit year.
    final numericMatch = RegExp(
      r'^(\d{1,2})[/-](\d{1,2})[/-](\d{2,4})$',
    ).firstMatch(trimmed);
    if (numericMatch != null) {
      final first = int.parse(numericMatch.group(1)!);
      final second = int.parse(numericMatch.group(2)!);
      var year = int.parse(numericMatch.group(3)!);
      if (year < 100) year += 2000;

      // Prefer day-first unless second exceeds 12 (month-first fallback).
      final day = second > 12 ? second : first;
      final month = second > 12 ? first : second;
      if (month >= 1 && month <= 12 && day >= 1 && day <= 31) {
        return DateTime(year, month, day);
      }
    }

    // 3. Common textual formats.
    for (final format in _textDateFormats) {
      try {
        return format.parseStrict(trimmed);
      } on FormatException {
        continue;
      }
    }

    // 4. Relative durations such as "after 5 days" or "in 2 weeks".
    final relativeMatch = RegExp(
      r'(\d+)\s*(day|days|week|weeks|month|months)',
      caseSensitive: false,
    ).firstMatch(trimmed);
    if (relativeMatch != null) {
      final amount = int.tryParse(relativeMatch.group(1)!) ?? 0;
      final unit = relativeMatch.group(2)!.toLowerCase();
      if (amount > 0) {
        final anchor = (referenceDate ?? DateTime.now()).toLocal();
        final base = DateTime(anchor.year, anchor.month, anchor.day);
        if (unit.startsWith('day')) {
          return base.add(Duration(days: amount));
        }
        if (unit.startsWith('week')) {
          return base.add(Duration(days: amount * 7));
        }
        if (unit.startsWith('month')) {
          return DateTime(base.year, base.month + amount, base.day);
        }
      }
    }

    return null;
  }

  /// Formats [rawDate] for display, keeping non-parseable strings intact.
  static String formatCheckupDate(
    String? rawDate, {
    DateTime? referenceDate,
  }) {
    final trimmed = rawDate?.trim() ?? '';
    if (trimmed.isEmpty) return '';

    final parsed = parseCheckupDate(trimmed, referenceDate: referenceDate);
    if (parsed == null) return trimmed;

    final hasTime = parsed.hour != 0 || parsed.minute != 0;
    return hasTime
        ? DateFormat('MMM d, y • h:mm a').format(parsed)
        : DateFormat('MMM d, y').format(parsed);
  }

  /// Normalizes a phone string for dialing while retaining a leading `+`.
  static String sanitizePhoneNumber(String? rawPhone) {
    final trimmed = rawPhone?.trim() ?? '';
    if (trimmed.isEmpty) return '';

    final hasLeadingPlus = trimmed.startsWith('+');
    final digitsOnly = trimmed.replaceAll(RegExp(r'[^0-9]'), '');
    if (digitsOnly.length < 3) return '';
    return hasLeadingPlus ? '+$digitsOnly' : digitsOnly;
  }
}
