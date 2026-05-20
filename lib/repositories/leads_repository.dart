import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/gym_lead.dart';

class LeadsRepository {
  LeadsRepository({FirebaseFirestore? firestore}) : _db = firestore ?? FirebaseFirestore.instance;
  final FirebaseFirestore _db;

  Stream<List<GymLead>> watchLeads(String gymUid) {
    return _db
        .collection('gyms')
        .doc(gymUid)
        .collection('leads')
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((s) => s.docs.map((d) => GymLead.fromDoc(d.id, d.data())).toList());
  }

  Future<String> addLead(String gymUid, Map<String, dynamic> data) async {
    final ref = await _db.collection('gyms').doc(gymUid).collection('leads').add({
      ...data,
      'stage': data['stage'] ?? 'new',
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
    return ref.id;
  }

  Future<void> updateLead(String gymUid, String leadId, Map<String, dynamic> data) async {
    await _db.collection('gyms').doc(gymUid).collection('leads').doc(leadId).update({
      ...data,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> deleteLead(String gymUid, String leadId) async {
    await _db.collection('gyms').doc(gymUid).collection('leads').doc(leadId).delete();
  }
}
