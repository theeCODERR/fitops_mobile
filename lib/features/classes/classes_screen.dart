import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../models/gym_class.dart';
import '../../providers/providers.dart';
import '../../core/theme/app_colors.dart';
import '../../widgets/app_form_fields.dart';
import '../../widgets/gradient_header.dart';

const _days = ['Sun', 'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat'];

class ClassesScreen extends ConsumerWidget {
  const ClassesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final gymUid = ref.watch(sessionProvider)!.gymUid;
    final classes = ref.watch(classesProvider(gymUid));

    return Scaffold(
      floatingActionButton: FloatingActionButton(
        onPressed: () => _showClassForm(context, ref, gymUid),
        child: const Icon(Icons.add_rounded),
      ),
      body: Column(
        children: [
          const GradientHeader(title: 'Classes', subtitle: 'Weekly schedule'),
          Expanded(
            child: classes.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, _) => Center(child: Text('$e')),
              data: (list) {
                final byDay = <int, List<GymClass>>{};
                for (final c in list) {
                  byDay.putIfAbsent(c.dayOfWeek, () => []).add(c);
                }
                return ListView(
                  padding: const EdgeInsets.all(16),
                  children: List.generate(7, (d) {
                    final items = byDay[d] ?? [];
                    return Card(
                      key: ValueKey('class_day_$d'),
                      margin: const EdgeInsets.only(bottom: 12),
                      child: ExpansionTile(
                        title: Text(_days[d], style: const TextStyle(fontWeight: FontWeight.w700)),
                        subtitle: Text('${items.length} classes'),
                        children: items.isEmpty
                            ? [const ListTile(title: Text('No classes'))]
                            : items
                                .map(
                                  (c) => ListTile(
                                    title: Text(c.name),
                                    subtitle: Text('${c.startTime}–${c.endTime} · ${c.trainerName ?? "No trainer"} · ${c.booked}/${c.capacity}'),
                                    trailing: IconButton(
                                      icon: const Icon(Icons.edit_outlined),
                                      onPressed: () => _showClassForm(context, ref, gymUid, existing: c),
                                    ),
                                  ),
                                )
                                .toList(),
                      ),
                    );
                  }),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _showClassForm(
    BuildContext context,
    WidgetRef ref,
    String gymUid, {
    GymClass? existing,
  }) async {
    final name = TextEditingController(text: existing?.name ?? '');
    final desc = TextEditingController(text: existing?.description ?? '');
    final trainer = TextEditingController(text: existing?.trainerName ?? '');
    final capacity = TextEditingController(text: '${existing?.capacity ?? 20}');
    var classDate = existing?.startDate ?? DateFormat('yyyy-MM-dd').format(DateTime.now());
    var day = existing?.dayOfWeek ?? DateTime.now().weekday % 7;
    var start = existing?.startTime ?? '09:00';
    var end = existing?.endTime ?? '10:00';

    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSt) {
          Future<void> save() async {
            final data = {
              'name': name.text.trim(),
              'description': desc.text.trim().isEmpty ? null : desc.text.trim(),
              'trainerName': trainer.text.trim().isEmpty ? null : trainer.text.trim(),
              'startDate': classDate,
              'endDate': classDate,
              'dayOfWeek': day,
              'startTime': start,
              'endTime': end,
              'capacity': int.tryParse(capacity.text) ?? 20,
            };
            if (existing == null) {
              await ref.read(classesRepositoryProvider).addClass(gymUid, data);
            } else {
              await ref.read(classesRepositoryProvider).updateClass(gymUid, existing.id, data);
            }
            if (ctx.mounted) Navigator.pop(ctx);
          }

          return AppFormDialog(
            title: existing == null ? 'Add class' : 'Edit class',
            fields: [
              AppTextField(controller: name, label: 'Class name *'),
              AppTextField(controller: desc, label: 'Description', maxLines: 2),
              AppTextField(controller: trainer, label: 'Trainer'),
              AppDateField(
                label: 'Class date',
                value: classDate,
                onChanged: (v) {
                  setSt(() {
                    classDate = v;
                    final dt = DateTime.parse(v);
                    day = dt.weekday % 7;
                  });
                },
              ),
              AppTimeField(label: 'Start time', value: start, onChanged: (v) => setSt(() => start = v)),
              AppTimeField(label: 'End time', value: end, onChanged: (v) => setSt(() => end = v)),
              AppTextField(controller: capacity, label: 'Capacity', keyboardType: TextInputType.number),
            ],
            footer: AppFormActions(
              leading: existing != null
                  ? Align(
                      alignment: Alignment.centerLeft,
                      child: TextButton.icon(
                        onPressed: () async {
                          await ref.read(classesRepositoryProvider).deleteClass(gymUid, existing.id);
                          if (ctx.mounted) Navigator.pop(ctx);
                        },
                        icon: const Icon(Icons.delete_outline_rounded, size: 18),
                        label: const Text('Delete class'),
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
