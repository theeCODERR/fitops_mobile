import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../models/gym_member.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/format.dart';
import '../../providers/providers.dart';
import '../../widgets/status_chip.dart';

class MemberPortalScreen extends ConsumerWidget {
  const MemberPortalScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(sessionProvider)!;
    final gymUid = session.gymUid;
    final memberId = session.memberId!;
    final profile = ref.watch(gymProfileProvider(gymUid)).valueOrNull;
    final members = ref.watch(membersProvider(gymUid));
    final invoices = ref.watch(memberInvoicesProvider((gymUid: gymUid, memberId: memberId)));

    return Scaffold(
      body: CustomScrollView(
        slivers: [
          SliverToBoxAdapter(
            child: Container(
              decoration: BoxDecoration(gradient: AppTheme.heroGradient),
              padding: const EdgeInsets.fromLTRB(20, 56, 20, 28),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          profile?.gymName ?? 'Member Portal',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 24,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      IconButton(
                        onPressed: () => ref.read(authControllerProvider.notifier).signOut(),
                        icon: const Icon(Icons.logout_rounded, color: Colors.white),
                      ),
                    ],
                  ),
                  members.when(
                    data: (list) {
                      GymMember? m;
                      for (final x in list) {
                        if (x.id == memberId) {
                          m = x;
                          break;
                        }
                      }
                      if (m == null) return const SizedBox.shrink();
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const SizedBox(height: 16),
                          Text(
                            m.fullName,
                            style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w700),
                          ),
                          const SizedBox(height: 4),
                          StatusChip(status: m.status),
                        ],
                      );
                    },
                    loading: () => const SizedBox.shrink(),
                    error: (_, __) => const SizedBox.shrink(),
                  ),
                ],
              ),
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.all(16),
            sliver: SliverList(
              delegate: SliverChildListDelegate([
                Card(
                  child: ListTile(
                    leading: const Icon(Icons.qr_code_scanner_rounded, color: AppColors.primary),
                    title: const Text('Check in'),
                    subtitle: const Text('Scan gym QR at reception'),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => context.push('/member/scan'),
                  ),
                ),
                const SizedBox(height: 16),
                const Text('My invoices', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
                const SizedBox(height: 8),
                invoices.when(
                  loading: () => const Center(child: CircularProgressIndicator()),
                  error: (e, _) => Text('$e'),
                  data: (list) {
                    if (list.isEmpty) {
                      return const Card(
                        child: ListTile(title: Text('No invoices yet')),
                      );
                    }
                    return Column(
                      children: list.map((inv) {
                        return Card(
                          margin: const EdgeInsets.only(bottom: 8),
                          child: ListTile(
                            title: Text(inv.invoiceNumber),
                            subtitle: Text(
                              'Due ${formatDate(inv.dueDate)} · ${formatCurrency(inv.amountDue, profile: profile)}',
                            ),
                            trailing: StatusChip(status: inv.status),
                          ),
                        );
                      }).toList(),
                    );
                  },
                ),
              ]),
            ),
          ),
        ],
      ),
    );
  }
}
