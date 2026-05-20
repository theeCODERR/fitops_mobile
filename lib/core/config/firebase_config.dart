/// Firebase options — fill from the same project as `artifacts/fitops/.env.local`
/// or run `flutterfire configure` to generate `firebase_options.dart`.
///
/// Optional dart-defines:
///   flutter run \
///     --dart-define=FIREBASE_API_KEY=... \
///     --dart-define=FIREBASE_APP_ID=... \
///     --dart-define=FIREBASE_PROJECT_ID=... \
///     --dart-define=FIREBASE_AUTH_DOMAIN=... \
///     --dart-define=FIREBASE_MESSAGING_SENDER_ID=...
class FirebaseConfig {
  static const apiKey = String.fromEnvironment(
    'FIREBASE_API_KEY',
    defaultValue: 'AIzaSyCe9PLjCsE0zGLcWm-7p9U4jiq9TKJxBTI',
  );
  static const appId = String.fromEnvironment(
    'FIREBASE_APP_ID',
    defaultValue: '1:294986372432:web:b979c4ea9e5cf4511b0855',
  );
  static const projectId = String.fromEnvironment(
    'FIREBASE_PROJECT_ID',
    defaultValue: 'fitops-754ff',
  );
  static const authDomain = String.fromEnvironment(
    'FIREBASE_AUTH_DOMAIN',
    defaultValue: 'fitops-754ff.firebaseapp.com',
  );
  static const messagingSenderId = String.fromEnvironment(
    'FIREBASE_MESSAGING_SENDER_ID',
    defaultValue: '294986372432',
  );

  static bool get isConfigured =>
      !apiKey.startsWith('YOUR_') && !projectId.startsWith('YOUR_');
}
