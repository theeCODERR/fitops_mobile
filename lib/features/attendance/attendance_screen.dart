import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/utils/format.dart';
import '../../providers/providers.dart';
import '../../widgets/gradient_header.dart';

class AttendanceScreen extends ConsumerStatefulWidget {
  const AttendanceScreen({super.key});

  @override
  ConsumerState<AttendanceScreen> createState() => _AttendanceScreenState();
}

class _AttendanceScreenState extends ConsumerState<AttendanceScreen> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final gymUid = ref.watch(sessionProvider)!.gymUid;
    final members = ref.watch(membersProvider(gymUid));
    final checkins = ref.watch(checkinsProvider(gymUid));
    final repo = ref.read(membersRepositoryProvider);

    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.push('/attendance/scan'),
        icon: const Icon(Icons.qr_code_scanner_rounded),
        label: const Text('Scan QR'),
      ),
      body: Column(
        children: [
          const GradientHeader(title: 'Attendance', subtitle: 'Check in members'),
          Padding(
            padding: const EdgeInsets.all(16),
            child: TextField(
              decoration: const InputDecoration(
                hintText: 'Search member to check in…',
                prefixIcon: Icon(Icons.search_rounded),
              ),
              onChanged: (v) => setState(() => _query = v),
            ),
          ),
          Expanded(
            flex: 2,
            child: members.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, _) => Center(child: Text('$e')),
              data: (all) {
                final filtered = repo.filterMembers(all, _query).take(8).toList();
                if (filtered.isEmpty) return const Center(child: Text('No members'));
                return ListView.builder(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  itemCount: filtered.length,
                  itemBuilder: (_, i) {
                    final m = filtered[i];
                    return Card(
                      child: ListTile(
                        title: Text(m.fullName),
                        subtitle: Text(m.memberCode),
                        trailing: IconButton(
                          icon: const Icon(Icons.login_rounded),
                          onPressed: () async {
                            await ref.read(checkinsRepositoryProvider).createManualCheckIn(
                                  gymUid: gymUid,
                                  memberId: m.id,
                                );
                            if (mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(content: Text('${m.fullName} checked in')),
                              );
                            }
                          },
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),
          const Padding(
            padding: EdgeInsets.fromLTRB(16, 8, 16, 4),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text('Today\'s log', style: TextStyle(fontWeight: FontWeight.w700)),
            ),
          ),
          Expanded(
            flex: 3,
            child: checkins.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, _) => Center(child: Text('$e')),
              data: (list) => ListView.builder(
                padding: const EdgeInsets.all(16),
                itemCount: list.length,
                itemBuilder: (_, i) {
                  final c = list[i];
                  return ListTile(
                    leading: const CircleAvatar(child: Icon(Icons.check_rounded)),
                    title: Text(c.memberName),
                    subtitle: Text(
                      c.checkedInAt != null ? formatDateTime(c.checkedInAt!) : '—',
                    ),
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }
}
