import '../core/utils/member_status.dart';
import '../models/gym_checkin.dart';
import '../models/gym_invoice.dart';
import '../models/gym_lead.dart';
import '../models/gym_member.dart';
import '../models/gym_plan.dart';

class SaleRow {
  SaleRow({required this.total, required this.createdAt, this.invoiceId});
  final double total;
  final DateTime? createdAt;
  final String? invoiceId;
}

class DashboardSummary {
  DashboardSummary({
    required this.activeMembers,
    required this.todaysCheckins,
    required this.pendingPaymentsCount,
    required this.pendingPaymentsAmount,
    required this.revenueThisMonth,
  });

  final int activeMembers;
  final int todaysCheckins;
  final int pendingPaymentsCount;
  final double pendingPaymentsAmount;
  final double revenueThisMonth;
}

class AnalyticsService {
  List<GymInvoice> excludeExpired(List<GymInvoice> invoices, List<GymMember> members) {
    final expired = expiredMemberIds(members);
    if (expired.isEmpty) return invoices;
    return invoices.where((i) => !expired.contains(i.memberId)).toList();
  }

  DashboardSummary computeSummary({
    required List<GymMember> members,
    required List<GymInvoice> invoices,
    required List<SaleRow> posSales,
    required List<SaleRow> cafeSales,
    required int todaysCheckins,
  }) {
    final revenueInvoices = excludeExpired(invoices, members);
    final now = DateTime.now();
    final monthKey = '${now.year}-${now.month.toString().padLeft(2, '0')}';

    double membershipRevenue = 0;
    for (final inv in revenueInvoices) {
      if (inv.createdAt == null) continue;
      final key = '${inv.createdAt!.year}-${inv.createdAt!.month.toString().padLeft(2, '0')}';
      if (key == monthKey) membershipRevenue += inv.paidAmount;
    }

    double posRev = 0;
    for (final s in posSales) {
      if (s.invoiceId != null && s.invoiceId!.isNotEmpty) continue;
      if (s.createdAt == null) continue;
      final key = '${s.createdAt!.year}-${s.createdAt!.month.toString().padLeft(2, '0')}';
      if (key == monthKey) posRev += s.total;
    }

    double cafeRev = 0;
    for (final s in cafeSales) {
      if (s.invoiceId != null && s.invoiceId!.isNotEmpty) continue;
      if (s.createdAt == null) continue;
      final key = '${s.createdAt!.year}-${s.createdAt!.month.toString().padLeft(2, '0')}';
      if (key == monthKey) cafeRev += s.total;
    }

    var pendingCount = 0;
    var pendingAmount = 0.0;
    for (final inv in invoices) {
      if (inv.amountDue > 0 && inv.status != 'paid') {
        pendingCount++;
        pendingAmount += inv.amountDue;
      }
    }

    return DashboardSummary(
      activeMembers: members.where((m) => resolveMemberStatus(m) == 'active').length,
      todaysCheckins: todaysCheckins,
      pendingPaymentsCount: pendingCount,
      pendingPaymentsAmount: pendingAmount,
      revenueThisMonth: membershipRevenue + posRev + cafeRev,
    );
  }

  List<({String date, double amount})> revenueTrend30Days({
    required List<GymInvoice> invoices,
    required List<GymMember> members,
    required List<SaleRow> posSales,
    required List<SaleRow> cafeSales,
  }) {
    final revenueInvoices = excludeExpired(invoices, members);
    final today = DateTime.now();
    final start = DateTime(today.year, today.month, today.day).subtract(const Duration(days: 29));

    final out = <({String date, double amount})>[];
    for (var i = 0; i < 30; i++) {
      final d = start.add(Duration(days: i));
      final dayStart = DateTime(d.year, d.month, d.day);

      double amount = 0;
      for (final inv in revenueInvoices) {
        final c = inv.createdAt;
        if (c == null) continue;
        if (_sameDay(c, dayStart)) amount += inv.paidAmount;
      }
      for (final s in posSales) {
        if (s.invoiceId != null && s.invoiceId!.isNotEmpty) continue;
        final c = s.createdAt;
        if (c != null && _sameDay(c, dayStart)) amount += s.total;
      }
      for (final s in cafeSales) {
        if (s.invoiceId != null && s.invoiceId!.isNotEmpty) continue;
        final c = s.createdAt;
        if (c != null && _sameDay(c, dayStart)) amount += s.total;
      }

      out.add((
        date: '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}',
        amount: amount,
      ));
    }
    return out;
  }

  List<({String date, double amount})> revenueByDay({
    required List<GymInvoice> invoices,
    required List<GymMember> members,
    required DateTime cutoff,
  }) {
    final filtered = excludeExpired(invoices, members)
        .where((i) => i.createdAt != null && !i.createdAt!.isBefore(cutoff))
        .toList();
    final map = <String, double>{};
    for (final inv in filtered) {
      final key = inv.createdAt!.toIso8601String().substring(0, 10);
      map[key] = (map[key] ?? 0) + inv.paidAmount;
    }
    return map.entries.map((e) => (date: e.key, amount: e.value)).toList()..sort((a, b) => a.date.compareTo(b.date));
  }

