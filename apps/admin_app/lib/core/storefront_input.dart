import 'dart:math';

import 'package:flutter/material.dart';

import 'format.dart';

final RegExp _rupeePattern = RegExp(r'^(\d+)(?:\.(\d{1,2}))?$');
final RegExp _wholeNumberPattern = RegExp(r'^\d+$');
final RegExp _categorySlugPattern = RegExp(r'^[a-z0-9]+(?:-[a-z0-9]+)*$');
final RegExp _relativeUploadPattern = RegExp(r'^/uploads/[A-Za-z0-9\-._~/]+$');
final RegExp _istInputPattern = RegExp(
  r'^(\d{4})-(\d{2})-(\d{2})[ T](\d{2}):(\d{2})$',
);

const Duration _istOffset = Duration(hours: 5, minutes: 30);

/// Parses a human rupee amount (such as `"25"`, `"25.5"`, `"25.50"`, or `"1,250.75"`) into integer paise
/// without floating-point arithmetic. Returns `null` on invalid input.
int? parseRupeesToPaise(String raw) {
  final cleaned = raw.trim().replaceAll(',', '');
  if (cleaned.isEmpty) return null;
  final match = _rupeePattern.firstMatch(cleaned);
  if (match == null) return null;

  final whole = int.tryParse(match.group(1)!);
  if (whole == null || whole < 0 || whole > 10000000) return null;

  final fracGroup = match.group(2);
  var frac = 0;
  if (fracGroup != null && fracGroup.isNotEmpty) {
    final padded = fracGroup.padRight(2, '0');
    final parsedFrac = int.tryParse(padded);
    if (parsedFrac == null) return null;
    frac = parsedFrac;
  }
  return whole * 100 + frac;
}

/// Formats integer paise for an editable rupee text input (`1500` -> `"15"`, `2550` -> `"25.50"`).
String formatPaiseForInput(num paise) {
  final rounded = paise.round();
  final sign = rounded < 0 ? '-' : '';
  final absPaise = rounded.abs();
  final whole = absPaise ~/ 100;
  final rem = absPaise % 100;
  if (rem == 0) {
    return '$sign$whole';
  }
  return '$sign$whole.${rem.toString().padLeft(2, '0')}';
}

/// Parses a non-negative whole integer (`"0"`, `"42"`), returning `null` for blanks, decimals, or negatives.
int? parseWholeNumber(String raw) {
  final trimmed = raw.trim();
  if (!_wholeNumberPattern.hasMatch(trimmed)) return null;
  return int.tryParse(trimmed);
}

/// Builds a URL-safe category slug matching web `category-dialog.tsx` (`"Wash & Fold"` -> `"wash-and-fold"`).
String slugifyCategoryName(String raw) {
  var slug = raw
      .replaceAll('&', ' and ')
      .toLowerCase()
      .replaceAll(RegExp(r'[^a-z0-9]+'), '-')
      .replaceAll(RegExp(r'^-+|-+$'), '');
  if (slug.length > 60) {
    slug = slug.substring(0, 60).replaceAll(RegExp(r'-+$'), '');
  }
  return slug;
}

/// Validates a category slug (`2..60` chars of lowercase alphanumeric segments separated by single hyphens).
bool isValidCategorySlug(String raw) {
  final trimmed = raw.trim();
  if (trimmed.length < 2 || trimmed.length > 60) return false;
  return _categorySlugPattern.hasMatch(trimmed);
}

/// Validates an admin image URL (`https://...` or server-relative `/uploads/...`), matching web `isImageUrl`.
bool isValidAdminImageUrl(String raw) {
  final trimmed = raw.trim();
  if (trimmed.isEmpty || trimmed.startsWith('//') || trimmed.contains('..')) {
    return false;
  }
  if (_relativeUploadPattern.hasMatch(trimmed)) {
    return true;
  }
  final uri = Uri.tryParse(trimmed);
  return uri != null && uri.scheme == 'https' && uri.host.isNotEmpty;
}

