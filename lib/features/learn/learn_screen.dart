import 'package:flutter/material.dart';

import '../../widgets/gradient_header.dart';

class LearnScreen extends StatelessWidget {
  const LearnScreen({super.key});

  @override
  Widget build(BuildContext context) {
    const topics = [
      ('Getting started', 'Set up your gym profile, plans, and add your first members.'),
      ('Billing basics', 'Create invoices, record payments, and track pending dues from Billing.'),
      ('Attendance', 'Use manual check-in or QR scan. Display your gym QR in the web Attendance page.'),
      ('Leads to members', 'Track prospects in Leads, then convert them when they join.'),
      ('Reports', 'View revenue trends and active vs expired memberships in Reports.'),
    ];

    return Scaffold(
      body: Column(
        children: [
          const GradientHeader(title: 'Learn', subtitle: 'FitOps guides'),
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: topics.length,
              itemBuilder: (_, i) {
                final t = topics[i];
                return Card(
                  margin: const EdgeInsets.only(bottom: 8),
                  child: ListTile(
                    leading: CircleAvatar(child: Text('${i + 1}')),
                    title: Text(t.$1, style: const TextStyle(fontWeight: FontWeight.w600)),
                    subtitle: Text(t.$2),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
