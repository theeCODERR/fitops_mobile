class GymProfile {
  const GymProfile({
    this.gymId,
    required this.gymName,
    required this.address,
    required this.phone,
    required this.email,
    this.locationCountryCode = '',
    this.locationStateCode = '',
    this.locationCity = '',
    this.locationCountry = '',
    this.locationState = '',
    this.currency = 'USD',
    this.currencySymbol = r'$',
    this.timezone = 'UTC',
    this.taxPercent = 0,
    this.accountStatus,
    this.subscriptionValidUntil,
    this.trialEndsAt,
    this.phoneDialCode,
    this.enabledModules = const [],
    this.invoicePrefix,
  });

  final String? gymId;
  final String gymName;
  final String address;
  final String phone;
  final String email;
  final String locationCountryCode;
  final String locationStateCode;
  final String locationCity;
  final String locationCountry;
  final String locationState;
  final String currency;
  final String currencySymbol;
  final String timezone;
  final double taxPercent;
  final String? accountStatus;
  final String? subscriptionValidUntil;
  final String? trialEndsAt;
  final String? phoneDialCode;
  final List<String> enabledModules;
  final String? invoicePrefix;

  bool get isSuspended =>
      (accountStatus ?? '').trim().toLowerCase() == 'suspended';

  factory GymProfile.fromMap(Map<String, dynamic> data) {
    return GymProfile(
      gymId: data['gymId'] as String?,
      gymName: '${data['gymName'] ?? ''}',
      address: '${data['address'] ?? ''}',
      phone: '${data['phone'] ?? ''}',
      email: '${data['email'] ?? ''}',
      locationCountryCode: '${data['locationCountryCode'] ?? ''}',
      locationStateCode: '${data['locationStateCode'] ?? ''}',
      locationCity: '${data['locationCity'] ?? ''}',
      locationCountry: '${data['locationCountry'] ?? ''}',
      locationState: '${data['locationState'] ?? ''}',
      currency: '${data['currency'] ?? 'USD'}',
      currencySymbol: '${data['currencySymbol'] ?? r'$'}',
      timezone: '${data['timezone'] ?? 'UTC'}',
      taxPercent: (data['taxPercent'] as num?)?.toDouble() ?? 0,
      accountStatus: data['accountStatus'] as String?,
      subscriptionValidUntil: data['subscriptionValidUntil'] as String?,
      trialEndsAt: data['trialEndsAt'] as String?,
      phoneDialCode: data['phoneDialCode'] as String?,
      enabledModules: data['enabledModules'] is List
          ? (data['enabledModules'] as List).map((e) => '$e').toList()
          : const [],
      invoicePrefix: data['invoicePrefix'] as String?,
    );
  }
}
