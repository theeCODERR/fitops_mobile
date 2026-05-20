import 'package:cloud_firestore/cloud_firestore.dart';

import '../core/utils/member_auth.dart';
import '../models/gym_profile.dart';

class GymRepository {
  GymRepository({FirebaseFirestore? firestore})
      : _db = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _db;

  Future<GymProfile?> getGymProfile(String gymUid) async {
    final snap = await _db.collection('gyms').doc(gymUid).get();
    if (!snap.exists) return null;
    return GymProfile.fromMap(snap.data()!);
  }

  Stream<GymProfile?> watchGymProfile(String gymUid) {
    return _db.collection('gyms').doc(gymUid).snapshots().map((snap) {
      if (!snap.exists) return null;
      return GymProfile.fromMap(snap.data()!);
    });
  }

  Future<String?> findGymUidByPublicCode(String gymCode) async {
    final norm = normalizePublicGymCode(gymCode);
    if (norm.isEmpty) return null;

    final dir = await _db.collection('gymDirectory').doc(norm).get();
    if (dir.exists) {
      final uid = '${dir.data()?['gymUid'] ?? ''}';
      if (uid.isNotEmpty) return uid;
    }

    final q = await _db.collection('gyms').where('gymId', isEqualTo: norm).limit(1).get();
    if (q.docs.isEmpty) return null;
    return q.docs.first.id;
  }

  Future<void> updateGymProfile(String gymUid, Map<String, dynamic> data) async {
    await _db.collection('gyms').doc(gymUid).update({
      ...data,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }
}
