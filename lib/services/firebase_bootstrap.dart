import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

import '../core/config/firebase_config.dart';

class FirebaseBootstrap {
  static bool initialized = false;

  static Future<void> ensureInitialized() async {
    if (initialized) return;

    if (!FirebaseConfig.isConfigured) {
      debugPrint(
        '[FitOps] Firebase not configured. Run flutterfire configure or pass --dart-define FIREBASE_* values.',
      );
    }

    await Firebase.initializeApp(
      options: FirebaseOptions(
        apiKey: FirebaseConfig.apiKey,
        appId: FirebaseConfig.appId,
        projectId: FirebaseConfig.projectId,
        messagingSenderId: FirebaseConfig.messagingSenderId,
        authDomain: FirebaseConfig.authDomain,
      ),
    );
    initialized = true;
  }
}
