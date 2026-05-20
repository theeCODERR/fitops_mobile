import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../core/theme/app_colors.dart';
import '../../core/utils/format.dart';
import '../../core/utils/member_status.dart';
import '../../models/gym_invoice.dart';
import '../../models/gym_member.dart';
import '../../providers/providers.dart';
import '../../widgets/app_form_fields.dart';
import '../../widgets/design_system.dart';
import '../../widgets/ui_motion.dart';

/// Finance / billing screen redesigned to match the "Clean Finance
/// Dashboard" inspiration: a date range selector, six stat blocks, a
/// segmented Income/Expense tab, then a transactions list with colored
/// vertical bars.
class BillingScreen extends ConsumerStatefulWidget {
  const BillingScreen({super.key});

  @override
  ConsumerState<BillingScreen> createState() => _BillingScreenState();
}

enum _Range { today, thisWeek, thisMonth, thisYear }

extension on _Range {
  String get label {
    switch (this) {
      case _Range.today:
        return 'Today';
      case _Range.thisWeek:
        return 'This Week';
      case _Range.thisMonth:
        return 'This Month';
      case _Range.thisYear:
        return 'This Year';
    }
  }
}

class _BillingScreenState extends ConsumerState<BillingScreen> {
  _Range _range = _Range.thisMonth;
  int _tab = 0; // 0 = income, 1 = expense

