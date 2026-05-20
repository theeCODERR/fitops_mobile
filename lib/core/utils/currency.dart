import 'package:intl/intl.dart';

import '../../models/gym_profile.dart';

/// All currency metadata we recognise.
class CurrencyInfo {
  const CurrencyInfo({
    required this.code,
    required this.symbol,
    required this.locale,
    this.indianGrouping = false,
  });
  final String code;
  final String symbol;
  final String locale;
  final bool indianGrouping;
}

const Map<String, CurrencyInfo> _supportedCurrencies = {
  'INR': CurrencyInfo(code: 'INR', symbol: '₹', locale: 'en_IN', indianGrouping: true),
  'USD': CurrencyInfo(code: 'USD', symbol: r'$', locale: 'en_US'),
  'EUR': CurrencyInfo(code: 'EUR', symbol: '€', locale: 'en_IE'),
  'GBP': CurrencyInfo(code: 'GBP', symbol: '£', locale: 'en_GB'),
  'AED': CurrencyInfo(code: 'AED', symbol: 'د.إ ', locale: 'en_AE'),
  'CAD': CurrencyInfo(code: 'CAD', symbol: 'C\$', locale: 'en_CA'),
  'AUD': CurrencyInfo(code: 'AUD', symbol: 'A\$', locale: 'en_AU'),
  'SGD': CurrencyInfo(code: 'SGD', symbol: 'S\$', locale: 'en_SG'),
  'ZAR': CurrencyInfo(code: 'ZAR', symbol: 'R', locale: 'en_ZA'),
};

bool isIndiaDialCode(String? dial) {
  final d = (dial ?? '').trim();
  return d == '+91' || d == '91';
}

/// Resolve the active [CurrencyInfo] for the given gym profile.
///
/// Order of precedence:
///   1. explicit `currency` code on the profile (e.g. "INR")
///   2. country code (`IN` => INR, `US` => USD, …)
///   3. phone dial code (+91 => INR)
///   4. fallback to USD
CurrencyInfo resolveCurrency(GymProfile? profile) {
  if (profile == null) return _supportedCurrencies['USD']!;
  final explicit = profile.currency.trim().toUpperCase();
  if (_supportedCurrencies.containsKey(explicit)) {
    return _supportedCurrencies[explicit]!;
  }
  final country = profile.locationCountryCode.trim().toUpperCase();
  final byCountry = _currencyForCountry(country);
  if (byCountry != null) return _supportedCurrencies[byCountry]!;
  if (isIndiaDialCode(profile.phoneDialCode)) {
    return _supportedCurrencies['INR']!;
  }
  return _supportedCurrencies['USD']!;
}

String? _currencyForCountry(String iso2) {
  switch (iso2) {
    case 'IN':
      return 'INR';
    case 'US':
      return 'USD';
    case 'GB':
      return 'GBP';
    case 'AE':
      return 'AED';
    case 'CA':
      return 'CAD';
    case 'AU':
      return 'AUD';
    case 'SG':
      return 'SGD';
    case 'ZA':
      return 'ZAR';
    case 'DE':
    case 'FR':
    case 'ES':
    case 'IT':
    case 'IE':
    case 'NL':
    case 'PT':
    case 'BE':
    case 'AT':
    case 'FI':
      return 'EUR';
    default:
      return null;
  }
}

/// Compact currency string (₹4,000 or $4.5k for big numbers).
String formatCurrencyCompact(num amount, {GymProfile? profile, int decimals = 0}) {
  final info = resolveCurrency(profile);
  final n = amount.abs();

  // For Indian-grouped currencies, prefer the natural "1.2L / 38Cr" idiom
  // once amounts are very large.
  if (info.indianGrouping && n >= 1e5) {
    if (n >= 1e7) {
      return '${amount < 0 ? '-' : ''}${info.symbol}${(n / 1e7).toStringAsFixed(2)} Cr';
    }
    return '${amount < 0 ? '-' : ''}${info.symbol}${(n / 1e5).toStringAsFixed(2)} L';
  }
  if (!info.indianGrouping && n >= 1e6) {
    return '${amount < 0 ? '-' : ''}${info.symbol}${(n / 1e6).toStringAsFixed(2)}M';
  }
  if (!info.indianGrouping && n >= 1e3) {
    return '${amount < 0 ? '-' : ''}${info.symbol}${(n / 1e3).toStringAsFixed(1)}k';
  }
  return formatCurrency(amount, profile: profile, decimals: decimals);
}

/// Full, locale-aware currency string. Indian profiles get lakh/crore grouping
/// automatically thanks to `en_IN`. Decimal places default to 2 but 0 is the
/// most common in fitness invoicing.
String formatCurrency(num amount, {GymProfile? profile, int decimals = 0}) {
  final info = resolveCurrency(profile);
  final formatter = NumberFormat.decimalPattern(info.locale)
    ..minimumFractionDigits = decimals
    ..maximumFractionDigits = decimals;
  return '${amount < 0 ? '-' : ''}${info.symbol}${formatter.format(amount.abs())}';
}

/// Plain number with Indian / Western thousand-grouping per locale.
String formatNumber(num value, {GymProfile? profile, int decimals = 0}) {
  final info = resolveCurrency(profile);
  final formatter = NumberFormat.decimalPattern(info.locale)
    ..minimumFractionDigits = decimals
    ..maximumFractionDigits = decimals;
  return formatter.format(value);
}

/// Shortest possible representation — used inside compact KPI tiles.
String resolveCurrencySymbol(String? dialCode) {
  if (isIndiaDialCode(dialCode)) return '₹';
  return r'$';
}
