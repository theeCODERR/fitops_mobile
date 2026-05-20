import '../../models/gym_member.dart';

const _expiringDays = 7;

DateTime? _parseEnd(String? end) {
  if (end == null || end.isEmpty) return null;
  try {
    final d = DateTime.parse(end);
    return DateTime(d.year, d.month, d.day);
  } catch (_) {
    return null;
  }
}

bool isMembershipExpired(GymMember m) {
  final end = _parseEnd(m.membershipEndDate);
  if (end == null) return false;
  final today = DateTime.now();
  final t0 = DateTime(today.year, today.month, today.day);
  return end.isBefore(t0);
}

String resolveMemberStatus(GymMember m) {
  if (m.status == 'frozen') return 'frozen';
  if (m.status == 'due') return 'expired';
  if (isMembershipExpired(m)) return 'expired';
  final end = _parseEnd(m.membershipEndDate);
  if (end != null) {
    final today = DateTime.now();
    final t0 = DateTime(today.year, today.month, today.day);
    final days = end.difference(t0).inDays;
    if (days >= 0 && days <= _expiringDays && m.status != 'pending' && m.status != 'expired') {
      return 'expiring';
    }
  }
  return m.status;
}

Set<String> expiredMemberIds(List<GymMember> members) {
  return members.where((m) => resolveMemberStatus(m) == 'expired').map((m) => m.id).toSet();
}
