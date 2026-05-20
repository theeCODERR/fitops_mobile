import 'package:cloud_firestore/cloud_firestore.dart';

import '../core/utils/member_status.dart';
import '../models/gym_member.dart';
import '../services/local_photo_service.dart';

class MembersRepository {
  MembersRepository({FirebaseFirestore? firestore}) : _db = firestore ?? FirebaseFirestore.instance;
  final FirebaseFirestore _db;

  CollectionReference<Map<String, dynamic>> _members(String gymUid) =>
      _db.collection('gyms').doc(gymUid).collection('members');

  Stream<List<GymMember>> watchMembers(String gymUid, {int limit = 500}) {
    return _members(gymUid)
        .orderBy('createdAt', descending: true)
        .limit(limit)
        .snapshots()
        .map((snap) {
      final list = snap.docs.map((d) => GymMember.fromDoc(d.id, d.data())).toList();
      return list
          .map((m) => GymMember(
                id: m.id,
                fullName: m.fullName,
                phone: m.phone,
                status: resolveMemberStatus(m),
                memberCode: m.memberCode,
                email: m.email,
                gender: m.gender,
                joiningDate: m.joiningDate,
                address: m.address,
                pendingDues: m.pendingDues,
                lastPaymentAmount: m.lastPaymentAmount,
                currentPlanId: m.currentPlanId,
                currentPlanName: m.currentPlanName,
                membershipEndDate: m.membershipEndDate,
                notes: m.notes,
                authUid: m.authUid,
                alternatePhone: m.alternatePhone,
                age: m.age,
                hasLocalPhoto: m.hasLocalPhoto,
              ))
          .toList();
    });
  }

  Future<GymMember?> getMember(String gymUid, String memberId) async {
    final snap = await _members(gymUid).doc(memberId).get();
    if (!snap.exists) return null;
    final m = GymMember.fromDoc(snap.id, snap.data()!);
    return GymMember(
      id: m.id,
      fullName: m.fullName,
      phone: m.phone,
      status: resolveMemberStatus(m),
      memberCode: m.memberCode,
      email: m.email,
      gender: m.gender,
      joiningDate: m.joiningDate,
      address: m.address,
      pendingDues: m.pendingDues,
      lastPaymentAmount: m.lastPaymentAmount,
      currentPlanId: m.currentPlanId,
      currentPlanName: m.currentPlanName,
      membershipEndDate: m.membershipEndDate,
      notes: m.notes,
      authUid: m.authUid,
      alternatePhone: m.alternatePhone,
      age: m.age,
      hasLocalPhoto: m.hasLocalPhoto,
    );
  }

  Future<String> addMember(String gymUid, Map<String, dynamic> data) async {
    final phone = '${data['phone'] ?? ''}'.trim();
    final phoneNorm = phone.replaceAll(RegExp(r'\D'), '');
    final code =
        'M-${DateTime.now().millisecondsSinceEpoch.toRadixString(36).substring(0, 4).toUpperCase()}${DateTime.now().microsecond.toRadixString(36).substring(0, 4).toUpperCase()}';
    final ref = await _members(gymUid).add({
      ...data,
      'phone': phone,
      'phoneNormalized': phoneNorm,
      'memberCode': code,
      'status': data['status'] ?? 'active',
      'pendingDues': 0,
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
    return ref.id;
  }

  Future<void> updateMember(String gymUid, String memberId, Map<String, dynamic> data) async {
    await _members(gymUid).doc(memberId).update({
      ...data,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> deleteMember(String gymUid, String memberId) async {
    await _members(gymUid).doc(memberId).delete();
    await LocalPhotoService().deletePhotoFile(gymUid, PhotoEntity.members, memberId);
  }

  Future<void> syncExpiredStatuses(String gymUid, List<GymMember> members) async {
    final today = DateTime.now();
    final t0 = DateTime(today.year, today.month, today.day);
    for (final m in members) {
      if (m.status == 'frozen' || m.status == 'expired') continue;
      final end = m.membershipEndDate;
      if (end == null || end.isEmpty) continue;
      try {
        final d = DateTime.parse(end);
        final end0 = DateTime(d.year, d.month, d.day);
        if (end0.isBefore(t0)) {
          await updateMember(gymUid, m.id, {'status': 'expired'});
        }
      } catch (_) {}
    }
  }

  List<GymMember> filterMembers(List<GymMember> all, String query) {
    final q = query.trim().toLowerCase();
    if (q.isEmpty) return all;
    return all.where((m) {
      return m.fullName.toLowerCase().contains(q) ||
          m.phone.contains(q) ||
          m.memberCode.toLowerCase().contains(q);
    }).toList();
  }
}
