import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_colors.dart';
import '../../core/utils/format.dart';
import '../../core/utils/member_status.dart';
import '../../models/app_session.dart';
import '../../models/gym_member.dart';
import '../../providers/providers.dart';
import '../../services/local_photo_service.dart';
import '../../widgets/design_system.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/person_avatar.dart';
import '../../widgets/ui_motion.dart';

class MembersScreen extends ConsumerStatefulWidget {
  const MembersScreen({super.key});

  @override
  ConsumerState<MembersScreen> createState() => _MembersScreenState();
}

class _MembersScreenState extends ConsumerState<MembersScreen> {
  String _query = '';
  String _status = 'all';

  static const _filters = [
    ('all', 'All Members'),
    ('active', 'Active'),
    ('pending', 'Pending'),
    ('expiring', 'Expiring'),
    ('expired', 'Expired'),
    ('frozen', 'Frozen'),
  ];

  @override
  Widget build(BuildContext context) {
    final session = ref.watch(sessionProvider)!;
    final gymUid = session.gymUid;
    final canUploadPhotos = session.role == StaffRole.owner;
    final profile = ref.watch(gymProfileProvider(gymUid)).valueOrNull;
    final membersAsync = ref.watch(membersProvider(gymUid));
    final repo = ref.read(membersRepositoryProvider);

    final selectedLabel =
        _filters.firstWhere((f) => f.$1 == _status, orElse: () => _filters.first).$2;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        title: const Text('Manager'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () => context.canPop() ? context.pop() : context.go('/'),
        ),
      ),
      floatingActionButton: FloatingActionButton(
        backgroundColor: AppColors.textPrimary,
        elevation: 6,
        onPressed: () => context.push('/members/add'),
        shape: const CircleBorder(),
        child: const Icon(Icons.add_rounded, color: Colors.white),
      ),
      body: membersAsync.when(
        loading: () => const AppLoadingList(),
        error: (e, _) => Center(child: Text('$e')),
        data: (all) {
          var list = repo.filterMembers(all, _query);
          if (_status != 'all') {
            list = list.where((m) {
              final resolved = resolveMemberStatus(m);
              return resolved == _status || m.status == _status;
            }).toList();
          }

          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
                child: Row(
                  children: [
                    const Text(
                      'Member',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _StatusDropdown(
                        currentLabel: selectedLabel,
                        onTap: () => _showStatusSheet(context),
                      ),
                    ),
                    const SizedBox(width: 10),
                    _IconBubble(
                      icon: Icons.tune_rounded,
                      onTap: () => _showFiltersSheet(context),
                    ),
                    const SizedBox(width: 10),
                    _IconBubble(
                      icon: Icons.search_rounded,
                      onTap: () => _showSearchSheet(context),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
                child: Row(
                  children: [
                    Text(
                      '$selectedLabel (${list.length})',
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: list.isEmpty
                    ? EmptyState(
                        title: 'No members found',
                        subtitle: _query.isEmpty
                            ? 'Add your first member to get started'
                            : 'Try a different search',
                        action: FilledButton(
                          onPressed: () => context.push('/members/add'),
                          child: const Text('Add member'),
                        ),
                      )
                    : ListView.separated(
                        padding: const EdgeInsets.fromLTRB(20, 0, 20, 96),
                        itemCount: list.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 10),
                        itemBuilder: (_, i) {
                          final m = list[i];
                          return StaggeredFadeIn(
                            index: i,
                            child: _MemberCard(
                              member: m,
                              gymUid: gymUid,
                              canUploadPhotos: canUploadPhotos,
                              profile: profile,
                              onTap: () => context.push('/members/${m.id}'),
                            ),
                          );
                        },
                      ),
              ),
            ],
          );
        },
      ),
    );
  }