  Map<String, double> revenueByMethod({
    required List<GymInvoice> invoices,
    required List<GymMember> members,
    required DateTime cutoff,
  }) {
    final map = <String, double>{};
    for (final inv in excludeExpired(invoices, members)) {
      if (inv.createdAt == null || inv.createdAt!.isBefore(cutoff)) continue;
      final method = (inv.paymentMethod ?? 'cash').trim().toLowerCase();
      map[method] = (map[method] ?? 0) + inv.paidAmount;
    }
    return map;
  }

  List<({String planName, int memberCount, double revenue})> membershipByPlan({
    required List<GymMember> members,
    required List<GymPlan> plans,
  }) {
    final byPlan = <String, ({String planName, int memberCount, double revenue})>{};
    for (final m in members) {
      if (resolveMemberStatus(m) != 'active') continue;
      GymPlan? plan;
      if (m.currentPlanId != null) {
        for (final p in plans) {
          if (p.id == m.currentPlanId) {
            plan = p;
            break;
          }
        }
      }
      if (plan == null && m.currentPlanName != null) {
        for (final p in plans) {
          if (p.name.toLowerCase() == m.currentPlanName!.toLowerCase()) {
            plan = p;
            break;
          }
        }
      }
      final pid = plan?.id ?? 'none';
      final pname = plan?.name ?? 'No plan';
      final price = plan?.price ?? 0;
      final cur = byPlan[pid];
      byPlan[pid] = (
        planName: pname,
        memberCount: (cur?.memberCount ?? 0) + 1,
        revenue: (cur?.revenue ?? 0) + price,
      );
    }
    return byPlan.values.toList();
  }

  Map<String, int> leadsByStage(List<GymLead> leads) {
    final map = <String, int>{'new': 0, 'contacted': 0, 'trial': 0, 'won': 0, 'lost': 0};
    for (final l in leads) {
      map[l.stage] = (map[l.stage] ?? 0) + 1;
    }
    return map;
  }

  /// Same funnel shape as the web Advanced Analytics module.
  List<({String stage, int count})> leadFunnel(List<GymLead> leads) {
    final total = leads.length;
    final contacted = leads.where((l) => l.stage == 'contacted').length;
    final trial = leads.where((l) => l.stage == 'trial').length;
    final won = leads.where((l) => l.stage == 'won').length;
    final lost = leads.where((l) => l.stage == 'lost').length;
    var n = total - contacted - trial - won - lost;
    if (n < 0) n = 0;
    return [
      (stage: 'new', count: n),
      (stage: 'contacted', count: contacted),
      (stage: 'trial', count: trial),
      (stage: 'won', count: won),
      (stage: 'lost', count: lost),
    ];
  }

  ({int total, int converted, double conversionPct}) leadConversion(List<GymLead> leads) {
    final converted = leads.where((l) => l.stage == 'won').length;
    final total = leads.length;
    final rate = total > 0 ? (converted * 100.0) / total : 0.0;
    return (total: total, converted: converted, conversionPct: rate);
  }

  /// Paid revenue (expired members excluded) and raw dues for invoices created in range.
  ({double revenue, double dues}) rangeRevenueAndDues({
    required List<GymInvoice> invoices,
    required List<GymMember> members,
    required DateTime cutoff,
  }) {
    final inRange = invoices.where((i) => i.createdAt != null && !i.createdAt!.isBefore(cutoff)).toList();
    final revInv = excludeExpired(inRange, members);
    var revenue = 0.0;
    for (final inv in revInv) {
      revenue += inv.paidAmount;
    }
    var dues = 0.0;
    for (final inv in inRange) {
      dues += inv.amountDue;
    }
    return (revenue: revenue, dues: dues);
  }

  /// Last six calendar months (including current), yyyy-MM → collected total.
  List<({String month, double amount})> revenueByMonthLast6({
    required List<GymInvoice> invoices,
    required List<GymMember> members,
  }) {
    final revenueInvoices = excludeExpired(invoices, members);
    final now = DateTime.now();
    final buckets = <String, double>{};
    for (var i = 0; i < 6; i++) {
      final month = DateTime(now.year, now.month - (5 - i), 1);
      final key = '${month.year}-${month.month.toString().padLeft(2, '0')}';
      buckets[key] = 0;
    }
    for (final inv in revenueInvoices) {
      final c = inv.createdAt;
      if (c == null) continue;
      final key = '${c.year}-${c.month.toString().padLeft(2, '0')}';
      if (buckets.containsKey(key)) {
        buckets[key] = buckets[key]! + inv.paidAmount;
      }
    }
    final out = buckets.entries.map((e) => (month: e.key, amount: e.value)).toList()
      ..sort((a, b) => a.month.compareTo(b.month));
    return out;
  }

  List<({String date, int count})> checkinsByDay({
    required List<GymCheckIn> checkins,
    required DateTime cutoff,
  }) {
    final map = <String, int>{};
    for (final c in checkins) {
      final dt = c.checkedInAt;
      if (dt == null || dt.isBefore(cutoff)) continue;
      final key = dt.toIso8601String().substring(0, 10);
      map[key] = (map[key] ?? 0) + 1;
    }
    final out = map.entries.map((e) => (date: e.key, count: e.value)).toList()
      ..sort((a, b) => a.date.compareTo(b.date));
    return out;
  }

  bool _sameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;
}
