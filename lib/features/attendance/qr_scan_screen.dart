import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../../core/utils/qr_attendance.dart';
import '../../providers/providers.dart';
import '../../widgets/app_back_button.dart';

class QrScanScreen extends ConsumerStatefulWidget {
  const QrScanScreen({super.key});

  @override
  ConsumerState<QrScanScreen> createState() => _QrScanScreenState();
}

class _QrScanScreenState extends ConsumerState<QrScanScreen> {
  bool _handled = false;

  Future<void> _onDetect(String raw) async {
    if (_handled) return;
    _handled = true;
    final gymUid = ref.read(sessionProvider)!.gymUid;
    final parsed = parseAttendanceQr(raw);

    try {
      switch (parsed) {
        case MemberQr(:final memberId):
          await ref.read(checkinsRepositoryProvider).createManualCheckIn(
                gymUid: gymUid,
                memberId: memberId,
              );
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Member checked in')),
            );
            Navigator.pop(context);
          }
        case GymQr():
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Gym QR — use member QR for check-in')),
            );
          }
        case UnknownQr():
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Unrecognized QR code')),
            );
          }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$e')));
      }
    } finally {
      _handled = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: const AppBackButton(),
        automaticallyImplyLeading: false,
        title: const Text('Scan QR'),
      ),
      body: MobileScanner(
        onDetect: (capture) {
          final barcodes = capture.barcodes;
          for (final b in barcodes) {
            final raw = b.rawValue;
            if (raw != null && raw.isNotEmpty) {
              _onDetect(raw);
              break;
            }
          }
        },
      ),
    );
  }
}
