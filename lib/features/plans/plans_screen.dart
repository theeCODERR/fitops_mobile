import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_colors.dart';
import '../../core/utils/format.dart';
import '../../models/gym_plan.dart';
import '../../providers/providers.dart';
import '../../widgets/app_form_fields.dart';
import '../../widgets/gradient_header.dart';

class PlansScreen extends ConsumerWidget {
  const PlansScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final gymUid = ref.watch(sessionProvider)!.gymUid;
    final profile = ref.watch(gymProfileProvider(gymUid)).valueOrNull;
    final plans = ref.watch(plansProvider(gymUid));

    return Scaffold(
      floatingActionButton: FloatingActionButton(
        onPressed: () => _showPlanDialog(context, ref, gymUid),
        child: const Icon(Icons.add_rounded),
      ),
      body: Column(
        children: [
          const GradientHeader(title: 'Plans', subtitle: 'Membership products'),
          Expanded(
            child: plans.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, _) => Center(child: Text('$e')),
              data: (list) => ListView.separated(
                padding: const EdgeInsets.all(16),
                itemCount: list.length,
                separatorBuilder: (_, __) => const SizedBox(height: 8),
                itemBuilder: (_, i) {
                  final p = list[i];
                  return Card(
                    key: ValueKey('plan_${p.id}'),
                    child: ListTile(
                      title: Text(p.name),
                      subtitle: Text(
                        '${p.durationDays} days${p.entryLimit != null ? " · ${p.entryLimit} entries" : ""}${p.description != null ? "\n${p.description}" : ""}',
                      ),
                      isThreeLine: p.description != null,
                      trailing: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            formatCurrency(p.price, profile: profile),
                            style: const TextStyle(fontWeight: FontWeight.w800, color: AppColors.primary),
                          ),
                          Text(p.active ? 'Active' : 'Inactive', style: const TextStyle(fontSize: 11)),
                        ],
                      ),
                      onTap: () => _showPlanDialog(context, ref, gymUid, existing: p),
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

  Future<void> _showPlanDialog(
    BuildContext context,
    WidgetRef ref,
    String gymUid, {
    GymPlan? existing,
  }) async {
    final name = TextEditingController(text: existing?.name ?? '');
    final desc = TextEditingController(text: existing?.description ?? '');
    final price = TextEditingController(text: existing?.price.toString() ?? '');
    final days = TextEditingController(text: '${existing?.durationDays ?? 30}');
    final entry = TextEditingController(text: existing?.entryLimit?.toString() ?? '');
    var active = existing?.active ?? true;

    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSt) {
          Future<void> save() async {
            final plan = GymPlan(
              id: existing?.id ?? '',
              name: name.text.trim(),
              description: desc.text.trim().isEmpty ? null : desc.text.trim(),
              durationDays: int.tryParse(days.text) ?? 30,
              price: double.tryParse(price.text) ?? 0,
              entryLimit: entry.text.trim().isEmpty ? null : int.tryParse(entry.text),
              active: active,
            );
            if (existing == null) {
              await ref.read(plansRepositoryProvider).createPlan(gymUid, plan);
            } else {
              await ref.read(plansRepositoryProvider).updatePlan(gymUid, existing.id, {
                ...plan.toCreateMap(),
                'active': active,
              });
            }
            if (ctx.mounted) Navigator.pop(ctx);
          }

          return AppFormDialog(
            title: existing == null ? 'New plan' : 'Edit plan',
            fields: [
              AppTextField(controller: name, label: 'Name *'),
              AppTextField(controller: desc, label: 'Description', maxLines: 2),
              AppTextField(controller: price, label: 'Price *', keyboardType: const TextInputType.numberWithOptions(decimal: true)),
              AppTextField(controller: days, label: 'Duration (days) *', keyboardType: TextInputType.number),
              AppTextField(controller: entry, label: 'Entry limit (optional)', keyboardType: TextInputType.number),
              AppSwitchField(
                label: 'Status',
                subtitle: active ? 'Plan is active' : 'Plan is hidden',
                value: active,
                onChanged: (v) => setSt(() => active = v),
              ),
            ],
            footer: AppFormActions(
              leading: existing != null
                  ? Align(
                      alignment: Alignment.centerLeft,
                      child: TextButton.icon(
                        onPressed: () async {
                          await ref.read(plansRepositoryProvider).deletePlan(gymUid, existing.id);
                          if (ctx.mounted) Navigator.pop(ctx);
                        },
                        icon: const Icon(Icons.delete_outline_rounded, size: 18),
                        label: const Text('Delete plan'),
                        style: TextButton.styleFrom(foregroundColor: AppColors.error),
                      ),
                    )
                  : null,
              onCancel: () => Navigator.pop(ctx),
              onSave: save,
            ),
          );
        },
      ),
    );
  }
}
