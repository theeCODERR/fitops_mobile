import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/gym_plan.dart';

class PlansRepository {
  PlansRepository({FirebaseFirestore? firestore}) : _db = firestore ?? FirebaseFirestore.instance;
  final FirebaseFirestore _db;

  Stream<List<GymPlan>> watchPlans(String gymUid) {
    return _db
        .collection('gyms')
        .doc(gymUid)
        .collection('plans')
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((s) => s.docs.map((d) => GymPlan.fromDoc(d.id, d.data())).toList());
  }

  Future<String> createPlan(String gymUid, GymPlan plan) async {
    final ref = await _db.collection('gyms').doc(gymUid).collection('plans').add({
      ...plan.toCreateMap(),
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
    return ref.id;
  }

  Future<void> updatePlan(String gymUid, String planId, Map<String, dynamic> data) async {
    await _db.collection('gyms').doc(gymUid).collection('plans').doc(planId).update({
      ...data,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> deletePlan(String gymUid, String planId) async {
    await _db.collection('gyms').doc(gymUid).collection('plans').doc(planId).delete();
  }
}
