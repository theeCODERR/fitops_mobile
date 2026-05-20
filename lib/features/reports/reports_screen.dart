import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_colors.dart';
import '../../core/utils/format.dart';
import '../../core/utils/member_status.dart';
import '../../models/gym_profile.dart';
import '../../providers/providers.dart';
import '../../widgets/design_system.dart';
import '../../widgets/gradient_header.dart';

const _chartColors = [
  Color(0xFF7C3AED),
  Color(0xFF059669),
  Color(0xFFD97706),
  Color(0xFF2563EB),
  Color(0xFFDB2777),
];

class ReportsScreen extends ConsumerStatefulWidget {
  const ReportsScreen({super.key});

  @override
  ConsumerState<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends ConsumerState<ReportsScreen> with SingleTickerProviderStateMixin {
  String _timeframe = '30';
  late TabController _tabs;

  @override
  void initState() {
    super.initState();
    _tabs = TabController(length: 4, vsync: this);
  }

  @override
  void dispose() {
    _tabs.dispose();
    super.dispose();
  }

  DateTime get _cutoff {
    final days = int.tryParse(_timeframe) ?? 30;
    final d = DateTime.now();
    return DateTime(d.year, d.month, d.day).subtract(Duration(days: days - 1));
  }

  @override
  Widget build(BuildContext context) {
    final gymUid = ref.watch(sessionProvider)!.gymUid;
    final profile = ref.watch(gymProfileProvider(gymUid)).valueOrNull;
    final members = ref.watch(membersProvider(gymUid)).valueOrNull ?? [];
    final invoices = ref.watch(gymInvoicesProvider(gymUid)).valueOrNull ?? [];
    final plans = ref.watch(plansProvider(gymUid)).valueOrNull ?? [];
    final leads = ref.watch(leadsProvider(gymUid)).valueOrNull ?? [];
    final checkins = ref.watch(checkinsProvider(gymUid)).valueOrNull ?? [];
    final analytics = ref.watch(analyticsServiceProvider);

    final revenueByDay = analytics.revenueByDay(
      invoices: invoices,
      members: members,
      cutoff: _cutoff,
    );
    final byMethod = analytics.revenueByMethod(
      invoices: invoices,
      members: members,
      cutoff: _cutoff,
    );
    final membership = analytics.membershipByPlan(members: members, plans: plans);
    final leadStages = analytics.leadsByStage(leads);
    final leadConv = analytics.leadConversion(leads);

    double collected = 0;
    double due = 0;
    var invCount = 0;
    for (final inv in analytics.excludeExpired(invoices, members)) {
      if (inv.createdAt == null || inv.createdAt!.isBefore(_cutoff)) continue;
      invCount++;
      collected += inv.paidAmount;
      due += inv.amountDue;
    }

    final monthly6 = analytics.revenueByMonthLast6(invoices: invoices, members: members);
    final funnel = analytics.leadFunnel(leads);
    final checkinByDay = analytics.checkinsByDay(checkins: checkins, cutoff: _cutoff);
    final rangeTotals = analytics.rangeRevenueAndDues(invoices: invoices, members: members, cutoff: _cutoff);
    final activeMembers = members.where((m) => resolveMemberStatus(m) == 'active').length;

    return Scaffold(
      body: Column(
        children: [
          const GradientHeader(title: 'Reports', subtitle: 'Analytics from your live data'),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Row(
              children: [
                const Text('Period:', style: TextStyle(fontWeight: FontWeight.w600)),
                const SizedBox(width: 8),
                Expanded(
                  child: DropdownButtonFormField<String>(
                    // ignore: deprecated_member_use — controlled selection; initialValue is wrong without Form.
                    value: _timeframe,
                    decoration: const InputDecoration(
                      isDense: true,
                      contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    ),
                    items: const [
                      DropdownMenuItem(value: '7', child: Text('7 days')),
                      DropdownMenuItem(value: '30', child: Text('30 days')),
                      DropdownMenuItem(value: '90', child: Text('90 days')),
                      DropdownMenuItem(value: '180', child: Text('180 days')),
                      DropdownMenuItem(value: '365', child: Text('1 year')),
                    ],
                    onChanged: (v) => setState(() => _timeframe = v ?? '30'),
                  ),
                ),
              ],
            ),
          ),
          TabBar(
            controller: _tabs,
            isScrollable: true,
            labelColor: AppColors.primary,
            tabs: const [
              Tab(text: 'Revenue'),
              Tab(text: 'Memberships'),
              Tab(text: 'Leads'),
              Tab(text: 'Insights'),
            ],
          ),
          Expanded(
            child: TabBarView(
              controller: _tabs,
              children: [
                _RevenueTab(
                  profile: profile,
                  collected: collected,
                  due: due,
                  invoiceCount: invCount,
                  byDay: revenueByDay,
                  byMethod: byMethod,
                ),
                _MembershipTab(membership: membership, profile: profile),
                _LeadsTab(stages: leadStages, conversion: leadConv),
                _InsightsTab(
                  profile: profile,
                  monthly: monthly6,
                  funnel: funnel,
                  checkinByDay: checkinByDay,
                  rangeRevenue: rangeTotals.revenue,
                  rangeDues: rangeTotals.dues,
                  activeMembers: activeMembers,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _RevenueTab extends StatelessWidget {
  const _RevenueTab({
    required this.profile,
    required this.collected,
    required this.due,
    required this.invoiceCount,
    required this.byDay,
    required this.byMethod,
  });

  final GymProfile? profile;
  final double collected;
  final double due;
  final int invoiceCount;
  final List<({String date, double amount})> byDay;
  final Map<String, double> byMethod;

  @override
  Widget build(BuildContext context) {
    final barSpots = byDay.asMap().entries.map((e) => FlSpot(e.key.toDouble(), e.value.amount)).toList();
    final methodEntries = byMethod.entries.toList();
    final methodTotal = methodEntries.fold<double>(0, (a, e) => a + e.value);

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Row(
          children: [
            Expanded(child: _Stat('Collected', formatCurrency(collected, profile: profile), AppColors.success)),
            const SizedBox(width: 10),
            Expanded(child: _Stat('Outstanding', formatCurrency(due, profile: profile), AppColors.warning)),
          ],
        ),
        const SizedBox(height: 8),
        _Stat('Invoices in period', '$invoiceCount', AppColors.primary),
        const SizedBox(height: 20),
        const Text('Daily collection', style: TextStyle(fontWeight: FontWeight.w700)),
        const SizedBox(height: 8),
        SizedBox(
          height: 220,
          child: barSpots.isEmpty
              ? const Center(child: Text('No payments in this period'))
              : BarChart(
                  BarChartData(
                    gridData: FlGridData(
                      show: true,
                      drawVerticalLine: false,
                      getDrawingHorizontalLine: (v) =>
                          FlLine(color: AppColors.border.withValues(alpha: 0.4), strokeWidth: 1),
                    ),
                    titlesData: FlTitlesData(
                      topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                      rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                      leftTitles: AxisTitles(
                        sideTitles: SideTitles(
                          showTitles: true,
                          reservedSize: 36,
                          getTitlesWidget: (v, _) => Text(
                            formatNumber(v, profile: profile),
                            style: const TextStyle(fontSize: 9, color: AppColors.textMuted),
                          ),
                        ),
                      ),
                      bottomTitles: AxisTitles(
                        sideTitles: SideTitles(
                          showTitles: true,
                          interval: math.max(1, (byDay.length / 5).floorToDouble()),
                          getTitlesWidget: (v, _) {
                            final i = v.toInt();
                            if (i < 0 || i >= byDay.length) return const SizedBox.shrink();
                            final dt = DateTime.tryParse('${byDay[i].date}T12:00:00');
                            if (dt == null) return const SizedBox.shrink();
                            return Text(
                              formatShortDate(dt, profile: profile),
                              style: const TextStyle(fontSize: 9, color: AppColors.textMuted),
                            );
                          },
                        ),
                      ),
                    ),
                    borderData: FlBorderData(show: false),
                    barGroups: barSpots
                        .map(
                          (s) => BarChartGroupData(
                            x: s.x.toInt(),
                            barRods: [
                              BarChartRodData(
                                toY: s.y,
                                color: AppColors.primary,
                                borderRadius: const BorderRadius.vertical(top: Radius.circular(4)),
                              ),
                            ],
                          ),
                        )
                        .toList(),
                  ),
                ),
        ),
        const SizedBox(height: 24),
        const Text('By payment method', style: TextStyle(fontWeight: FontWeight.w700)),
        const SizedBox(height: 8),
        if (methodEntries.isEmpty || methodTotal <= 0)
          const Text('No method data', style: TextStyle(color: AppColors.textMuted))
        else ...[
          SizedBox(
            height: 220,
            child: PieChart(
              PieChartData(
                centerSpaceRadius: 48,
                sectionsSpace: 2,
                sections: methodEntries.asMap().entries.map((e) {
                  final pct = e.value.value / methodTotal * 100;
                  return PieChartSectionData(
                    color: _chartColors[e.key % _chartColors.length],
                    value: e.value.value,
                    title: pct >= 4 ? '${pct.toStringAsFixed(0)}%' : '',
                    radius: 46,
                    titleStyle: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                    ),
                  );
                }).toList(),
              ),
            ),
          ),
          const SizedBox(height: 8),
          ...methodEntries.asMap().entries.map(
                (e) => Card(
                  child: ListTile(
                    leading: CircleAvatar(
                      radius: 8,
                      backgroundColor: _chartColors[e.key % _chartColors.length],
                    ),
                    title: Text(e.value.key.toUpperCase()),
                    trailing: Text(
                      formatCurrency(e.value.value, profile: profile),
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                ),
              ),
        ],
      ],
    );
  }
}

class _MembershipTab extends StatelessWidget {
  const _MembershipTab({required this.membership, required this.profile});
  final List<({String planName, int memberCount, double revenue})> membership;
  final GymProfile? profile;

  @override
  Widget build(BuildContext context) {
    if (membership.isEmpty) {
      return const Center(child: Text('No active memberships'));
    }
    final totalMembers = membership.fold<int>(0, (a, m) => a + m.memberCount);

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        const Text('Plan distribution', style: TextStyle(fontWeight: FontWeight.w700)),
        const SizedBox(height: 8),
        if (totalMembers > 0)
          SizedBox(
            height: 260,
            child: PieChart(
              PieChartData(
                centerSpaceRadius: 56,
                sectionsSpace: 2,
                sections: membership.asMap().entries.map((e) {
                  final m = e.value;
                  final pct = m.memberCount / totalMembers * 100;
                  return PieChartSectionData(
                    color: _chartColors[e.key % _chartColors.length],
                    value: m.memberCount.toDouble(),
                    title: pct >= 5 ? '${pct.toStringAsFixed(0)}%' : '',
                    radius: 52,
                    titleStyle: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                    ),
                  );
                }).toList(),
              ),
            ),
          ),
        const SizedBox(height: 16),
        const Text('By plan', style: TextStyle(fontWeight: FontWeight.w700)),
        const SizedBox(height: 8),
        ...membership.asMap().entries.map(
              (e) {
                final m = e.value;
                return Card(
                  child: ListTile(
                    leading: CircleAvatar(
                      radius: 8,
                      backgroundColor: _chartColors[e.key % _chartColors.length],
                    ),
                    title: Text(m.planName),
                    subtitle: Text('${m.memberCount} members'),
                    trailing: Text(
                      formatCurrency(m.revenue, profile: profile),
                      style: const TextStyle(fontWeight: FontWeight.w700, color: AppColors.primary),
                    ),
                  ),
                );
              },
            ),
      ],
    );
  }
}

class _LeadsTab extends StatelessWidget {
  const _LeadsTab({required this.stages, required this.conversion});
  final Map<String, int> stages;
  final ({int total, int converted, double conversionPct}) conversion;

  @override
  Widget build(BuildContext context) {
    const order = ['new', 'contacted', 'trial', 'won', 'lost'];
    final ordered = order.map((k) => (stage: k, count: stages[k] ?? 0)).toList();
    final maxY = math.max(
          1,
          ordered.fold<int>(0, (m, e) => math.max(m, e.count)),
        ).toDouble() *
        1.15;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Row(
          children: [
            Expanded(child: _Stat('Total leads', '${conversion.total}', AppColors.primary)),
            const SizedBox(width: 8),
            Expanded(child: _Stat('Won', '${conversion.converted}', AppColors.success)),
            const SizedBox(width: 8),
            Expanded(
              child: _Stat(
                'Conversion',
                '${conversion.conversionPct.toStringAsFixed(1)}%',
                AppColors.primary,
              ),
            ),
          ],
        ),
        const SizedBox(height: 20),
        const Text('Pipeline by stage', style: TextStyle(fontWeight: FontWeight.w700)),
        const SizedBox(height: 12),
        if (conversion.total == 0)
          const Card(child: ListTile(title: Text('No leads yet')))
        else
          SizedBox(
            height: 220,
            child: BarChart(
              BarChartData(
                maxY: maxY,
                alignment: BarChartAlignment.spaceAround,
                gridData: FlGridData(
                  show: true,
                  drawVerticalLine: false,
                  getDrawingHorizontalLine: (v) =>
                      FlLine(color: AppColors.border.withValues(alpha: 0.4), strokeWidth: 1),
                ),
                titlesData: FlTitlesData(
                  topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                  rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                  leftTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 28,
                      getTitlesWidget: (v, _) => Text(
                        v == v.roundToDouble() ? '${v.toInt()}' : '',
                        style: const TextStyle(fontSize: 9, color: AppColors.textMuted),
                      ),
                    ),
                  ),
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      getTitlesWidget: (v, _) {
                        final i = v.toInt();
                        if (i < 0 || i >= ordered.length) return const SizedBox.shrink();
                        final s = ordered[i].stage;
                        return Padding(
                          padding: const EdgeInsets.only(top: 4),
                          child: Text(
                            s[0].toUpperCase() + s.substring(1),
                            style: const TextStyle(fontSize: 10, color: AppColors.textMuted),
                          ),
                        );
                      },
                    ),
                  ),
                ),
                borderData: FlBorderData(show: false),
                barGroups: ordered
                    .asMap()
                    .entries
                    .map(
                      (e) => BarChartGroupData(
                        x: e.key,
                        barRods: [
                          BarChartRodData(
                            toY: e.value.count.toDouble(),
                            color: AppColors.primary,
                            width: 22,
                            borderRadius: const BorderRadius.vertical(top: Radius.circular(4)),
                          ),
                        ],
                      ),
                    )
                    .toList(),
              ),
            ),
          ),
        const SizedBox(height: 16),
        ...ordered.map(
          (e) => Card(
            child: ListTile(
              title: Text(e.stage[0].toUpperCase() + e.stage.substring(1)),
              trailing: Text('${e.count}', style: const TextStyle(fontWeight: FontWeight.w800)),
            ),
          ),
        ),
      ],
    );
  }
}

