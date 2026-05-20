import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/utils/member_auth.dart';
import '../models/app_session.dart';
import '../models/gym_profile.dart';
import '../repositories/gym_repository.dart';

const _sessionKey = 'fitops.session.v1';

class AuthService {
  AuthService({
    FirebaseAuth? auth,
    FirebaseFirestore? firestore,
    GymRepository? gymRepository,
  })  : _auth = auth ?? FirebaseAuth.instance,
        _db = firestore ?? FirebaseFirestore.instance,
        _gymRepo = gymRepository ?? GymRepository();

  final FirebaseAuth _auth;
  final FirebaseFirestore _db;
  final GymRepository _gymRepo;

  Stream<User?> authStateChanges() => _auth.authStateChanges();

  User? get currentUser => _auth.currentUser;

  Future<AppSession?> loadPersistedSession() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_sessionKey);
    if (raw == null) return null;
    try {
      final map = jsonDecode(raw) as Map<String, dynamic>;
      return AppSession.fromJson(map);
    } catch (_) {
      return null;
    }
  }

  Future<void> _persistSession(AppSession session) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_sessionKey, jsonEncode(session.toJson()));
  }

  Future<void> clearSession() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_sessionKey);
  }

  Future<AppSession> signInStaffOrOwner({
    required String email,
    required String password,
    String? gymId,
    StaffRole? explicitRole,
  }) async {
    final cred = await _auth.signInWithEmailAndPassword(email: email.trim(), password: password);
    final uid = cred.user!.uid;

    // Owner path
    final ownerProfile = await _gymRepo.getGymProfile(uid);
    if (ownerProfile != null) {
      if (gymId != null && gymId.isNotEmpty) {
        final norm = normalizePublicGymCode(gymId);
        if (ownerProfile.gymId != null &&
            normalizePublicGymCode(ownerProfile.gymId!) != norm) {
          await _auth.signOut();
          throw Exception('Invalid Gym ID for this owner account.');
        }
      }
      final session = AppSession(gymUid: uid, role: StaffRole.owner);
      await _persistSession(session);
      return session;
    }

    // Member?
    final memberIdx = await _db.collection('memberAuthIndex').doc(uid).get();
    if (memberIdx.exists) {
      final data = memberIdx.data()!;
      final session = AppSession(
        gymUid: '${data['gymUid']}',
        role: StaffRole.owner,
        isMember: true,
        memberId: '${data['memberId']}',
      );
      await _persistSession(session);
      return session;
    }

    // Staff via index
    final staffIdx = await _db.collection('staffAuthIndex').doc(uid).get();
    if (!staffIdx.exists) {
      await _auth.signOut();
      throw Exception(
        'Staff access is not linked. Ask the owner to provision your login from Staff settings.',
      );
    }

    final idx = staffIdx.data()!;
    final gymUid = '${idx['gymUid']}';
    final staffId = '${idx['staffId']}';
    final staffDoc = await _db.collection('gyms').doc(gymUid).collection('staff').doc(staffId).get();
    if (!staffDoc.exists) {
      await _auth.signOut();
      throw Exception('Staff profile not found.');
    }
    final staff = staffDoc.data()!;
    if (staff['active'] != true) {
      await _auth.signOut();
      throw Exception('Staff account is inactive.');
    }

    final role = StaffRoleX.fromWire(staff['role'] as String?) ?? StaffRole.frontDesk;
    if (explicitRole != null && role != explicitRole) {
      await _auth.signOut();
      throw Exception('Selected role does not match your staff role.');
    }

    if (gymId != null && gymId.isNotEmpty) {
      final resolved = await _gymRepo.findGymUidByPublicCode(gymId);
      if (resolved == null || resolved != gymUid) {
        await _auth.signOut();
        throw Exception('Gym not found for this Gym ID.');
      }
    }

    final session = AppSession(gymUid: gymUid, role: role, staffId: staffId);
    await _persistSession(session);
    return session;
  }

  Future<AppSession> signInMember({
    required String phone,
    required String password,
  }) async {
    final digits = normalizeMemberPhoneDigits(phone);
    if (digits.length < 6) {
      throw Exception('Enter a valid mobile number.');
    }

    final lookup = await _db.collection('memberPortalPhoneLookup').doc(digits).collection('memberships').get();
    if (lookup.docs.isEmpty) {
      throw Exception('No portal access for this number. Ask your gym to enable member portal.');
    }

    Object? lastError;
    for (final doc in lookup.docs) {
      final gymUid = doc.id;
      final email = buildMemberPortalLoginEmail(gymUid, digits);
      try {
        await _auth.signInWithEmailAndPassword(email: email, password: password);
        final idx = await _db.collection('memberAuthIndex').doc(_auth.currentUser!.uid).get();
        if (!idx.exists) throw Exception('Member mapping missing.');
        final data = idx.data()!;
        final session = AppSession(
          gymUid: gymUid,
          role: StaffRole.owner,
          isMember: true,
          memberId: '${data['memberId']}',
        );
        await _persistSession(session);
        return session;
      } catch (e) {
        lastError = e;
      }
    }

    throw Exception(
      lastError?.toString().replaceFirst('Exception: ', '') ??
          'Incorrect mobile number or password.',
    );
  }

  Future<void> signOut() async {
    await clearSession();
    await _auth.signOut();
  }

  Future<GymProfile?> getOwnerGymProfile(String gymUid) => _gymRepo.getGymProfile(gymUid);
}
