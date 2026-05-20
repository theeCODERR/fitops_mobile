import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app.dart';
import 'core/theme/app_colors.dart';
import 'services/firebase_bootstrap.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  FlutterError.onError = (details) {
    FlutterError.presentError(details);
    debugPrint('[FitOps] ${details.exceptionAsString()}');
  };

  Object? startupError;
  try {
    await FirebaseBootstrap.ensureInitialized();
  } catch (e, st) {
    startupError = e;
    debugPrint('[FitOps] Firebase init failed: $e\n$st');
  }

  runApp(
    ProviderScope(
      child: startupError != null
          ? _StartupErrorApp(message: '$startupError')
          : const FitOpsApp(),
    ),
  );
}

class _StartupErrorApp extends StatelessWidget {
  const _StartupErrorApp({required this.message});
  final String message;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      home: Scaffold(
        backgroundColor: AppColors.background,
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(Icons.error_outline_rounded,
                    color: AppColors.error, size: 48),
                const SizedBox(height: 16),
                const Text(
                  'FitOps could not start',
                  style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 12),
                Text(message, style: const TextStyle(color: AppColors.textSecondary)),
                if (kIsWeb) ...[
                  const SizedBox(height: 16),
                  const Text(
                    'Web preview tip: hard-refresh the page (Ctrl+Shift+R) after the dev server restarts.',
                    style: TextStyle(fontSize: 13, color: AppColors.textMuted),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