class _InsightsTab extends StatelessWidget {
  const _InsightsTab({
    required this.profile,
    required this.monthly,
    required this.funnel,
    required this.checkinByDay,
    required this.rangeRevenue,
    required this.rangeDues,
    required this.activeMembers,
  });

  final GymProfile? profile;
  final List<({String month, double amount})> monthly;
  final List<({String stage, int count})> funnel;
  final List<({String date, int count})> checkinByDay;
  final double rangeRevenue;
  final double rangeDues;
  final int activeMembers;

  @override
  Widget build(BuildContext context) {
    final monthlySpots = monthly.asMap().entries.map((e) => FlSpot(e.key.toDouble(), e.value.amount)).toList();
    var maxMonthly = 1.0;
    for (final m in monthly) {
      if (m.amount > maxMonthly) maxMonthly = m.amount;
    }
    maxMonthly *= 1.12;
    if (maxMonthly <= 0) maxMonthly = 1;

    final checkSpots = checkinByDay.asMap().entries.map((e) => FlSpot(e.key.toDouble(), e.value.count.toDouble())).toList();
    var maxCheck = 1.0;
    for (final c in checkinByDay) {
      if (c.count.toDouble() > maxCheck) maxCheck = c.count.toDouble();
    }
    maxCheck *= 1.15;
    if (maxCheck <= 0) maxCheck = 1;

    final funnelMax = math.max(
      1,
      funnel.fold<int>(0, (m, e) => math.max(m, e.count)),
    ).toDouble();

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text(
          'Deeper metrics (aligned with web Advanced Analytics). Check-ins use your latest 50 records.',
          style: TextStyle(fontSize: 12, color: AppColors.textMuted.withValues(alpha: 0.95)),
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: _Stat('Revenue (period)', formatCurrency(rangeRevenue, profile: profile), AppColors.primary),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _Stat('Dues (period)', formatCurrency(rangeDues, profile: profile), AppColors.error),
            ),
          ],
        ),
        const SizedBox(height: 8),
        _Stat('Active members', '$activeMembers', AppColors.success),
        const SizedBox(height: 20),
        const Text('Revenue by month (last 6)', style: TextStyle(fontWeight: FontWeight.w700)),
        const SizedBox(height: 8),
        SizedBox(
          height: 220,
          child: monthlySpots.isEmpty
              ? const Center(child: Text('No data'))
              : LineChart(
                  LineChartData(
                    minY: 0,
                    maxY: maxMonthly,
                    gridData: FlGridData(
                      show: true,
                      drawVerticalLine: false,
                      getDrawingHorizontalLine: (v) =>
                          FlLine(color: AppColors.border.withValues(alpha: 0.4), strokeWidth: 1),
                    ),
                    borderData: FlBorderData(show: false),
                    titlesData: FlTitlesData(
                      topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                      rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                      leftTitles: AxisTitles(
                        sideTitles: SideTitles(
                          showTitles: true,
                          reservedSize: 36,
                          getTitlesWidget: (v, _) => Text(
                            formatNumber(v, profile: profile),
                            style: const TextStyle(fontSize: 9, color: AppColors.textMuted),
                          ),
                        ),
                      ),
                      bottomTitles: AxisTitles(
                        sideTitles: SideTitles(
                          showTitles: true,
                          getTitlesWidget: (v, _) {
                            final i = v.toInt();
                            if (i < 0 || i >= monthly.length) return const SizedBox.shrink();
                            final parts = monthly[i].month.split('-');
                            if (parts.length != 2) return const SizedBox.shrink();
                            return Text(
                              '${parts[1]}/${parts[0].substring(2)}',
                              style: const TextStyle(fontSize: 9, color: AppColors.textMuted),
                            );
                          },
                        ),
                      ),
                    ),
                    lineBarsData: [
                      LineChartBarData(
                        spots: monthlySpots,
                        isCurved: true,
                        color: AppColors.primary,
                        barWidth: 2.5,
                        dotData: const FlDotData(show: true),
                        belowBarData: BarAreaData(
                          show: true,
                          color: AppColors.primary.withValues(alpha: 0.14),
                        ),
                      ),
                    ],
                  ),
                ),
        ),
        const SizedBox(height: 24),
        const Text('Lead funnel', style: TextStyle(fontWeight: FontWeight.w700)),
        const SizedBox(height: 8),
        SizedBox(
          height: 200,
          child: BarChart(
            BarChartData(
              maxY: math.max(1.0, funnelMax * 1.1),
              alignment: BarChartAlignment.spaceAround,
              gridData: FlGridData(
                show: true,
                drawVerticalLine: false,
                getDrawingHorizontalLine: (v) =>
                    FlLine(color: AppColors.border.withValues(alpha: 0.35), strokeWidth: 1),
              ),
              titlesData: FlTitlesData(
                topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                leftTitles: AxisTitles(
                  sideTitles: SideTitles(
                    showTitles: true,
                    reservedSize: 28,
                    getTitlesWidget: (v, _) => Text(
                      v == v.roundToDouble() ? '${v.toInt()}' : '',
                      style: const TextStyle(fontSize: 9, color: AppColors.textMuted),
                    ),
                  ),
                ),
                bottomTitles: AxisTitles(
                  sideTitles: SideTitles(
                    showTitles: true,
                    getTitlesWidget: (v, _) {
                      final i = v.toInt();
                      if (i < 0 || i >= funnel.length) return const SizedBox.shrink();
                      final s = funnel[i].stage;
                      return Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: Text(
                          s[0].toUpperCase() + s.substring(1),
                          style: const TextStyle(fontSize: 9, color: AppColors.textMuted),
                        ),
                      );
                    },
                  ),
                ),
              ),
              borderData: FlBorderData(show: false),
              barGroups: funnel
                  .asMap()
                  .entries
                  .map(
                    (e) => BarChartGroupData(
                      x: e.key,
                      barRods: [
                        BarChartRodData(
                          toY: e.value.count.toDouble(),
                          color: TileTones.lilac.fg,
                          width: 20,
                          borderRadius: const BorderRadius.vertical(top: Radius.circular(4)),
                        ),
                      ],
                    ),
                  )
                  .toList(),
            ),
          ),
        ),
        const SizedBox(height: 24),
        const Text('Check-ins by day (period)', style: TextStyle(fontWeight: FontWeight.w700)),
        const SizedBox(height: 8),
        SizedBox(
          height: 200,
          child: checkSpots.isEmpty
              ? const Center(child: Text('No check-ins in window'))
              : LineChart(
                  LineChartData(
                    minY: 0,
                    maxY: maxCheck,
                    gridData: FlGridData(
                      show: true,
                      drawVerticalLine: false,
                      getDrawingHorizontalLine: (v) =>
                          FlLine(color: AppColors.border.withValues(alpha: 0.35), strokeWidth: 1),
                    ),
                    borderData: FlBorderData(show: false),
                    titlesData: FlTitlesData(
                      topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                      rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                      leftTitles: AxisTitles(
                        sideTitles: SideTitles(
                          showTitles: true,
                          reservedSize: 24,
                          getTitlesWidget: (v, _) => Text(
                            v == v.roundToDouble() ? '${v.toInt()}' : '',
                            style: const TextStyle(fontSize: 9, color: AppColors.textMuted),
                          ),
                        ),
                      ),
                      bottomTitles: AxisTitles(
                        sideTitles: SideTitles(
                          showTitles: true,
                          interval: math.max(1, (checkinByDay.length / 4).floorToDouble()),
                          getTitlesWidget: (v, _) {
                            final i = v.toInt();
                            if (i < 0 || i >= checkinByDay.length) return const SizedBox.shrink();
                            final dt = DateTime.tryParse('${checkinByDay[i].date}T12:00:00');
                            if (dt == null) return const SizedBox.shrink();
                            return Text(
                              formatShortDate(dt, profile: profile),
                              style: const TextStyle(fontSize: 8, color: AppColors.textMuted),
                            );
                          },
                        ),
                      ),
                    ),
                    lineBarsData: [
                      LineChartBarData(
                        spots: checkSpots,
                        isCurved: true,
                        color: TileTones.mint.fg,
                        barWidth: 2,
                        dotData: const FlDotData(show: false),
                        belowBarData: BarAreaData(
                          show: true,
                          color: TileTones.mint.fg.withValues(alpha: 0.12),
                        ),
                      ),
                    ],
                  ),
                ),
        ),
      ],
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat(this.label, this.value, this.color);
  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: const TextStyle(fontSize: 11, color: AppColors.textSecondary)),
          const SizedBox(height: 4),
          Text(value, style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: color)),
        ],
      ),
    );
  }
}
