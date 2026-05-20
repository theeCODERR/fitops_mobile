import 'package:intl/intl.dart';

import '../../models/gym_profile.dart';
import 'currency.dart';

export 'currency.dart' show formatCurrency, formatCurrencyCompact, formatNumber, resolveCurrency;

/// Returns a locale-aware date string (e.g. "Nov 29, 2023" in en-US,
/// "29 Nov 2023" in en-IN/en-GB) based on the gym profile.
String formatDate(String? iso, {GymProfile? profile}) {
  if (iso == null || iso.isEmpty) return '—';
  try {
    final d = DateTime.parse(iso);
    final locale = resolveCurrency(profile).locale;
    final indianStyle = locale == 'en_IN' || locale.startsWith('en_GB');
    final pattern = indianStyle ? 'd MMM yyyy' : 'MMM d, yyyy';
    return DateFormat(pattern, locale).format(d);
  } catch (_) {
    return iso;
  }
}

String formatDateTime(DateTime dt, {GymProfile? profile}) {
  final locale = resolveCurrency(profile).locale;
  return DateFormat('EEE, MMM d · h:mm a', locale).format(dt);
}

String formatShortDate(DateTime dt, {GymProfile? profile}) {
  final locale = resolveCurrency(profile).locale;
  return DateFormat('MMM d', locale).format(dt);
}

/// Returns `12d left` / `Expired 5d ago` style relative descriptors used
/// in member cards.
String formatDaysFromNow(DateTime end) {
  final now = DateTime.now();
  final diff = DateTime(end.year, end.month, end.day)
      .difference(DateTime(now.year, now.month, now.day))
      .inDays;
  if (diff > 0) return '$diff day${diff == 1 ? '' : 's'} left';
  if (diff == 0) return 'Expires today';
  final ago = diff.abs();
  return 'Expired $ago day${ago == 1 ? '' : 's'} ago';
}

/// Builds a personalised greeting using the local hour.
String greetingForNow() {
  final h = DateTime.now().hour;
  if (h < 12) return 'Good morning';
  if (h < 17) return 'Good afternoon';
  return 'Good evening';
}
