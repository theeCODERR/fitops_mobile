import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';

import '../core/config/firebase_config.dart';
import '../core/utils/member_auth.dart';

/// Default portal password for new member accounts (Firebase minimum 6 chars).
const String defaultMemberPortalPassword = 'member';

const _secondaryAppName = 'fitops-member-provisioning';

class MemberPortalService {
  MemberPortalService({
    FirebaseFirestore? firestore,
  }) : _db = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _db;

  Future<FirebaseAuth> _secondaryAuth() async {
    FirebaseApp app;
    try {
      app = Firebase.app(_secondaryAppName);
    } catch (_) {
      app = await Firebase.initializeApp(
        name: _secondaryAppName,
        options: FirebaseOptions(
          apiKey: FirebaseConfig.apiKey,
          appId: FirebaseConfig.appId,
          projectId: FirebaseConfig.projectId,
          messagingSenderId: FirebaseConfig.messagingSenderId,
          authDomain: FirebaseConfig.authDomain,
        ),
      );
    }
    return FirebaseAuth.instanceFor(app: app);
  }

  Future<String> provisionMemberAuthAccount({
    required String gymUid,
    required String memberId,
    required String phone,
    String? password,
  }) async {
    final phoneNorm = normalizeMemberPhoneDigits(phone);
    if (phoneNorm.isEmpty) throw Exception('Phone number is required.');
    final pwd = password ?? defaultMemberPortalPassword;
    if (pwd.length < 6) throw Exception('Password must be at least 6 characters.');

    final email = buildMemberPortalLoginEmail(gymUid, phoneNorm);
    final auth = await _secondaryAuth();
    final cred = await auth.createUserWithEmailAndPassword(email: email, password: pwd);

    await _db.collection('gyms').doc(gymUid).collection('memberAuth').doc(cred.user!.uid).set({
      'memberId': memberId,
      'phoneNormalized': phoneNorm,
      'loginEmail': email,
      'createdAt': FieldValue.serverTimestamp(),
    });

    await _db.collection('memberAuthIndex').doc(cred.user!.uid).set({
      'gymUid': gymUid,
      'memberId': memberId,
      'phoneNormalized': phoneNorm,
      'loginEmail': email,
      'createdAt': FieldValue.serverTimestamp(),
    });

    await _db
        .collection('memberPortalPhoneLookup')
        .doc(phoneNorm)
        .collection('memberships')
        .doc(gymUid)
        .set({
      'memberId': memberId,
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));

    try {
      await auth.signOut();
    } catch (_) {}

    return cred.user!.uid;
  }

  /// Owner resets portal password (works when member still uses default password).
  Future<void> updateMemberPortalPassword({
    required String gymUid,
    required String phone,
    required String newPassword,
  }) async {
    final phoneNorm = normalizeMemberPhoneDigits(phone);
    if (phoneNorm.isEmpty) throw Exception('Phone number is required.');
    if (newPassword.length < 6) throw Exception('New password must be at least 6 characters.');

    final email = buildMemberPortalLoginEmail(gymUid, phoneNorm);
    final auth = await _secondaryAuth();
    try {
      UserCredential cred;
      try {
        cred = await auth.signInWithEmailAndPassword(
          email: email,
          password: defaultMemberPortalPassword,
        );
      } on FirebaseAuthException catch (e) {
        if (e.code == 'wrong-password' || e.code == 'invalid-credential') {
          throw Exception(
            'Could not sign in with the default portal password. The member may have changed it in the portal. '
            'Ask them to change it while signed in, or reset the account in Firebase Authentication.',
          );
        }
        rethrow;
      }
      await cred.user!.updatePassword(newPassword);
    } finally {
      try {
        await auth.signOut();
      } catch (_) {}
    }
  }
}
