import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/gym_class.dart';

class ClassesRepository {
  ClassesRepository({FirebaseFirestore? firestore}) : _db = firestore ?? FirebaseFirestore.instance;
  final FirebaseFirestore _db;

  Stream<List<GymClass>> watchClasses(String gymUid) {
    return _db
        .collection('gyms')
        .doc(gymUid)
        .collection('classes')
        .orderBy('dayOfWeek')
        .snapshots()
        .map((s) => s.docs.map((d) => GymClass.fromDoc(d.id, d.data())).toList());
  }

  Future<String> addClass(String gymUid, Map<String, dynamic> data) async {
    final ref = await _db.collection('gyms').doc(gymUid).collection('classes').add({
      ...data,
      'booked': 0,
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
    return ref.id;
  }

  Future<void> updateClass(String gymUid, String classId, Map<String, dynamic> data) async {
    await _db.collection('gyms').doc(gymUid).collection('classes').doc(classId).update({
      ...data,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> deleteClass(String gymUid, String classId) async {
    await _db.collection('gyms').doc(gymUid).collection('classes').doc(classId).delete();
  }
}