  void _showStatusSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      builder: (_) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Padding(
              padding: EdgeInsets.fromLTRB(20, 8, 20, 12),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  'Filter by status',
                  style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
                ),
              ),
            ),
            ..._filters.map(
              (f) => ListTile(
                title: Text(f.$2),
                trailing: _status == f.$1
                    ? const Icon(Icons.check_rounded, color: AppColors.primary)
                    : null,
                onTap: () {
                  setState(() => _status = f.$1);
                  Navigator.pop(context);
                },
              ),
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }

  void _showFiltersSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      builder: (_) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Quick filters',
                style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: _filters
                    .map(
                      (f) => ChoiceChip(
                        label: Text(f.$2),
                        selected: _status == f.$1,
                        onSelected: (_) {
                          setState(() => _status = f.$1);
                          Navigator.pop(context);
                        },
                      ),
                    )
                    .toList(),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showSearchSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (sheetCtx) => Padding(
        padding:
            EdgeInsets.only(bottom: MediaQuery.of(sheetCtx).viewInsets.bottom),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  autofocus: true,
                  decoration: const InputDecoration(
                    hintText: 'Search name, phone, code…',
                    prefixIcon: Icon(Icons.search_rounded),
                  ),
                  onChanged: (v) => setState(() => _query = v),
                  onSubmitted: (_) => Navigator.pop(sheetCtx),
                ),
                const SizedBox(height: 12),
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton(
                    onPressed: () => Navigator.pop(sheetCtx),
                    child: const Text('Done'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _StatusDropdown extends StatelessWidget {
  const _StatusDropdown({required this.currentLabel, required this.onTap});
  final String currentLabel;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(28),
      child: Ink(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(28),
          border: Border.all(color: AppColors.border),
        ),
        child: Row(
          children: [
            Expanded(
              child: Text(
                currentLabel,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
            ),
            const Icon(Icons.expand_more_rounded,
                color: AppColors.textSecondary, size: 20),
          ],
        ),
      ),
    );
  }
}

class _IconBubble extends StatelessWidget {
  const _IconBubble({required this.icon, required this.onTap});
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Ink(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: AppColors.border),
        ),
        child: Icon(icon, color: AppColors.textPrimary, size: 18),
      ),
    );
  }
}

class _MemberCard extends StatelessWidget {
  const _MemberCard({
    required this.member,
    required this.gymUid,
    required this.canUploadPhotos,
    required this.profile,
    required this.onTap,
  });

  final GymMember member;
  final String gymUid;
  final bool canUploadPhotos;
  final dynamic profile;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final resolved = resolveMemberStatus(member);
    final endDate = _tryParseDate(member.membershipEndDate);

    String relative;
    Color relativeColor = AppColors.textSecondary;
    if (endDate != null) {
      relative = formatDaysFromNow(endDate);
      if (resolved == 'expired') {
        relativeColor = AppColors.error;
      } else if (resolved == 'expiring') {
        relativeColor = AppColors.warning;
      }
    } else {
      relative = member.status[0].toUpperCase() + member.status.substring(1);
    }

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Ink(
        padding: const EdgeInsets.fromLTRB(14, 14, 12, 14),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: AppColors.border),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            PersonAvatar(
              gymUid: gymUid,
              entity: PhotoEntity.members,
              id: member.id,
              name: member.fullName,
              hasLocalPhoto: member.hasLocalPhoto,
              radius: 24,
              showUploadBadge: canUploadPhotos,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    member.fullName,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                      color: AppColors.textPrimary,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                  if (member.memberCode.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        const Icon(Icons.confirmation_number_outlined,
                            size: 14, color: AppColors.textMuted),
                        const SizedBox(width: 4),
                        Text(
                          member.memberCode,
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppColors.textSecondary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ],
                  const SizedBox(height: 4),
                  Text(
                    relative,
                    style: TextStyle(
                      fontSize: 12,
                      color: relativeColor,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  if (member.pendingDues > 0) ...[
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        const Icon(Icons.payments_outlined,
                            size: 14, color: AppColors.primary),
                        const SizedBox(width: 4),
                        Text(
                          '${formatCurrency(member.pendingDues, profile: profile)} Due Pending',
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppColors.primary,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
            _Trailing(member: member, resolved: resolved),
          ],
        ),
      ),
    );
  }
}

class _Trailing extends StatelessWidget {
  const _Trailing({required this.member, required this.resolved});
  final GymMember member;
  final String resolved;

  @override
  Widget build(BuildContext context) {
    final chatTone = resolved == 'expired'
        ? TileTones.pink
        : (resolved == 'expiring' ? TileTones.amber : TileTones.lilac);
    return Column(
      mainAxisAlignment: MainAxisAlignment.start,
      children: [
        Icon(
          Icons.chat_bubble_outline_rounded,
          color: chatTone.fg,
          size: 20,
        ),
        const SizedBox(height: 12),
        const Icon(Icons.more_horiz_rounded,
            color: AppColors.textSecondary, size: 20),
      ],
    );
  }
}

DateTime? _tryParseDate(String? iso) {
  if (iso == null || iso.isEmpty) return null;
  try {
    final d = DateTime.parse(iso);
    return DateTime(d.year, d.month, d.day);
  } catch (_) {
    return null;
  }
}