/// Parses an IST date-time string (`"YYYY-MM-DD HH:mm"` or `"YYYY-MM-DDTHH:mm"`) into a UTC [DateTime],
/// independent of the device's local timezone. Returns `null` for invalid calendar dates or times.
DateTime? parseIstDateTimeToUtc(String raw) {
  final match = _istInputPattern.firstMatch(raw.trim());
  if (match == null) return null;

  final year = int.tryParse(match.group(1)!);
  final month = int.tryParse(match.group(2)!);
  final day = int.tryParse(match.group(3)!);
  final hour = int.tryParse(match.group(4)!);
  final minute = int.tryParse(match.group(5)!);
  if (year == null ||
      month == null ||
      day == null ||
      hour == null ||
      minute == null) {
    return null;
  }
  if (month < 1 ||
      month > 12 ||
      day < 1 ||
      day > 31 ||
      hour < 0 ||
      hour > 23 ||
      minute < 0 ||
      minute > 59) {
    return null;
  }

  final istWallUtc = DateTime.utc(year, month, day, hour, minute);
  if (istWallUtc.year != year ||
      istWallUtc.month != month ||
      istWallUtc.day != day) {
    return null;
  }
  return istWallUtc.subtract(_istOffset);
}

/// Formats any [DateTime] instant as an IST input string `"YYYY-MM-DD HH:mm"`.
String formatUtcAsIstInput(DateTime instant) {
  final ist = toIst(instant);
  final y = ist.year.toString().padLeft(4, '0');
  final m = ist.month.toString().padLeft(2, '0');
  final d = ist.day.toString().padLeft(2, '0');
  final hh = ist.hour.toString().padLeft(2, '0');
  final mm = ist.minute.toString().padLeft(2, '0');
  return '$y-$m-$d $hh:$mm';
}

/// Opens Material date + time pickers seeded in IST and returns `"YYYY-MM-DD HH:mm"` (or `null` if dismissed).
Future<String?> pickIstDateTimeInput({
  required BuildContext context,
  required DateTime nowUtc,
  String? currentInput,
}) async {
  final seedUtc =
      (currentInput != null ? parseIstDateTimeToUtc(currentInput) : null) ??
      nowUtc;
  final seedIst = toIst(seedUtc);
  final initialDate = DateTime(seedIst.year, seedIst.month, seedIst.day);
  final firstDate = DateTime(2024, 1, 1);
  final lastDate = DateTime(2035, 12, 31);
  final clampedInitial = initialDate.isBefore(firstDate)
      ? firstDate
      : (initialDate.isAfter(lastDate) ? lastDate : initialDate);

  final pickedDate = await showDatePicker(
    context: context,
    initialDate: clampedInitial,
    firstDate: firstDate,
    lastDate: lastDate,
  );
  if (pickedDate == null || !context.mounted) return null;

  final pickedTime = await showTimePicker(
    context: context,
    initialTime: TimeOfDay(hour: seedIst.hour, minute: seedIst.minute),
  );
  if (pickedTime == null) return null;

  final y = pickedDate.year.toString().padLeft(4, '0');
  final m = pickedDate.month.toString().padLeft(2, '0');
  final d = pickedDate.day.toString().padLeft(2, '0');
  final hh = pickedTime.hour.toString().padLeft(2, '0');
  final mm = pickedTime.minute.toString().padLeft(2, '0');
  return '$y-$m-$d $hh:$mm';
}

/// Generates an RFC 4122 version-4 UUID for idempotent `clientRequestId` headers/fields.
String generateUuidV4() {
  Random rng;
  try {
    rng = Random.secure();
  } on Object {
    rng = Random();
  }
  final bytes = List<int>.generate(16, (_) => rng.nextInt(256));
  bytes[6] = (bytes[6] & 0x0f) | 0x40;
  bytes[8] = (bytes[8] & 0x3f) | 0x80;

  String hex(int start, int end) {
    final buffer = StringBuffer();
    for (var i = start; i < end; i++) {
      buffer.write(bytes[i].toRadixString(16).padLeft(2, '0'));
    }
    return buffer.toString();
  }

  return '${hex(0, 4)}-${hex(4, 6)}-${hex(6, 8)}-${hex(8, 10)}-${hex(10, 16)}';
}
