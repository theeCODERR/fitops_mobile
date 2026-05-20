import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../models/gym_plan.dart';
import '../../providers/providers.dart';
import '../../services/local_photo_service.dart';
import '../../widgets/app_form_fields.dart';
import '../../widgets/app_back_button.dart';
import '../../widgets/person_avatar.dart';

class AddMemberScreen extends ConsumerStatefulWidget {
  const AddMemberScreen({super.key, this.memberId});

  final String? memberId;

  @override
  ConsumerState<AddMemberScreen> createState() => _AddMemberScreenState();
}

class _AddMemberScreenState extends ConsumerState<AddMemberScreen> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _phone = TextEditingController();
  final _email = TextEditingController();
  final _address = TextEditingController();
  final _altPhone = TextEditingController();
  final _age = TextEditingController();
  final _notes = TextEditingController();
  final _payment = TextEditingController();
  String _status = 'active';
  String _gender = 'unspecified';
  String _joiningDate = DateFormat('yyyy-MM-dd').format(DateTime.now());
  String? _planId;
  bool _loaded = false;
  bool _saving = false;
  File? _photoFile;
  final _picker = ImagePicker();

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    _email.dispose();
    _address.dispose();
    _altPhone.dispose();
    _age.dispose();
    _notes.dispose();
    _payment.dispose();
    super.dispose();
  }

  void _loadMember() {
    if (widget.memberId == null || _loaded) return;
    final gymUid = ref.read(sessionProvider)!.gymUid;
    ref.read(membersRepositoryProvider).getMember(gymUid, widget.memberId!).then((m) {
      if (m == null || !mounted) return;
      _name.text = m.fullName;
      _phone.text = m.phone;
      _email.text = m.email ?? '';
      _address.text = m.address ?? '';
      _status = m.status;
      _gender = m.gender ?? 'unspecified';
      _joiningDate = m.joiningDate ?? _joiningDate;
      _planId = m.currentPlanId;
      _notes.text = m.notes ?? '';
      if (m.lastPaymentAmount != null) _payment.text = m.lastPaymentAmount.toString();
      setState(() => _loaded = true);
    });
  }

  String? _endDateForPlan(GymPlan? plan) {
    if (plan == null) return null;
    return DateFormat('yyyy-MM-dd').format(DateTime.now().add(Duration(days: plan.durationDays)));
  }

  Future<void> _save(List<GymPlan> plans) async {
    if (!_form.currentState!.validate()) return;
    setState(() => _saving = true);
    try {
      final gymUid = ref.read(sessionProvider)!.gymUid;
      GymPlan? plan;
      for (final p in plans) {
        if (p.id == _planId) {
          plan = p;
          break;
        }
      }
      final payment = double.tryParse(_payment.text);
      final data = {
        'fullName': _name.text.trim(),
        'phone': _phone.text.trim(),
        'email': _email.text.trim().isEmpty ? null : _email.text.trim(),
        'status': _status,
        'gender': _gender == 'unspecified' ? null : _gender,
        'joiningDate': _joiningDate,
        'address': _address.text.trim().isEmpty ? null : _address.text.trim(),
        'alternatePhone': _altPhone.text.trim().isEmpty ? null : _altPhone.text.trim(),
        'age': _age.text.trim().isEmpty ? null : int.tryParse(_age.text.trim()),
        'notes': _notes.text.trim().isEmpty ? null : _notes.text.trim(),
        'currentPlanId': _planId,
        'currentPlanName': plan?.name,
        if (_planId != null) 'membershipEndDate': _endDateForPlan(plan),
        if (payment != null && payment > 0) 'lastPaymentAmount': payment,
      };

      final photos = LocalPhotoService();
      if (widget.memberId != null) {
        await ref.read(membersRepositoryProvider).updateMember(gymUid, widget.memberId!, data);
        if (_photoFile != null) {
          await photos.savePhoto(
            gymUid: gymUid,
            entity: PhotoEntity.members,
            id: widget.memberId!,
            source: _photoFile!,
          );
        }
      } else {
        final memberId = await ref.read(membersRepositoryProvider).addMember(gymUid, data);
        if (_photoFile != null) {
          await photos.savePhoto(
            gymUid: gymUid,
            entity: PhotoEntity.members,
            id: memberId,
            source: _photoFile!,
          );
        }
      }
      if (mounted) context.pop();
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$e')));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _pickPhoto() async {
    final picked = await _picker.pickImage(source: ImageSource.gallery, maxWidth: 1024, imageQuality: 85);
    if (picked != null && mounted) {
      setState(() => _photoFile = File(picked.path));
    }
  }

  @override
  Widget build(BuildContext context) {
    _loadMember();
    final gymUid = ref.watch(sessionProvider)!.gymUid;
    final plans = ref.watch(plansProvider(gymUid));
    final isEdit = widget.memberId != null;

    return Scaffold(
      appBar: AppBar(
        leading: const AppBackButton(),
        automaticallyImplyLeading: false,
        title: Text(isEdit ? 'Edit member' : 'Add member'),
      ),
      body: Form(
        key: _form,
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Center(
              child: PersonPhotoPicker(
                name: _name.text,
                previewFile: _photoFile,
                onPick: _pickPhoto,
                onRemove: () => setState(() => _photoFile = null),
              ),
            ),
            const SizedBox(height: 20),
            TextFormField(
              controller: _name,
              decoration: const InputDecoration(labelText: 'Full name *'),
              validator: (v) => v == null || v.trim().isEmpty ? 'Required' : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _phone,
              decoration: const InputDecoration(labelText: 'Phone *'),
              keyboardType: TextInputType.phone,
              validator: (v) => v == null || v.trim().length < 6 ? 'Valid phone required' : null,
            ),
            const SizedBox(height: 12),
            TextFormField(controller: _email, decoration: const InputDecoration(labelText: 'Email'), keyboardType: TextInputType.emailAddress),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              value: _status,
              decoration: const InputDecoration(labelText: 'Status'),
              items: const [
                DropdownMenuItem(value: 'active', child: Text('Active')),
                DropdownMenuItem(value: 'pending', child: Text('Pending')),
                DropdownMenuItem(value: 'expired', child: Text('Expired')),
              ],
              onChanged: (v) => setState(() => _status = v ?? 'active'),
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              value: _gender,
              decoration: const InputDecoration(labelText: 'Gender'),
              items: const [
                DropdownMenuItem(value: 'unspecified', child: Text('Unspecified')),
                DropdownMenuItem(value: 'male', child: Text('Male')),
                DropdownMenuItem(value: 'female', child: Text('Female')),
                DropdownMenuItem(value: 'other', child: Text('Other')),
              ],
              onChanged: (v) => setState(() => _gender = v ?? 'unspecified'),
            ),
            const SizedBox(height: 12),
            AppDateField(label: 'Joining date', value: _joiningDate, onChanged: (v) => setState(() => _joiningDate = v)),
            const SizedBox(height: 12),
            plans.when(
              data: (list) => DropdownButtonFormField<String?>(
                value: _planId,
                decoration: const InputDecoration(labelText: 'Membership plan'),
                items: [
                  const DropdownMenuItem(value: null, child: Text('No plan')),
                  ...list.where((p) => p.active).map(
                        (p) => DropdownMenuItem(
                          value: p.id,
                          child: Text('${p.name} (${p.durationDays}d)'),
                        ),
                      ),
                ],
                onChanged: (v) => setState(() => _planId = v),
              ),
              loading: () => const SizedBox.shrink(),
              error: (_, __) => const SizedBox.shrink(),
            ),
            const SizedBox(height: 12),
            TextFormField(controller: _payment, decoration: const InputDecoration(labelText: 'Payment amount'), keyboardType: TextInputType.number),
            const SizedBox(height: 12),
            TextFormField(controller: _address, decoration: const InputDecoration(labelText: 'Address'), maxLines: 2),
            const SizedBox(height: 12),
            TextFormField(controller: _altPhone, decoration: const InputDecoration(labelText: 'Alternate phone'), keyboardType: TextInputType.phone),
            const SizedBox(height: 12),
            TextFormField(controller: _age, decoration: const InputDecoration(labelText: 'Age'), keyboardType: TextInputType.number),
            const SizedBox(height: 12),
            TextFormField(controller: _notes, decoration: const InputDecoration(labelText: 'Notes'), maxLines: 3),
            const SizedBox(height: 24),
            FilledButton(
              onPressed: _saving ? null : () => plans.whenData((list) => _save(list)),
              child: _saving
                  ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                  : Text(isEdit ? 'Save changes' : 'Save member'),
            ),
          ],
        ),
      ),
    );
  }
}
