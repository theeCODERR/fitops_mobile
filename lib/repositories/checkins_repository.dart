import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/gym_checkin.dart';

class CheckinsRepository {
  CheckinsRepository({FirebaseFirestore? firestore})
      : _db = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _db;

  CollectionReference<Map<String, dynamic>> _checkins(String gymUid) =>
      _db.collection('gyms').doc(gymUid).collection('checkins');

  Stream<List<GymCheckIn>> watchRecent(String gymUid, {int limit = 50}) {
    return _checkins(gymUid)
        .orderBy('checkedInAt', descending: true)
        .limit(limit)
        .snapshots()
        .map((snap) => snap.docs.map((d) => GymCheckIn.fromDoc(d.id, d.data())).toList());
  }

  Future<String> createManualCheckIn({
    required String gymUid,
    required String memberId,
  }) async {
    final memberRef = _db.collection('gyms').doc(gymUid).collection('members').doc(memberId);
    final memberSnap = await memberRef.get();
    if (!memberSnap.exists) throw Exception('Member not found.');

    final m = memberSnap.data()!;
    final payload = {
      'gymId': gymUid,
      'memberId': memberId,
      'memberName': '${m['fullName'] ?? 'Member'}',
      'memberCode': m['memberCode'],
      'checkedInAt': FieldValue.serverTimestamp(),
      'method': 'manual',
      'deviceId': null,
    };

    final ref = await _checkins(gymUid).add(payload);
    try {
      await memberRef.collection('checkins').add(payload);
    } catch (_) {
      // optional per-member log
    }
    return ref.id;
  }

  Stream<List<GymCheckIn>> watchMemberCheckins(String gymUid, String memberId, {int limit = 30}) {
    return _db
        .collection('gyms')
        .doc(gymUid)
        .collection('members')
        .doc(memberId)
        .collection('checkins')
        .orderBy('checkedInAt', descending: true)
        .limit(limit)
        .snapshots()
        .map((snap) => snap.docs.map((d) => GymCheckIn.fromDoc(d.id, d.data())).toList());
  }

  int countToday(List<GymCheckIn> checkins) {
    final now = DateTime.now();
    return checkins.where((c) {
      final at = c.checkedInAt;
      if (at == null) return false;
      return at.year == now.year && at.month == now.month && at.day == now.day;
    }).length;
  }
}