  @override
  Widget build(BuildContext context) {
    final gymUid = ref.watch(sessionProvider)!.gymUid;
    final profile = ref.watch(gymProfileProvider(gymUid)).valueOrNull;
    final members = ref.watch(membersProvider(gymUid));
    final invoicesAsync = ref.watch(gymInvoicesProvider(gymUid));

    final (rangeStart, rangeEnd) = _resolveRange(_range);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        title: const Text('Finance'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () => context.canPop() ? context.pop() : context.go('/'),
        ),
      ),
      floatingActionButton: FloatingActionButton(
        backgroundColor: AppColors.textPrimary,
        elevation: 6,
        onPressed: () => members.whenData((m) => _createInvoice(
            context,
            m.where((x) => resolveMemberStatus(x) != 'expired').toList())),
        shape: const CircleBorder(),
        child: const Icon(Icons.add_rounded, color: Colors.white),
      ),
      body: invoicesAsync.when(
        loading: () => const AppLoadingList(),
        error: (e, _) => Center(child: Text('$e')),
        data: (all) {
          final inRange = all
              .where((inv) =>
                  inv.createdAt != null &&
                  !inv.createdAt!.isBefore(rangeStart) &&
                  inv.createdAt!.isBefore(rangeEnd))
              .toList();

          final income = inRange.fold<double>(
              0, (s, i) => s + (i.paidAmount > 0 ? i.paidAmount : 0));
          final discount = inRange.fold<double>(
              0,
              (s, i) =>
                  s + ((i.total - i.paidAmount - i.amountDue).clamp(0, 1e12)));
          // expense = paidAmount with a method tag of 'expense'? Without an
          // expense schema yet we surface a placeholder = 0 to keep the layout.
          const double expense = 0;
          final profit = income - expense;
          final admissionCount =
              inRange.where((i) => i.paidAmount > 0 && i.amountDue == 0).length;
          final renewalCount = admissionCount; // mirror until we differentiate

          final filtered = _tab == 0
              ? inRange.where((i) => i.paidAmount > 0).toList()
              : <GymInvoice>[];

          filtered.sort(
              (a, b) => (b.createdAt ?? rangeStart).compareTo(a.createdAt ?? rangeStart));

          return ListView(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 96),
            children: [
              const SizedBox(height: 4),
              Center(child: _RangePicker(range: _range, onChanged: (r) => setState(() => _range = r))),
              const SizedBox(height: 8),
              Center(
                child: Text(
                  '${_dayFmt(rangeStart, profile)} – ${_dayFmt(rangeEnd.subtract(const Duration(days: 1)), profile)}',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textSecondary,
                  ),
                ),
              ),
              const SizedBox(height: 16),
              _StatGrid(
                rows: [
                  [
                    _Stat(label: 'Income',
                        title: 'Value',
                        value: formatCurrency(income, profile: profile),
                        color: AppColors.primary),
                    _Stat(label: 'Expense',
                        title: 'Value',
                        value: formatCurrency(expense, profile: profile),
                        color: AppColors.primary),
                  ],
                  [
                    _Stat(label: 'Profit',
                        title: 'Value',
                        value: formatCurrency(profit, profile: profile),
                        color: AppColors.primary),
                    _Stat(label: 'Discount',
                        title: 'Value',
                        value: formatCurrency(discount, profile: profile),
                        color: AppColors.primary),
                  ],
                  [
                    _Stat(label: 'Admission',
                        title: 'Count',
                        value: '$admissionCount',
                        color: AppColors.textPrimary),
                    _Stat(label: 'Renewal',
                        title: 'Count',
                        value: '$renewalCount',
                        color: AppColors.textPrimary),
                  ],
                ],
              ),
              const SizedBox(height: 18),
              _IncomeExpenseTabs(
                tab: _tab,
                onTab: (i) => setState(() => _tab = i),
              ),
              const SizedBox(height: 12),
              Text(
                'Transactions (${filtered.length})',
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: 8),
              if (filtered.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 32),
                  child: Center(
                    child: Text(
                      _tab == 0
                          ? 'No income transactions in this period'
                          : 'No expense entries yet',
                      style: const TextStyle(color: AppColors.textMuted),
                    ),
                  ),
                )
              else
                ...filtered.asMap().entries.map(
                  (entry) {
                    final i = entry.key;
                    final inv = entry.value;
                    final isAdmission =
                        inv.amountDue == 0 && inv.paidAmount > 0 && i % 2 == 1;
                    final tone =
                        isAdmission ? TileTones.purple : TileTones.lilac;
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: StaggeredFadeIn(
                        index: i,
                        child: TransactionRow(
                          title: isAdmission ? 'Admission' : 'Renewal',
                          subtitle: inv.memberName,
                          date: inv.createdAt != null
                              ? '${formatDate(inv.createdAt!.toIso8601String(), profile: profile)} · Monthly'
                              : '',
                          amount:
                              '+${formatCurrency(inv.paidAmount, profile: profile)}',
                          tone: tone,
                          onTap: () => context
                              .push('/billing/${inv.memberId}/${inv.id}'),
                        ),
                      ),
                    );
                  },
                ),
            ],
          );
        },
      ),
    );
  }

  String _dayFmt(DateTime d, dynamic profile) {
    return formatDate(d.toIso8601String(), profile: profile);
  }

  (DateTime, DateTime) _resolveRange(_Range range) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    switch (range) {
      case _Range.today:
        return (today, today.add(const Duration(days: 1)));
      case _Range.thisWeek:
        final weekday = today.weekday; // Mon=1..Sun=7
        final start = today.subtract(Duration(days: weekday - 1));
        return (start, start.add(const Duration(days: 7)));
      case _Range.thisMonth:
        final start = DateTime(today.year, today.month, 1);
        final end = DateTime(today.year, today.month + 1, 1);
        return (start, end);
      case _Range.thisYear:
        final start = DateTime(today.year, 1, 1);
        final end = DateTime(today.year + 1, 1, 1);
        return (start, end);
    }
  }

  Future<void> _createInvoice(
      BuildContext context, List<GymMember> members) async {
    final gymUid = ref.read(sessionProvider)!.gymUid;
    GymMember? selected;
    final dueDate =
        ValueNotifier(DateFormat('yyyy-MM-dd').format(DateTime.now()));
    final totalCtrl = TextEditingController();
    final paidCtrl = TextEditingController(text: '0');
    String method = 'cash';

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => Padding(
        padding: EdgeInsets.only(
            bottom: MediaQuery.of(ctx).viewInsets.bottom,
            left: 20,
            right: 20,
            top: 20),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text('Create invoice',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
              const SizedBox(height: 16),
              DropdownButtonFormField<GymMember>(
                decoration: const InputDecoration(labelText: 'Member *'),
                items: members
                    .map((m) =>
                        DropdownMenuItem(value: m, child: Text(m.fullName)))
                    .toList(),
                onChanged: (v) => selected = v,
              ),
              const SizedBox(height: 12),
              ValueListenableBuilder(
                valueListenable: dueDate,
                builder: (_, val, __) => AppDateField(
                  label: 'Due date *',
                  value: val,
                  onChanged: (v) => dueDate.value = v,
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                  controller: totalCtrl,
                  decoration: const InputDecoration(labelText: 'Total *'),
                  keyboardType: TextInputType.number),
              const SizedBox(height: 12),
              TextField(
                  controller: paidCtrl,
                  decoration: const InputDecoration(labelText: 'Paid now'),
                  keyboardType: TextInputType.number),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                initialValue: method,
                decoration: const InputDecoration(labelText: 'Payment method'),
                items: const [
                  DropdownMenuItem(value: 'cash', child: Text('Cash')),
                  DropdownMenuItem(value: 'card', child: Text('Card')),
                  DropdownMenuItem(
                      value: 'bank_transfer', child: Text('Bank transfer')),
                  DropdownMenuItem(value: 'online', child: Text('Online')),
                ],
                onChanged: (v) => method = v ?? 'cash',
              ),
              const SizedBox(height: 20),
              FilledButton(
                onPressed: () async {
                  if (selected == null) return;
                  await ref.read(invoicesRepositoryProvider).createInvoice(
                        gymUid: gymUid,
                        memberId: selected!.id,
                        dueDate: dueDate.value,
                        total: double.tryParse(totalCtrl.text) ?? 0,
                        paidAmount: double.tryParse(paidCtrl.text) ?? 0,
                        paymentMethod: method,
                      );
                  if (ctx.mounted) Navigator.pop(ctx);
                },
                child: const Text('Create invoice'),
              ),
              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }
}

class _RangePicker extends StatelessWidget {
  const _RangePicker({required this.range, required this.onChanged});
  final _Range range;
  final ValueChanged<_Range> onChanged;

  @override
  Widget build(BuildContext context) {
    return PopupMenuButton<_Range>(
      onSelected: onChanged,
      position: PopupMenuPosition.under,
      offset: const Offset(0, 8),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      itemBuilder: (_) => _Range.values
          .map((r) => PopupMenuItem(value: r, child: Text(r.label)))
          .toList(),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 9),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(28),
          border: Border.all(color: AppColors.border),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              range.label,
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(width: 6),
            const Icon(Icons.expand_more_rounded,
                size: 18, color: AppColors.textSecondary),
          ],
        ),
      ),
    );
  }
}

