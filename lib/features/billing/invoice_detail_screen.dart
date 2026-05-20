import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/utils/format.dart';
import '../../models/gym_invoice.dart';
import '../../providers/providers.dart';
import '../../widgets/app_back_button.dart';
import '../../widgets/status_chip.dart';

class InvoiceDetailScreen extends ConsumerWidget {
  const InvoiceDetailScreen({
    super.key,
    required this.memberId,
    required this.invoiceId,
  });

  final String memberId;
  final String invoiceId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final gymUid = ref.watch(sessionProvider)!.gymUid;
    final profile = ref.watch(gymProfileProvider(gymUid)).valueOrNull;
    final invoices = ref.watch(memberInvoicesProvider((gymUid: gymUid, memberId: memberId)));

    return Scaffold(
      appBar: AppBar(
        leading: const AppBackButton(),
        automaticallyImplyLeading: false,
        title: const Text('Invoice'),
      ),
      body: invoices.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('$e')),
        data: (list) {
          GymInvoice? inv;
          for (final i in list) {
            if (i.id == invoiceId) {
              inv = i;
              break;
            }
          }
          if (inv == null) return const Center(child: Text('Not found'));
          final invoice = inv;

          return ListView(
            padding: const EdgeInsets.all(20),
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(invoice.invoiceNumber, style: Theme.of(context).textTheme.headlineSmall),
                  ),
                  StatusChip(status: invoice.status),
                ],
              ),
              const SizedBox(height: 8),
              Text(invoice.memberName, style: const TextStyle(color: Colors.grey)),
              if (invoice.memberCode != null) Text(invoice.memberCode!, style: const TextStyle(color: Colors.grey)),
              const Divider(height: 32),
              _Row('Total', formatCurrency(invoice.total, profile: profile)),
              _Row('Paid', formatCurrency(invoice.paidAmount, profile: profile)),
              _Row('Due', formatCurrency(invoice.amountDue, profile: profile)),
              _Row('Due date', formatDate(invoice.dueDate)),
              if (invoice.paymentMethod != null) _Row('Method', invoice.paymentMethod!),
              if (invoice.paymentReference != null) _Row('Reference', invoice.paymentReference!),
              if (invoice.amountDue > 0) ...[
                const SizedBox(height: 24),
                FilledButton(
                  onPressed: () => _recordPayment(context, ref, invoice.amountDue),
                  child: const Text('Record full payment'),
                ),
              ],
            ],
          );
        },
      ),
    );
  }

  Future<void> _recordPayment(BuildContext context, WidgetRef ref, double amount) async {
    final gymUid = ref.read(sessionProvider)!.gymUid;
    var method = 'cash';
    final refCtrl = TextEditingController();
    final payAmount = TextEditingController(text: amount.toStringAsFixed(2));

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Record payment'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: payAmount,
              decoration: const InputDecoration(labelText: 'Amount'),
              keyboardType: TextInputType.number,
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              value: method,
              decoration: const InputDecoration(labelText: 'Method'),
              items: const [
                DropdownMenuItem(value: 'cash', child: Text('Cash')),
                DropdownMenuItem(value: 'card', child: Text('Card')),
                DropdownMenuItem(value: 'bank_transfer', child: Text('Bank transfer')),
                DropdownMenuItem(value: 'online', child: Text('Online')),
              ],
              onChanged: (v) => method = v ?? 'cash',
            ),
            const SizedBox(height: 12),
            TextField(
              controller: refCtrl,
              decoration: const InputDecoration(labelText: 'Reference (optional)'),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Save')),
        ],
      ),
    );

    if (ok != true) return;

    await ref.read(invoicesRepositoryProvider).recordPayment(
          gymUid: gymUid,
          memberId: memberId,
          invoiceId: invoiceId,
          amount: double.tryParse(payAmount.text) ?? amount,
          method: method,
          reference: refCtrl.text.trim().isEmpty ? null : refCtrl.text.trim(),
        );
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Payment recorded')));
    }
  }
}

class _Row extends StatelessWidget {
  const _Row(this.label, this.value);
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(color: Colors.grey)),
          Flexible(child: Text(value, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16), textAlign: TextAlign.end)),
        ],
      ),
    );
  }
}
