import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_colors.dart';
import '../../core/utils/format.dart';
import '../../models/gym_checkin.dart';
import '../../models/gym_invoice.dart';
import '../../models/app_session.dart';
import '../../models/gym_member.dart';
import '../../services/local_photo_service.dart';
import '../../providers/providers.dart';
import '../../services/member_portal_service.dart';
import '../../widgets/app_back_button.dart';
import '../../widgets/detail_cards.dart';
import '../../widgets/status_chip.dart';

class MemberDetailScreen extends ConsumerStatefulWidget {
  const MemberDetailScreen({super.key, required this.memberId});

  final String memberId;

  @override
  ConsumerState<MemberDetailScreen> createState() => _MemberDetailScreenState();
}

class _MemberDetailScreenState extends ConsumerState<MemberDetailScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabs;
  final _pwNew = TextEditingController();
  final _pwConfirm = TextEditingController();
  bool _obscurePw = true;
  bool _portalBusy = false;
  bool _pwBusy = false;
  final _imagePicker = ImagePicker();
  int _photoVersion = 0;

  @override
  void initState() {
    super.initState();
    _tabs = TabController(length: 3, vsync: this);
  }

  @override
  void dispose() {
    _tabs.dispose();
    _pwNew.dispose();
    _pwConfirm.dispose();
    super.dispose();
  }

  String _genderLabel(String? g) {
    if (g == null || g.isEmpty || g == 'unspecified') return '—';
    return g[0].toUpperCase() + g.substring(1);
  }

  Future<void> _changePhoto(String gymUid, GymMember member) async {
    final picked = await _imagePicker.pickImage(
      source: ImageSource.gallery,
      maxWidth: 1024,
      imageQuality: 85,
    );
    if (picked == null || !mounted) return;
    try {
      await LocalPhotoService().savePhoto(
        gymUid: gymUid,
        entity: PhotoEntity.members,
        id: member.id,
        source: File(picked.path),
      );
      if (mounted) {
        setState(() => _photoVersion++);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Photo saved on this device')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$e')));
      }
    }
  }

  Future<void> _checkIn(String gymUid) async {
    await ref.read(checkinsRepositoryProvider).createManualCheckIn(
          gymUid: gymUid,
          memberId: widget.memberId,
        );
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Member checked in')),
      );
    }
  }

  Future<void> _provisionPortal(GymMember member, String gymUid) async {
    if (member.phone.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Add a phone number before setting up portal login')),
      );
      return;
    }
    setState(() => _portalBusy = true);
    try {
      final authUid = await ref.read(memberPortalServiceProvider).provisionMemberAuthAccount(
            gymUid: gymUid,
            memberId: member.id,
            phone: member.phone,
          );
      await ref.read(membersRepositoryProvider).updateMember(gymUid, member.id, {'authUid': authUid});
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Portal ready. Default password is "$defaultMemberPortalPassword" until changed.',
            ),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$e')));
      }
    } finally {
      if (mounted) setState(() => _portalBusy = false);
    }
  }

  Future<void> _changePortalPassword(GymMember member, String gymUid) async {
    if (_pwNew.text != _pwConfirm.text) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Passwords do not match')),
      );
      return;
    }
    if (_pwNew.text.length < 6) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Password must be at least 6 characters')),
      );
      return;
    }
    setState(() => _pwBusy = true);
    try {
      await ref.read(memberPortalServiceProvider).updateMemberPortalPassword(
            gymUid: gymUid,
            phone: member.phone,
            newPassword: _pwNew.text,
          );
      _pwNew.clear();
      _pwConfirm.clear();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Portal password updated')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$e')));
      }
    } finally {
      if (mounted) setState(() => _pwBusy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final session = ref.watch(sessionProvider)!;
    final gymUid = session.gymUid;
    final isOwner = session.isOwner;
    final profile = ref.watch(gymProfileProvider(gymUid)).valueOrNull;
    final members = ref.watch(membersProvider(gymUid));
    final invoices = ref.watch(memberInvoicesProvider((gymUid: gymUid, memberId: widget.memberId)));
    final checkins = ref.watch(memberCheckinsProvider((gymUid: gymUid, memberId: widget.memberId)));

    return members.when(
      loading: () => const Scaffold(body: Center(child: CircularProgressIndicator())),
      error: (e, _) => Scaffold(body: Center(child: Text('$e'))),
      data: (list) {
        GymMember? m;
        for (final x in list) {
          if (x.id == widget.memberId) {
            m = x;
            break;
          }
        }
        if (m == null) {
          return Scaffold(
            appBar: AppBar(
              leading: const AppBackButton(),
              automaticallyImplyLeading: false,
              title: const Text('Member'),
            ),
            body: const Center(child: Text('Member not found')),
          );
        }
        final member = m;

        return Scaffold(
          backgroundColor: AppColors.background,
          body: NestedScrollView(
            headerSliverBuilder: (context, innerBoxIsScrolled) => [
              SliverToBoxAdapter(
                child: MemberProfileHeader(
                  key: ValueKey('member_photo_$_photoVersion'),
                  gymUid: gymUid,
                  memberId: member.id,
                  fullName: member.fullName,
                  memberCode: member.memberCode,
                  hasLocalPhoto: member.hasLocalPhoto,
                  statusChip: StatusChip(status: member.status),
                  planName: member.currentPlanName,
                  membershipEndDate: member.membershipEndDate != null
                      ? formatDate(member.membershipEndDate)
                      : null,
                  onEdit: () => context.push('/members/${widget.memberId}/edit'),
                  showUploadBadge: ref.read(sessionProvider)?.role == StaffRole.owner,
                  onPhotoTap: ref.read(sessionProvider)?.role == StaffRole.owner
                      ? () => _changePhoto(gymUid, member)
                      : null,
                ),
              ),
              SliverPersistentHeader(
                pinned: true,
                delegate: _TabBarDelegate(
                  TabBar(
                    controller: _tabs,
                    labelColor: AppColors.primary,
                    unselectedLabelColor: AppColors.textMuted,
                    indicatorColor: AppColors.primary,
                    tabs: const [
                      Tab(text: 'Overview'),
                      Tab(text: 'Billing'),
                      Tab(text: 'Attendance'),
                    ],
                  ),
                ),
              ),
            ],
            body: TabBarView(
              controller: _tabs,
              children: [
                _OverviewTab(
                  member: member,
                  profile: profile,
                  isOwner: isOwner,
                  gymUid: gymUid,
                  portalBusy: _portalBusy,
                  pwBusy: _pwBusy,
                  obscurePw: _obscurePw,
                  pwNew: _pwNew,
                  pwConfirm: _pwConfirm,
                  genderLabel: _genderLabel(member.gender),
                  onCheckIn: () => _checkIn(gymUid),
                  onProvision: () => _provisionPortal(member, gymUid),
                  onChangePassword: () => _changePortalPassword(member, gymUid),
                  onToggleObscure: () => setState(() => _obscurePw = !_obscurePw),
                ),
                _BillingTab(
                  invoices: invoices,
                  profile: profile,
                  memberId: widget.memberId,
                ),
                _AttendanceTab(checkins: checkins, onCheckIn: () => _checkIn(gymUid)),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _OverviewTab extends StatelessWidget {
  const _OverviewTab({
    required this.member,
    required this.profile,
    required this.isOwner,
    required this.gymUid,
    required this.portalBusy,
    required this.pwBusy,
    required this.obscurePw,
    required this.pwNew,
    required this.pwConfirm,
    required this.genderLabel,
    required this.onCheckIn,
    required this.onProvision,
    required this.onChangePassword,
    required this.onToggleObscure,
  });

  final GymMember member;
  final dynamic profile;
  final bool isOwner;
  final String gymUid;
  final bool portalBusy;
  final bool pwBusy;
  final bool obscurePw;
  final TextEditingController pwNew;
  final TextEditingController pwConfirm;
  final String genderLabel;
  final VoidCallback onCheckIn;
  final VoidCallback onProvision;
  final VoidCallback onChangePassword;
  final VoidCallback onToggleObscure;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
      children: [
        Row(
          children: [
            Expanded(
              child: FilledButton.icon(
                onPressed: onCheckIn,
                icon: const Icon(Icons.qr_code_scanner_rounded, size: 20),
                label: const Text('Check in'),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: OutlinedButton.icon(
                onPressed: () => context.push('/members/${member.id}/edit'),
                icon: const Icon(Icons.edit_rounded, size: 20),
                label: const Text('Edit'),
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        DetailSectionCard(
          title: 'Contact',
          icon: Icons.contact_phone_rounded,
          children: [
            DetailInfoTile(
              label: 'Phone',
              value: member.phone,
              copyValue: member.phone,
              icon: Icons.phone_rounded,
            ),
            DetailInfoTile(
              label: 'Email',
              value: member.email ?? '—',
              copyValue: member.email,
              icon: Icons.email_rounded,
            ),
            DetailInfoTile(
              label: 'Alternate phone',
              value: member.alternatePhone ?? '—',
              icon: Icons.phone_android_rounded,
            ),
          ],
        ),
        const SizedBox(height: 12),
        DetailSectionCard(
          title: 'Membership',
          icon: Icons.card_membership_rounded,
          children: [
            DetailInfoTile(
              label: 'Plan',
              value: member.currentPlanName ?? '—',
              icon: Icons.fitness_center_rounded,
            ),
            DetailInfoTile(
              label: 'Ends',
              value: formatDate(member.membershipEndDate),
              icon: Icons.event_rounded,
            ),
            DetailInfoTile(
              label: 'Joining date',
              value: formatDate(member.joiningDate),
              icon: Icons.calendar_today_rounded,
            ),
            DetailInfoTile(
              label: 'Member code',
              value: member.memberCode,
              copyValue: member.memberCode,
              icon: Icons.badge_rounded,
            ),
          ],
        ),
        const SizedBox(height: 12),
        DetailSectionCard(
          title: 'Payment',
          icon: Icons.payments_rounded,
          children: [
            DetailInfoTile(
              label: 'Last payment',
              value: member.lastPaymentAmount != null && member.lastPaymentAmount! > 0
                  ? formatCurrency(member.lastPaymentAmount!, profile: profile)
                  : '—',
              valueColor: AppColors.success,
            ),
            DetailInfoTile(
              label: 'Pending dues',
              value: member.pendingDues > 0
                  ? formatCurrency(member.pendingDues, profile: profile)
                  : '—',
              valueColor: member.pendingDues > 0 ? AppColors.warning : null,
            ),
          ],
        ),
        const SizedBox(height: 12),
        DetailSectionCard(
          title: 'Personal',
          icon: Icons.person_outline_rounded,
          children: [
            DetailInfoTile(label: 'Gender', value: genderLabel),
            DetailInfoTile(
              label: 'Age',
              value: member.age != null ? '${member.age}' : '—',
            ),
            DetailInfoTile(
              label: 'Address',
              value: member.address ?? '—',
            ),
            if (member.notes != null && member.notes!.trim().isNotEmpty)
              DetailInfoTile(
                label: 'Notes',
                value: member.notes!.trim(),
              ),
          ],
        ),
        if (isOwner) ...[
          const SizedBox(height: 12),
          _PortalLoginCard(
            member: member,
            portalBusy: portalBusy,
            pwBusy: pwBusy,
            obscurePw: obscurePw,
            pwNew: pwNew,
            pwConfirm: pwConfirm,
            onProvision: onProvision,
            onChangePassword: onChangePassword,
            onToggleObscure: onToggleObscure,
          ),
        ],
      ],
    );
  }
}

class _PortalLoginCard extends StatelessWidget {
  const _PortalLoginCard({
    required this.member,
    required this.portalBusy,
    required this.pwBusy,
    required this.obscurePw,
    required this.pwNew,
    required this.pwConfirm,
    required this.onProvision,
    required this.onChangePassword,
    required this.onToggleObscure,
  });

  final GymMember member;
  final bool portalBusy;
  final bool pwBusy;
  final bool obscurePw;
  final TextEditingController pwNew;
  final TextEditingController pwConfirm;
  final VoidCallback onProvision;
  final VoidCallback onChangePassword;
  final VoidCallback onToggleObscure;

  @override
  Widget build(BuildContext context) {
    return DetailSectionCard(
      title: 'Member portal login',
      icon: Icons.lock_person_rounded,
      trailing: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
          color: member.hasPortalLogin
              ? AppColors.success.withValues(alpha: 0.12)
              : AppColors.surfaceAlt,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text(
          member.hasPortalLogin ? 'Provisioned' : 'Not set up',
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w600,
            color: member.hasPortalLogin ? AppColors.success : AppColors.textMuted,
          ),
        ),
      ),
      children: [
        Text(
          member.hasPortalLogin
              ? 'Member signs in with their mobile number and password on the member login page.'
              : 'Set up portal access so this member can view invoices and check in from their phone.',
          style: const TextStyle(fontSize: 13, color: AppColors.textSecondary, height: 1.4),
        ),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: AppColors.surfaceAlt,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Mobile: ${member.phone}', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
              if (member.hasPortalLogin)
                Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text(
                    'Default password: $defaultMemberPortalPassword (until they change it)',
                    style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                  ),
                ),
            ],
          ),
        ),
        if (!member.hasPortalLogin) ...[
          const SizedBox(height: 14),
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed: portalBusy || member.phone.trim().isEmpty ? null : onProvision,
              child: portalBusy
                  ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                    )
                  : const Text('Set up portal'),
            ),
          ),
        ],
        if (member.hasPortalLogin) ...[
          const SizedBox(height: 20),
          const Divider(),
          const SizedBox(height: 12),
          const Text(
            'Change portal password',
            style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 4),
          const Text(
            'Works if the member still uses the default password, or you are resetting it for them.',
            style: TextStyle(fontSize: 12, color: AppColors.textMuted, height: 1.35),
          ),
          const SizedBox(height: 14),
          TextField(
            controller: pwNew,
            obscureText: obscurePw,
            decoration: InputDecoration(
              labelText: 'New password',
              suffixIcon: IconButton(
                icon: Icon(obscurePw ? Icons.visibility_off_rounded : Icons.visibility_rounded),
                onPressed: onToggleObscure,
              ),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: pwConfirm,
            obscureText: obscurePw,
            decoration: const InputDecoration(labelText: 'Confirm new password'),
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed: pwBusy ? null : onChangePassword,
              child: pwBusy
                  ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                    )
                  : const Text('Update portal password'),
            ),
          ),
        ],
      ],
    );
  }
}

class _BillingTab extends StatelessWidget {
  const _BillingTab({
    required this.invoices,
    required this.profile,
    required this.memberId,
  });

  final AsyncValue<List<GymInvoice>> invoices;
  final dynamic profile;
  final String memberId;

  @override
  Widget build(BuildContext context) {
    return invoices.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Center(child: Text('$e')),
      data: (inv) {
        if (inv.isEmpty) {
          return const Center(child: Text('No invoices yet'));
        }
        return ListView.separated(
          padding: const EdgeInsets.all(16),
          itemCount: inv.length,
          separatorBuilder: (_, __) => const SizedBox(height: 10),
          itemBuilder: (_, i) {
            final item = inv[i];
            return DetailSectionCard(
              title: item.invoiceNumber,
              trailing: StatusChip(status: item.status),
              children: [
                DetailInfoTile(
                  label: 'Total',
                  value: formatCurrency(item.total, profile: profile),
                ),
                DetailInfoTile(
                  label: 'Paid',
                  value: formatCurrency(item.paidAmount, profile: profile),
                  valueColor: AppColors.success,
                ),
                DetailInfoTile(
                  label: 'Amount due',
                  value: formatCurrency(item.amountDue, profile: profile),
                  valueColor: item.amountDue > 0 ? AppColors.error : null,
                ),
                DetailInfoTile(label: 'Due date', value: formatDate(item.dueDate)),
                const SizedBox(height: 8),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton(
                    onPressed: () => context.push('/billing/$memberId/${item.id}'),
                    child: const Text('View invoice'),
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }
}

class _AttendanceTab extends StatelessWidget {
  const _AttendanceTab({required this.checkins, required this.onCheckIn});

  final AsyncValue<List<GymCheckIn>> checkins;
  final VoidCallback onCheckIn;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(16),
          child: SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: onCheckIn,
              icon: const Icon(Icons.login_rounded),
              label: const Text('Check in now'),
            ),
          ),
        ),
        Expanded(
          child: checkins.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (e, _) => Center(child: Text('$e')),
            data: (list) {
              if (list.isEmpty) {
                return const Center(child: Text('No check-ins recorded'));
              }
              return ListView.separated(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                itemCount: list.length,
                separatorBuilder: (_, __) => const SizedBox(height: 8),
                itemBuilder: (_, i) {
                  final c = list[i];
                  return Card(
                    child: ListTile(
                      leading: CircleAvatar(
                        backgroundColor: AppColors.primary.withValues(alpha: 0.12),
                        child: const Icon(Icons.check_rounded, color: AppColors.primary, size: 20),
                      ),
                      title: Text(c.memberName),
                      subtitle: Text(
                        c.checkedInAt != null ? formatDateTime(c.checkedInAt!) : '—',
                      ),
                    ),
                  );
                },
              );
            },
          ),
        ),
      ],
    );
  }
}

class _TabBarDelegate extends SliverPersistentHeaderDelegate {
  _TabBarDelegate(this.tabBar);
  final TabBar tabBar;

  @override
  double get minExtent => tabBar.preferredSize.height;

  @override
  double get maxExtent => tabBar.preferredSize.height;

  @override
  Widget build(BuildContext context, double shrinkOffset, bool overlapsContent) {
    return Material(
      color: AppColors.surface,
      elevation: overlapsContent ? 2 : 0,
      child: tabBar,
    );
  }

  @override
  bool shouldRebuild(covariant _TabBarDelegate oldDelegate) => false;
}
