import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../providers/providers.dart';
import '../../widgets/gradient_header.dart';

class ReportBugScreen extends ConsumerStatefulWidget {
  const ReportBugScreen({super.key});

  @override
  ConsumerState<ReportBugScreen> createState() => _ReportBugScreenState();
}

class _ReportBugScreenState extends ConsumerState<ReportBugScreen> {
  final _title = TextEditingController();
  final _desc = TextEditingController();

  @override
  void dispose() {
    _title.dispose();
    _desc.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final gymUid = ref.watch(sessionProvider)!.gymUid;
    final profile = ref.watch(gymProfileProvider(gymUid)).valueOrNull;

    return Scaffold(
      body: Column(
        children: [
          const GradientHeader(title: 'Report a bug', subtitle: 'We\'ll look into it'),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(20),
              children: [
                TextField(
                  controller: _title,
                  decoration: const InputDecoration(labelText: 'Title'),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _desc,
                  maxLines: 6,
                  decoration: const InputDecoration(labelText: 'What happened?'),
                ),
                const SizedBox(height: 24),
                FilledButton(
                  onPressed: () async {
                    if (_title.text.trim().isEmpty) return;
                    await FirebaseFirestore.instance.collection('founderBugReports').add({
                      'gymUid': gymUid,
                      'gymName': profile?.gymName ?? '',
                      'title': _title.text.trim(),
                      'description': _desc.text.trim(),
                      'source': 'mobile',
                      'status': 'open',
                      'createdAt': FieldValue.serverTimestamp(),
                    });
                    if (mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Bug report submitted')),
                      );
                      Navigator.pop(context);
                    }
                  },
                  child: const Text('Submit report'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
