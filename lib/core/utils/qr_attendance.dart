sealed class ParsedAttendanceQr {
  const ParsedAttendanceQr();
}

class GymQr extends ParsedAttendanceQr {
  const GymQr(this.gymUid);
  final String gymUid;
}

class MemberQr extends ParsedAttendanceQr {
  const MemberQr(this.memberId);
  final String memberId;
}

class UnknownQr extends ParsedAttendanceQr {
  const UnknownQr(this.raw);
  final String raw;
}

ParsedAttendanceQr parseAttendanceQr(String text) {
  final raw = text.trim();
  if (raw.isEmpty) return UnknownQr(raw);

  if (raw.startsWith('fitops:gym:')) {
    final gymUid = raw.substring('fitops:gym:'.length).trim();
    return gymUid.isNotEmpty ? GymQr(gymUid) : UnknownQr(raw);
  }

  if (raw.startsWith('fitops:member:')) {
    final memberId = raw.substring('fitops:member:'.length).trim();
    return memberId.isNotEmpty ? MemberQr(memberId) : UnknownQr(raw);
  }

  final uri = Uri.tryParse(raw);
  if (uri != null) {
    final memberId = uri.queryParameters['memberId'] ?? uri.queryParameters['m'];
    if (memberId != null && memberId.isNotEmpty) return MemberQr(memberId);
  }

  return MemberQr(raw);
}
