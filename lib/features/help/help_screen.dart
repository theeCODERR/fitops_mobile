import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../providers/providers.dart';
import '../../widgets/gradient_header.dart';

class HelpScreen extends ConsumerStatefulWidget {
  const HelpScreen({super.key});

  @override
  ConsumerState<HelpScreen> createState() => _HelpScreenState();
}

class _HelpScreenState extends ConsumerState<HelpScreen> {
  final _message = TextEditingController();

  @override
  void dispose() {
    _message.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final gymUid = ref.watch(sessionProvider)!.gymUid;
    final profile = ref.watch(gymProfileProvider(gymUid)).valueOrNull;

    const faqs = [
      ('How do I add a member?', 'Go to Members → Add, or use the + button on the dashboard.'),
      ('How does QR check-in work?', 'Attendance → Scan QR. Members can scan the gym QR from the member app.'),
      ('How do I record a payment?', 'Billing → tap an invoice → Record full payment.'),
      ('Can staff use the app?', 'Yes — provision staff login from the web Staff page, then sign in here.'),
    ];

    return Scaffold(
      body: Column(
        children: [
          const GradientHeader(title: 'Help', subtitle: 'FAQ & support'),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                ...faqs.map(
                  (f) => Card(
                    margin: const EdgeInsets.only(bottom: 8),
                    child: ExpansionTile(
                      title: Text(f.$1, style: const TextStyle(fontWeight: FontWeight.w600)),
                      children: [Padding(padding: const EdgeInsets.all(16), child: Text(f.$2))],
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                const Text('Message support', style: TextStyle(fontWeight: FontWeight.w700)),
                const SizedBox(height: 8),
                TextField(
                  controller: _message,
                  maxLines: 4,
                  decoration: const InputDecoration(hintText: 'Describe your question…'),
                ),
                const SizedBox(height: 12),
                FilledButton(
                  onPressed: () async {
                    if (_message.text.trim().isEmpty) return;
                    await FirebaseFirestore.instance.collection('helpConversations').add({
                      'gymUid': gymUid,
                      'gymName': profile?.gymName ?? '',
                      'message': _message.text.trim(),
                      'from': 'mobile',
                      'createdAt': FieldValue.serverTimestamp(),
                    });
                    _message.clear();
                    if (mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Message sent')),
                      );
                    }
                  },
                  child: const Text('Send message'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
