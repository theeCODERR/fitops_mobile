/// Mirrors `artifacts/fitops/src/lib/memberAuthProvisioning.ts`

String normalizeMemberPhoneDigits(String phone) {
  return phone.replaceAll(RegExp(r'\D'), '');
}

String buildMemberPortalLoginEmail(String gymUid, String phoneDigits) {
  final safeGym = gymUid.replaceAll(RegExp(r'[^a-zA-Z0-9]'), '_');
  final digits = normalizeMemberPhoneDigits(phoneDigits);
  if (digits.isEmpty) {
    throw ArgumentError('Phone number is required');
  }
  return 'm.$safeGym.$digits@member.fitops.local';
}

String normalizePublicGymCode(String input) {
  return input.trim().toUpperCase().replaceAll(RegExp(r'\s+'), '').replaceAll(RegExp(r'[^A-Z0-9-]'), '');
}
