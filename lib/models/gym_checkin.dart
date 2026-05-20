import 'package:cloud_firestore/cloud_firestore.dart';

class GymCheckIn {
  const GymCheckIn({
    required this.id,
    required this.memberId,
    required this.memberName,
    required this.method,
    this.memberCode,
    this.checkedInAt,
  });

  final String id;
  final String memberId;
  final String memberName;
  final String method;
  final String? memberCode;
  final DateTime? checkedInAt;

  factory GymCheckIn.fromDoc(String id, Map<String, dynamic> data) {
    DateTime? at;
    final raw = data['checkedInAt'];
    if (raw is Timestamp) {
      at = raw.toDate();
    } else if (raw is DateTime) {
      at = raw;
    }

    return GymCheckIn(
      id: id,
      memberId: '${data['memberId'] ?? ''}',
      memberName: '${data['memberName'] ?? 'Member'}',
      method: '${data['method'] ?? 'manual'}',
      memberCode: data['memberCode'] as String?,
      checkedInAt: at,
    );
  }
}
