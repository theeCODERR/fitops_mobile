import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/rbac.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../models/app_session.dart';
import '../../providers/providers.dart';
import '../../widgets/design_system.dart';
import '../../widgets/ui_motion.dart';

/// Side drawer: former “More / Manager” tools (operations, sales, workspace).
class ShellDrawer extends ConsumerWidget {
  const ShellDrawer({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final allowed = ref.watch(staffAllowedPagesProvider).valueOrNull;
    final session = ref.watch(sessionProvider)!;
    final profile = ref.watch(gymProfileProvider(session.gymUid)).valueOrNull;

    bool can(String page) => canAccessPage(session, page, allowedPages: allowed);

    final operations = <_DrawerTool>[
      if (can(AppPages.attendance))
        const _DrawerTool(
          title: 'Attendance',
          icon: Icons.qr_code_scanner_rounded,
          route: '/attendance',
          tone: TileTones.purple,
        ),
      if (can(AppPages.classes))
        const _DrawerTool(
          title: 'Classes',
          icon: Icons.calendar_month_rounded,
          route: '/classes',
          tone: TileTones.blue,
        ),
      if (can(AppPages.plans))
        const _DrawerTool(
          title: 'Membership Plans',
          icon: Icons.card_membership_rounded,
          route: '/plans',
          tone: TileTones.mint,
        ),
    ];

    final salesGrowth = <_DrawerTool>[
      if (can(AppPages.leads))
        const _DrawerTool(
          title: 'Leads & Enquiries',
          icon: Icons.person_add_alt_1_rounded,
          route: '/leads',
          tone: TileTones.amber,
        ),
      if (can(AppPages.reports))
        const _DrawerTool(
          title: 'Reports & Analytics',
          icon: Icons.insights_rounded,
          route: '/reports',
          tone: TileTones.lilac,
        ),
      if (can(AppPages.extensions))
        const _DrawerTool(
          title: 'Modules & Add-ons',
          icon: Icons.extension_rounded,
          route: '/modules',
          tone: TileTones.pink,
        ),
    ];

    final workspace = <_DrawerTool>[
      if (can(AppPages.staff))
        const _DrawerTool(
          title: 'Staff & Admin Access',
          icon: Icons.badge_rounded,
          route: '/staff',
          tone: TileTones.purple,
        ),
      const _DrawerTool(
        title: 'Learn FitOps',
        icon: Icons.school_rounded,
        route: '/learn',
        tone: TileTones.mint,
      ),
      const _DrawerTool(
        title: 'Help & Support',
        icon: Icons.help_outline_rounded,
        route: '/help',
        tone: TileTones.blue,
      ),
      const _DrawerTool(
        title: 'Report a Bug',
        icon: Icons.bug_report_outlined,
        route: '/report-bug',
        tone: TileTones.pink,
      ),
    ];

    return Drawer(
      backgroundColor: AppColors.surface,
      child: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    gradient: AppTheme.heroGradient,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: const Icon(Icons.fitness_center_rounded, color: Colors.white, size: 22),
                ),
                const SizedBox(width: 12),
                const Expanded(
                  child: Text(
                    'FitOps',
                    style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
                  ),
                ),
                IconButton(
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.close_rounded),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              profile?.gymName.isNotEmpty == true ? profile!.gymName : 'Your gym',
              style: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: AppColors.textSecondary,
              ),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 4),
            Text(
              _roleLabel(session),
              style: const TextStyle(fontSize: 12, color: AppColors.textMuted, fontWeight: FontWeight.w600),
            ),
            const Divider(height: 28),
            if (operations.isNotEmpty) _DrawerGroup(title: 'Operations', tools: operations),
            if (salesGrowth.isNotEmpty) _DrawerGroup(title: 'Sales & growth', tools: salesGrowth),
            _DrawerGroup(title: 'Workspace', tools: workspace),
            const SizedBox(height: 8),
            ListTile(
              leading: Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: TileTones.lilac.bg.withValues(alpha: 0.6),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(Icons.settings_rounded, color: TileTones.lilac.fg, size: 20),
              ),
              title: const Text('Settings', style: TextStyle(fontWeight: FontWeight.w700)),
              onTap: () {
                Navigator.pop(context);
                context.push('/settings');
              },
            ),
            const Divider(height: 24),
            ListTile(
              leading: const Icon(Icons.logout_rounded, color: AppColors.error),
              title: const Text('Sign out', style: TextStyle(fontWeight: FontWeight.w700, color: AppColors.error)),
              onTap: () async {
                Navigator.pop(context);
                await ref.read(authControllerProvider.notifier).signOut();
                if (context.mounted) context.go('/login');
              },
            ),
          ],
        ),
      ),
    );
  }

  String _roleLabel(AppSession session) {
    switch (session.role) {
      case StaffRole.owner:
        return 'Owner';
      case StaffRole.frontDesk:
        return 'Front desk';
      case StaffRole.trainer:
        return 'Trainer';
    }
  }
}

class _DrawerTool {
  const _DrawerTool({
    required this.title,
    required this.icon,
    required this.route,
    required this.tone,
  });
  final String title;
  final IconData icon;
  final String route;
  final ({Color bg, Color fg}) tone;
}

class _DrawerGroup extends StatelessWidget {
  const _DrawerGroup({required this.title, required this.tools});
  final String title;
  final List<_DrawerTool> tools;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(4, 8, 4, 8),
          child: Text(
            title.toUpperCase(),
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w800,
              color: AppColors.textMuted,
              letterSpacing: 0.6,
            ),
          ),
        ),
        ...tools.asMap().entries.map((e) {
          final t = e.value;
          return StaggeredFadeIn(
            index: e.key,
            child: ListTile(
              contentPadding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
              leading: Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: t.tone.bg.withValues(alpha: 0.65),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(t.icon, color: t.tone.fg, size: 20),
              ),
              title: Text(t.title, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15)),
              trailing: const Icon(Icons.chevron_right_rounded, color: AppColors.textMuted, size: 20),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              onTap: () {
                Navigator.pop(context);
                context.push(t.route);
              },
            ),
          );
        }),
      ],
    );
  }
}