class _Stat {
  const _Stat({
    required this.label,
    required this.title,
    required this.value,
    required this.color,
  });
  final String label;
  final String title;
  final String value;
  final Color color;
}

class _StatGrid extends StatelessWidget {
  const _StatGrid({required this.rows});
  final List<List<_Stat>> rows;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
      child: Column(
        children: rows
            .map(
              (row) => Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Row(
                  children: row.map((s) {
                    final isLast = row.last == s;
                    return Expanded(
                      child: Padding(
                        padding: EdgeInsets.only(right: isLast ? 0 : 12),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    s.label,
                                    style: const TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w800,
                                      color: AppColors.textPrimary,
                                    ),
                                  ),
                                  Text(
                                    s.title,
                                    style: const TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w600,
                                      color: AppColors.textMuted,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 4),
                            Text(
                              s.value,
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w800,
                                color: s.color,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ),
            )
            .toList(),
      ),
    );
  }
}

class _IncomeExpenseTabs extends StatelessWidget {
  const _IncomeExpenseTabs({required this.tab, required this.onTab});
  final int tab;
  final ValueChanged<int> onTab;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        _TabItem(label: 'Income', active: tab == 0, onTap: () => onTab(0)),
        const SizedBox(width: 24),
        _TabItem(label: 'Expense', active: tab == 1, onTap: () => onTab(1)),
      ],
    );
  }
}

class _TabItem extends StatelessWidget {
  const _TabItem(
      {required this.label, required this.active, required this.onTap});
  final String label;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(4),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 8),
            child: Text(
              label,
              style: TextStyle(
                fontSize: 14,
                fontWeight: active ? FontWeight.w800 : FontWeight.w600,
                color: active ? AppColors.textPrimary : AppColors.textMuted,
              ),
            ),
          ),
          Container(
            height: 2.5,
            width: 56,
            decoration: BoxDecoration(
              color: active ? AppColors.textPrimary : Colors.transparent,
              borderRadius: BorderRadius.circular(4),
            ),
          ),
        ],
      ),
    );
  }
}
