import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../services/local_photo_service.dart';
import '../../widgets/gradient_header.dart';
import '../../widgets/person_avatar.dart';
import '../../widgets/status_chip.dart';
import '../../models/app_session.dart';
import '../../providers/providers.dart';

class StaffScreen extends ConsumerWidget {
  const StaffScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(sessionProvider)!;
    final gymUid = session.gymUid;
    final canUploadPhotos = session.role == StaffRole.owner;
    final staff = ref.watch(staffListProvider(gymUid));

    return Scaffold(
      body: Column(
        children: [
          const GradientHeader(
            title: 'Staff',
            subtitle: 'Team & roles — provision logins on web',
          ),
          Expanded(
            child: staff.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, _) => Center(child: Text('$e')),
              data: (list) => ListView.separated(
                padding: const EdgeInsets.all(16),
                itemCount: list.length,
                separatorBuilder: (_, __) => const SizedBox(height: 8),
                itemBuilder: (_, i) {
                  final s = list[i];
                  return Card(
                    child: ListTile(
                      leading: PersonAvatar(
                        gymUid: gymUid,
                        entity: PhotoEntity.staff,
                        id: s.id,
                        name: s.fullName,
                        hasLocalPhoto: s.hasLocalPhoto,
                        radius: 22,
                        showUploadBadge: canUploadPhotos,
                      ),
                      title: Text(s.fullName),
                      subtitle: Text('${s.email}\n${s.role.replaceAll('_', ' ')}'),
                      isThreeLine: true,
                      trailing: StatusChip(status: s.active ? 'active' : 'expired'),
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
}
