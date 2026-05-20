import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_colors.dart';
import '../../core/utils/format.dart';
import '../../core/utils/member_status.dart';
import '../../models/app_session.dart';
import '../../models/gym_profile.dart';
import '../../providers/providers.dart';
import '../../widgets/design_system.dart';
import '../../widgets/kpi_tile.dart';
import '../../widgets/ui_motion.dart';

/// Redesigned dashboard inspired by the soft pastel "Manage Memberships"
/// reference design. Same data, brand-new shell.
class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(sessionProvider)!;
    final gymUid = session.gymUid;
    final profile = ref.watch(gymProfileProvider(gymUid)).valueOrNull;
    final summary = ref.watch(dashboardSummaryProvider(gymUid));
    final revenueTrend = ref.watch(revenueTrendProvider(gymUid));
    final members = ref.watch(membersProvider(gymUid)).valueOrNull ?? const [];
    final invoices = ref.watch(gymInvoicesProvider(gymUid)).valueOrNull ?? const [];
    final leads = ref.watch(leadsProvider(gymUid)).valueOrNull ?? const [];

    final today = DateTime.now();
    final t0 = DateTime(today.year, today.month, today.day);

    bool sameDay(DateTime? d) {
      if (d == null) return false;
      return d.year == t0.year && d.month == t0.month && d.day == t0.day;
    }

    final todaysInvoices = invoices.where((i) => sameDay(i.createdAt)).toList();
    double todayOnline = 0, todayCash = 0;
    for (final inv in todaysInvoices) {
      final method = (inv.paymentMethod ?? '').toLowerCase();
      final paid = inv.paidAmount;
      if (method == 'cash') {
        todayCash += paid;
      } else if (paid > 0) {
        todayOnline += paid;
      }
    }
    final todayTotal = todayOnline + todayCash;

    final admissionsToday = members.where((m) {
      if (m.joiningDate == null || m.joiningDate!.isEmpty) return false;
      try {
        final d = DateTime.parse(m.joiningDate!);
        return d.year == t0.year && d.month == t0.month && d.day == t0.day;
      } catch (_) {
        return false;
      }
    }).length;

    final renewalsToday = todaysInvoices
        .where((i) => i.amountDue == 0 && i.paidAmount > 0)
        .length;

    final enquiriesToday = leads.where((l) => l.stage == 'new').length;

    final duesPaidToday = todaysInvoices
        .where((i) => (i.paymentMethod ?? '').isNotEmpty && i.amountDue == 0)
        .length;

    final dueMembers = members.where((m) => m.pendingDues > 0).length;
    final expiringToday = members.where((m) {
      final end = _tryParseDate(m.membershipEndDate);
      return end != null && _isSameDay(end, t0);
    }).length;
    final expiringWeek = members.where((m) {
      final s = resolveMemberStatus(m);
      return s == 'expiring';
    }).length;

    // recent payments (renewals + admissions)
    final recent = [...todaysInvoices]
      ..sort((a, b) => (b.createdAt ?? t0).compareTo(a.createdAt ?? t0));

    return Material(
      color: AppColors.background,
      child: SafeArea(
        bottom: false,
        child: RefreshIndicator(
          color: AppColors.primary,
          onRefresh: () async {
            ref.invalidate(membersProvider(gymUid));
            ref.invalidate(gymInvoicesProvider(gymUid));
            ref.invalidate(leadsProvider(gymUid));
            ref.invalidate(checkinsProvider(gymUid));
          },
          child: CustomScrollView(
            slivers: [
              SliverToBoxAdapter(
                child: _DashboardHeader(
                  gymName: profile?.gymName.isNotEmpty == true
                      ? profile!.gymName
                      : 'FitOps',
                  roleLabel: _roleLabel(session.role),
                  onProfile: () => context.push('/settings'),
                  onMenu: () => Scaffold.maybeOf(context)?.openDrawer(),
                ),
              ),
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 32),
                sliver: SliverList(
                  delegate: SliverChildListDelegate([
                    OutletSwitcher(
                      name: profile?.locationCity.isNotEmpty == true
                          ? profile!.locationCity
                          : (profile?.locationCountry.isNotEmpty == true
                              ? profile!.locationCountry
                              : 'Default outlet'),
                      onTap: () => context.push('/settings'),
                    ),
                    const SizedBox(height: 12),
                    if (summary == null)
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 48),
                        child: Center(child: CircularProgressIndicator()),
                      )
                    else ...[
                      FadeSlideIn(
                        delay: const Duration(milliseconds: 50),
                        child: HeroIncomeCard(
                          label: 'Today',
                          total: formatCurrency(todayTotal, profile: profile),
                          rows: [
                            (
                              label: 'Online',
                              value: formatCurrency(todayOnline,
                                  profile: profile),
                            ),
                            (
                              label: 'Cash',
                              value: formatCurrency(todayCash,
                                  profile: profile),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 18),
                      const SectionLabel(title: 'Gym overview', padding: EdgeInsets.fromLTRB(2, 0, 2, 4)),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(
                            child: KpiTile(
                              label: 'Active members',
                              value: '${summary.activeMembers}',
                              icon: Icons.people_alt_rounded,
                              color: AppColors.primary,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: KpiTile(
                              label: "Today's check-ins",
                              value: '${summary.todaysCheckins}',
                              icon: Icons.calendar_today_rounded,
                              color: TileTones.mint.fg,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(
                            child: KpiTile(
                              label: 'Payments pending',
                              value: formatCurrency(summary.pendingPaymentsAmount, profile: profile),
                              icon: Icons.pending_actions_rounded,
                              color: summary.pendingPaymentsAmount > 0 ? AppColors.error : AppColors.success,
                              subtitle:
                                  '${summary.pendingPaymentsCount} invoice${summary.pendingPaymentsCount == 1 ? '' : 's'}',
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: KpiTile(
                              label: 'Revenue (this month)',
                              value: formatCurrency(summary.revenueThisMonth, profile: profile),
                              icon: Icons.trending_up_rounded,
                              color: AppColors.primary,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 18),
                      SectionLabel(
                        title: 'Revenue trend',
                        padding: const EdgeInsets.fromLTRB(2, 8, 2, 4),
                        trailing: TextButton(
                          onPressed: () => context.push('/reports'),
                          child: const Text('View reports'),
                        ),
                      ),
                      const Padding(
                        padding: EdgeInsets.fromLTRB(2, 0, 2, 4),
                        child: Text(
                          'Last 30 days · membership + POS + cafe',
                          style: TextStyle(fontSize: 12, color: AppColors.textMuted, fontWeight: FontWeight.w600),
                        ),
                      ),
                      const SizedBox(height: 8),
                      if (revenueTrend != null && revenueTrend.isNotEmpty)
                        _DashboardRevenueTrendChart(points: revenueTrend, profile: profile)
                      else
                        Container(
                          height: 180,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: AppColors.surface,
                            borderRadius: BorderRadius.circular(18),
                            border: Border.all(color: AppColors.border),
                          ),
                          child: const Text(
                            'Loading chart…',
                            style: TextStyle(color: AppColors.textMuted, fontWeight: FontWeight.w600),
                          ),
                        ),
                      const SizedBox(height: 18),
                      const Padding(
                        padding: EdgeInsets.symmetric(horizontal: 2),
                        child: Text(
                          'Tap below cards for details',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textMuted,
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Expanded(
                            child: CounterTile(
                              title: 'Admission',
                              subtitle: 'Today',
                              value: '$admissionsToday',
                              onTap: () => context.push('/members'),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: CounterTile(
                              title: 'Renewal',
                              subtitle: 'Today',
                              value: '$renewalsToday',
                              onTap: () => context.push('/billing'),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(
                            child: CounterTile(
                              title: 'Enquiry',
                              subtitle: 'Today',
                              value: '$enquiriesToday',
                              onTap: () => context.push('/leads'),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: CounterTile(
                              title: 'Due Paid',
                              subtitle: 'Today',
                              value: '$duesPaidToday',
                              onTap: () => context.push('/billing'),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      Row(
                        children: [
                          Expanded(
                            child: PastelStatTile(
                              tone: TileTones.lilac,
                              icon: Icons.person_rounded,
                              value: '$dueMembers',
                              label: 'Due\nMembers',
                              onTap: () => context.push('/members'),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: PastelStatTile(
                              tone: TileTones.mint,
                              icon: Icons.person_rounded,
                              value: '$expiringToday',
                              label: 'Expiring\nToday',
                              onTap: () => context.push('/members'),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: PastelStatTile(
                              tone: TileTones.blue,
                              icon: Icons.person_rounded,
                              value: '$expiringWeek',
                              label: 'Expiry in next\ndays',
                              onTap: () => context.push('/members'),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 18),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          PillButton(
                            label: 'Open Manager',
                            icon: Icons.arrow_forward_rounded,
                            tone: TileTones.purple,
                            onTap: () => Scaffold.maybeOf(context)?.openDrawer(),
                          ),
                          const SizedBox(width: 12),
                          PillButton(
                            label: 'Open Finance',
                            icon: Icons.arrow_forward_rounded,
                            tone: TileTones.purple,
                            onTap: () => context.push('/billing'),
                          ),
                        ],
                      ),
                      SectionLabel(
                        title: 'Recent Transactions (${todaysInvoices.length})',
                        trailing: todaysInvoices.isNotEmpty
                            ? TextButton(
                                onPressed: () => context.push('/billing'),
                                child: const Text('View all'),
                              )
                            : null,
                      ),
                      if (recent.isEmpty)
                        Container(
                          margin: const EdgeInsets.symmetric(horizontal: 2),
                          padding: const EdgeInsets.symmetric(
                              horizontal: 16, vertical: 20),
                          decoration: BoxDecoration(
                            color: AppColors.surface,
                            borderRadius: BorderRadius.circular(18),
                            border: Border.all(color: AppColors.border),
                          ),
                          child: const Center(
                            child: Text(
                              'No transactions yet today',
                              style: TextStyle(
                                color: AppColors.textMuted,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        )
                      else
                        ...recent.take(6).map(
                          (inv) {
                            final isRenewal = inv.paidAmount > 0 &&
                                inv.amountDue == 0 &&
                                (inv.invoiceNumber.toLowerCase().contains('ren') ||
                                    inv.paidAmount > 0);
                            final tone =
                                isRenewal ? TileTones.lilac : TileTones.purple;
                            return Padding(
                              padding: const EdgeInsets.symmetric(vertical: 4),
                              child: TransactionRow(
                                title: isRenewal ? 'Renewal' : 'Admission',
                                subtitle: inv.memberName,
                                date: _shortDate(inv.createdAt, profile),
                                amount: '+${formatCurrency(inv.paidAmount, profile: profile)}',
                                tone: tone,
                                onTap: () => context
                                    .push('/billing/${inv.memberId}/${inv.id}'),
                              ),
                            );
                          },
                        ),
                      const SizedBox(height: 24),
                    ],
                  ]),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _roleLabel(StaffRole role) {
    switch (role) {
      case StaffRole.owner:
        return 'Admin';
      case StaffRole.frontDesk:
        return 'Front Desk';
      case StaffRole.trainer:
        return 'Trainer';
    }
  }

  String _shortDate(DateTime? dt, dynamic profile) {
    if (dt == null) return '';
    return formatDate(dt.toIso8601String(), profile: profile);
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

bool _isSameDay(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month && a.day == b.day;

class _DashboardRevenueTrendChart extends StatelessWidget {
  const _DashboardRevenueTrendChart({required this.points, required this.profile});

  final List<({String date, double amount})> points;
  final GymProfile? profile;

  @override
  Widget build(BuildContext context) {
    final spots = points.asMap().entries.map((e) => FlSpot(e.key.toDouble(), e.value.amount)).toList();
    var maxY = 1.0;
    for (final p in points) {
      if (p.amount > maxY) maxY = p.amount;
    }
    maxY *= 1.12;
    if (maxY <= 0) maxY = 1;
    final interval = (points.length / 5).ceil().clamp(1, 10).toDouble();

    return Container(
      height: 200,
      padding: const EdgeInsets.fromLTRB(4, 8, 4, 4),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.border),
      ),
      child: LineChart(
        LineChartData(
          minY: 0,
          maxY: maxY,
          gridData: FlGridData(
            show: true,
            drawVerticalLine: false,
            horizontalInterval: maxY > 4 ? maxY / 4 : 1,
            getDrawingHorizontalLine: (v) =>
                FlLine(color: AppColors.border.withValues(alpha: 0.45), strokeWidth: 1),
          ),
          borderData: FlBorderData(show: false),
          titlesData: FlTitlesData(
            topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
            rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
            leftTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 38,
                interval: maxY > 4 ? maxY / 3 : null,
                getTitlesWidget: (v, _) => Text(
                  formatNumber(v, profile: profile),
                  style: const TextStyle(fontSize: 9, color: AppColors.textMuted),
                ),
              ),
            ),
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                interval: interval,
                getTitlesWidget: (v, _) {
                  final i = v.round();
                  if (i < 0 || i >= points.length) return const SizedBox.shrink();
                  final dt = DateTime.tryParse('${points[i].date}T12:00:00');
                  if (dt == null) return const SizedBox.shrink();
                  return Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Text(
                      formatShortDate(dt, profile: profile),
                      style: const TextStyle(fontSize: 9, color: AppColors.textMuted),
                    ),
                  );
                },
              ),
            ),
          ),
          lineBarsData: [
            LineChartBarData(
              spots: spots,
              isCurved: true,
              color: AppColors.primary,
              barWidth: 2.5,
              dotData: const FlDotData(show: false),
              belowBarData: BarAreaData(
                show: true,
                color: AppColors.primary.withValues(alpha: 0.12),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DashboardHeader extends StatelessWidget {
  const _DashboardHeader({
    required this.gymName,
    required this.roleLabel,
    required this.onProfile,
    required this.onMenu,
  });

  final String gymName;
  final String roleLabel;
  final VoidCallback onProfile;
  final VoidCallback onMenu;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 10, 14, 6),
      child: Row(
        children: [
          IconButton(
            onPressed: onMenu,
            icon: const Icon(Icons.notes_rounded, size: 24),
            color: AppColors.textPrimary,
          ),
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  gymName,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textPrimary,
                  ),
                  textAlign: TextAlign.center,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 4),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                  decoration: BoxDecoration(
                    color: AppColors.textPrimary,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    roleLabel,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            onPressed: onProfile,
            icon: const Icon(Icons.person_outline_rounded, size: 26),
            color: AppColors.textPrimary,
          ),
        ],
      ),
    );
  }
}
