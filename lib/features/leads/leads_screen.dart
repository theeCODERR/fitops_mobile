import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_colors.dart';
import '../../providers/providers.dart';
import '../../widgets/app_form_fields.dart';
import '../../widgets/gradient_header.dart';
import '../../widgets/status_chip.dart';
import '../../widgets/ui_motion.dart';

class LeadsScreen extends ConsumerStatefulWidget {
  const LeadsScreen({super.key});

  @override
  ConsumerState<LeadsScreen> createState() => _LeadsScreenState();
}

class _LeadsScreenState extends ConsumerState<LeadsScreen> {
  String _stageFilter = 'all';

  @override
  Widget build(BuildContext context) {
    final gymUid = ref.watch(sessionProvider)!.gymUid;
    final leads = ref.watch(leadsProvider(gymUid));

    return Scaffold(
      floatingActionButton: FloatingActionButton(
        onPressed: () => _showLeadForm(context, ref, gymUid),
        child: const Icon(Icons.add_rounded),
      ),
      body: Column(
        children: [
          const GradientHeader(title: 'Leads', subtitle: 'Sales pipeline'),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: DropdownButtonFormField<String>(
              value: _stageFilter,
              decoration: const InputDecoration(labelText: 'Stage filter'),
              items: const [
                DropdownMenuItem(value: 'all', child: Text('All stages')),
                DropdownMenuItem(value: 'new', child: Text('New')),
                DropdownMenuItem(value: 'contacted', child: Text('Contacted')),
                DropdownMenuItem(value: 'trial', child: Text('Trial')),
                DropdownMenuItem(value: 'won', child: Text('Won')),
                DropdownMenuItem(value: 'lost', child: Text('Lost')),
              ],
              onChanged: (v) => setState(() => _stageFilter = v ?? 'all'),
            ),
          ),
          Expanded(
            child: leads.when(
              loading: () => const AppLoadingList(),
              error: (e, _) => Center(child: Text('$e')),
              data: (list) {
                final filtered = _stageFilter == 'all'
                    ? list
                    : list.where((l) => l.stage == _stageFilter).toList();
                return ListView.separated(
                  padding: const EdgeInsets.all(16),
                  itemCount: filtered.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 8),
                  itemBuilder: (_, i) {
                    final l = filtered[i];
                    return StaggeredFadeIn(
                      index: i,
                      child: PressableCard(
                        onTap: () => _showLeadForm(context, ref, gymUid, existingId: l.id, lead: l),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(l.fullName, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
                                  const SizedBox(height: 4),
                                  Text(
                                    '${l.phone}${l.email != null ? ' · ${l.email}' : ''}',
                                    style: const TextStyle(fontSize: 12, color: AppColors.textMuted),
                                  ),
                                ],
                              ),
                            ),
                            StatusChip(status: l.stage),
                          ],
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _showLeadForm(
    BuildContext context,
    WidgetRef ref,
    String gymUid, {
    String? existingId,
    dynamic lead,
  }) async {
    final name = TextEditingController(text: lead?.fullName ?? '');
    final phone = TextEditingController(text: lead?.phone ?? '');
    final email = TextEditingController(text: lead?.email ?? '');
    final source = TextEditingController(text: lead?.source ?? '');
    final notes = TextEditingController(text: lead?.notes ?? '');
    final assigned = TextEditingController(text: lead?.assignedToName ?? '');
    var stage = lead?.stage ?? 'new';
    var followUp = lead?.nextFollowUpDate;

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom, left: 20, right: 20, top: 20),
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(existingId == null ? 'New lead' : 'Edit lead', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
              const SizedBox(height: 20),
              AppFormColumn(
                children: [
                  AppTextField(controller: name, label: 'Full name *'),
                  AppTextField(controller: phone, label: 'Phone *', keyboardType: TextInputType.phone),
                  AppTextField(controller: email, label: 'Email', keyboardType: TextInputType.emailAddress),
                  AppTextField(controller: source, label: 'Source'),
                  AppTextField(controller: assigned, label: 'Assigned to'),
                  AppDateField(label: 'Next follow-up', value: followUp, onChanged: (v) => followUp = v),
                  AppTextField(controller: notes, label: 'Notes', maxLines: 3),
                  DropdownButtonFormField<String>(
                    value: stage,
                    decoration: appFieldDecoration(context, label: 'Stage'),
                    items: const [
                      DropdownMenuItem(value: 'new', child: Text('New')),
                      DropdownMenuItem(value: 'contacted', child: Text('Contacted')),
                      DropdownMenuItem(value: 'trial', child: Text('Trial')),
                      DropdownMenuItem(value: 'won', child: Text('Won')),
                      DropdownMenuItem(value: 'lost', child: Text('Lost')),
                    ],
                    onChanged: (v) => stage = v ?? 'new',
                  ),
                ],
              ),
              const SizedBox(height: 20),
              FilledButton(
                onPressed: () async {
                  final data = {
                    'fullName': name.text.trim(),
                    'phone': phone.text.trim(),
                    'email': email.text.trim().isEmpty ? null : email.text.trim(),
                    'source': source.text.trim().isEmpty ? null : source.text.trim(),
                    'notes': notes.text.trim().isEmpty ? null : notes.text.trim(),
                    'assignedToName': assigned.text.trim().isEmpty ? null : assigned.text.trim(),
                    'nextFollowUpDate': followUp,
                    'stage': stage,
                  };
                  if (existingId == null) {
                    await ref.read(leadsRepositoryProvider).addLead(gymUid, data);
                  } else {
                    await ref.read(leadsRepositoryProvider).updateLead(gymUid, existingId, data);
                  }
                  if (ctx.mounted) Navigator.pop(ctx);
                },
                child: const Text('Save'),
              ),
              if (existingId != null) ...[
                const SizedBox(height: 8),
                TextButton(
                  onPressed: () async {
                    await ref.read(leadsRepositoryProvider).deleteLead(gymUid, existingId);
                    if (ctx.mounted) Navigator.pop(ctx);
                  },
                  child: const Text('Delete lead', style: TextStyle(color: Colors.red)),
                ),
              ],
              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }
}
