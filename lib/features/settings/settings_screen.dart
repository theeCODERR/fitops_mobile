import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../providers/providers.dart';
import '../../widgets/gradient_header.dart';

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  final _name = TextEditingController();
  final _phone = TextEditingController();
  final _email = TextEditingController();
  final _address = TextEditingController();
  final _city = TextEditingController();
  final _state = TextEditingController();
  final _timezone = TextEditingController();
  final _tax = TextEditingController();
  final _invoicePrefix = TextEditingController();
  bool _loaded = false;

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    _email.dispose();
    _address.dispose();
    _city.dispose();
    _state.dispose();
    _timezone.dispose();
    _tax.dispose();
    _invoicePrefix.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final gymUid = ref.watch(sessionProvider)!.gymUid;
    final profile = ref.watch(gymProfileProvider(gymUid));

    profile.whenData((p) {
      if (p != null && !_loaded) {
        _name.text = p.gymName;
        _phone.text = p.phone;
        _email.text = p.email;
        _address.text = p.address;
        _city.text = p.locationCity;
        _state.text = p.locationState;
        _timezone.text = p.timezone;
        _tax.text = p.taxPercent.toString();
        _invoicePrefix.text = p.invoicePrefix ?? '';
        _loaded = true;
      }
    });

    return Scaffold(
      body: Column(
        children: [
          GradientHeader(
            title: 'Settings',
            subtitle: profile.valueOrNull?.gymId != null ? 'Gym ID: ${profile.valueOrNull!.gymId}' : 'Gym profile',
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(20),
              children: [
                TextField(controller: _name, decoration: const InputDecoration(labelText: 'Gym name *')),
                const SizedBox(height: 12),
                TextField(controller: _phone, decoration: const InputDecoration(labelText: 'Phone')),
                const SizedBox(height: 12),
                TextField(controller: _email, decoration: const InputDecoration(labelText: 'Email')),
                const SizedBox(height: 12),
                TextField(controller: _address, decoration: const InputDecoration(labelText: 'Address'), maxLines: 2),
                const SizedBox(height: 12),
                TextField(controller: _city, decoration: const InputDecoration(labelText: 'City')),
                const SizedBox(height: 12),
                TextField(controller: _state, decoration: const InputDecoration(labelText: 'State')),
                const SizedBox(height: 12),
                TextField(controller: _timezone, decoration: const InputDecoration(labelText: 'Timezone')),
                const SizedBox(height: 12),
                TextField(controller: _tax, decoration: const InputDecoration(labelText: 'Tax %'), keyboardType: TextInputType.number),
                const SizedBox(height: 12),
                TextField(controller: _invoicePrefix, decoration: const InputDecoration(labelText: 'Invoice prefix')),
                const SizedBox(height: 24),
                FilledButton(
                  onPressed: () async {
                    await ref.read(gymRepositoryProvider).updateGymProfile(gymUid, {
                      'gymName': _name.text.trim(),
                      'phone': _phone.text.trim(),
                      'email': _email.text.trim(),
                      'address': _address.text.trim(),
                      'locationCity': _city.text.trim(),
                      'locationState': _state.text.trim(),
                      'timezone': _timezone.text.trim(),
                      'taxPercent': double.tryParse(_tax.text) ?? 0,
                      if (_invoicePrefix.text.trim().isNotEmpty) 'invoicePrefix': _invoicePrefix.text.trim(),
                    });
                    if (mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Settings saved')),
                      );
                    }
                  },
                  child: const Text('Save changes'),
                ),
                const SizedBox(height: 16),
                OutlinedButton(
                  onPressed: () => ref.read(authControllerProvider.notifier).signOut(),
                  child: const Text('Sign out'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
