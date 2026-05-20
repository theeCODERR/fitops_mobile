import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/gym_staff.dart';

class StaffRepository {
  StaffRepository({FirebaseFirestore? firestore}) : _db = firestore ?? FirebaseFirestore.instance;
  final FirebaseFirestore _db;

  Stream<List<GymStaff>> watchStaff(String gymUid) {
    return _db
        .collection('gyms')
        .doc(gymUid)
        .collection('staff')
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((s) => s.docs.map((d) => GymStaff.fromDoc(d.id, d.data())).toList());
  }
}
