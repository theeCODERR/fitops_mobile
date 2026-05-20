import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_colors.dart';
import '../../providers/providers.dart';
import '../../widgets/gradient_header.dart';

const _allModules = [
  ('pos', 'Point of Sale', Icons.point_of_sale_rounded, 'Sell products & services'),
  ('cafe', 'Cafe / Juice Bar', Icons.local_cafe_rounded, 'Menu & orders'),
  ('retail', 'Retail', Icons.shopping_bag_rounded, 'Supplements & merch'),
  ('inventory', 'Inventory', Icons.inventory_2_rounded, 'Stock tracking'),
  ('trainers', 'Advanced Trainers', Icons.sports_gymnastics_rounded, 'Sessions & commissions'),
  ('marketing', 'Marketing', Icons.campaign_rounded, 'Segments & campaigns'),
  ('advanced-analytics', 'Advanced Analytics', Icons.insights_rounded, 'Deeper insights'),
  ('integrations', 'Integrations', Icons.hub_rounded, 'Third-party tools'),
  ('branded-app', 'Branded App', Icons.phone_android_rounded, 'Member app branding'),
];

class ModulesScreen extends ConsumerWidget {
  const ModulesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final gymUid = ref.watch(sessionProvider)!.gymUid;
    final profile = ref.watch(gymProfileProvider(gymUid)).valueOrNull;
    final enabled = profile?.enabledModules ?? [];

    return Scaffold(
      body: Column(
        children: [
          const GradientHeader(
            title: 'Modules',
            subtitle: 'Extensions enabled for your gym',
          ),
          Expanded(
            child: ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: _allModules.length,
              separatorBuilder: (_, __) => const SizedBox(height: 8),
              itemBuilder: (_, i) {
                final (id, title, icon, desc) = _allModules[i];
                final on = enabled.contains(id);
                return Card(
                  child: ListTile(
                    leading: Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: (on ? AppColors.success : AppColors.textMuted)
                            .withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Icon(icon, color: on ? AppColors.success : AppColors.textMuted),
                    ),
                    title: Text(title),
                    subtitle: Text(desc),
                    trailing: Chip(
                      label: Text(on ? 'Enabled' : 'Off'),
                      backgroundColor: on
                          ? AppColors.success.withValues(alpha: 0.15)
                          : AppColors.surfaceAlt,
                    ),
                  ),
                );
              },
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Text(
              'Enable or configure modules in the web console under Extensions.',
              textAlign: TextAlign.center,
              style: TextStyle(color: AppColors.textMuted, fontSize: 12),
            ),
          ),
        ],
      ),
    );
  }
}
