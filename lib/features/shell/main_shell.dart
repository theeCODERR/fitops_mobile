import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/navigation/page_transitions.dart';
import '../../core/rbac.dart';
import '../../core/theme/app_colors.dart';
import '../../providers/providers.dart';
import 'shell_drawer.dart';

class MainShell extends ConsumerWidget {
  const MainShell({super.key, required this.child});

  final Widget child;

  int _indexForLocation(String location) {
    if (location.startsWith('/members')) return 1;
    if (location.startsWith('/billing')) return 2;
    if (location.startsWith('/plans') ||
        location.startsWith('/leads') ||
        location.startsWith('/classes') ||
        location.startsWith('/staff') ||
        location.startsWith('/reports') ||
        location.startsWith('/modules') ||
        location.startsWith('/settings') ||
        location.startsWith('/help') ||
        location.startsWith('/learn') ||
        location.startsWith('/attendance') ||
        location.startsWith('/report-bug')) {
      return 3;
    }
    return 0;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final location = GoRouterState.of(context).uri.toString();
    final index = _indexForLocation(location);
    final allowed = ref.watch(staffAllowedPagesProvider).valueOrNull;

    bool can(String page) {
      final session = ref.read(sessionProvider);
      if (session == null) return false;
      return canAccessPage(session, page, allowedPages: allowed);
    }

    return Scaffold(
      backgroundColor: AppColors.background,
      drawer: const ShellDrawer(),
      body: AnimatedSwitcher(
        duration: AppMotion.normal,
        switchInCurve: AppMotion.curve,
        switchOutCurve: AppMotion.reverseCurve,
        transitionBuilder: (child, animation) {
          final curved = CurvedAnimation(parent: animation, curve: AppMotion.curve);
          return FadeTransition(
            opacity: curved,
            child: SlideTransition(
              position: Tween<Offset>(begin: const Offset(0.015, 0), end: Offset.zero).animate(curved),
              child: child,
            ),
          );
        },
        child: KeyedSubtree(
          key: ValueKey<String>(location.split('?').first),
          child: child,
        ),
      ),
      bottomNavigationBar: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
          child: _FloatingNavBar(
            currentIndex: index,
            onSelect: (i) {
              switch (i) {
                case 0:
                  context.go('/');
                  break;
                case 1:
                  if (can(AppPages.members)) context.go('/members');
                  break;
                case 2:
                  if (can(AppPages.billing)) context.go('/billing');
                  break;
                case 3:
                  context.go('/settings');
                  break;
              }
            },
          ),
        ),
      ),
    );
  }
}

class _FloatingNavBar extends StatelessWidget {
  const _FloatingNavBar({required this.currentIndex, required this.onSelect});
  final int currentIndex;
  final ValueChanged<int> onSelect;

  static const _items = [
    (icon: Icons.home_rounded, label: 'Home'),
    (icon: Icons.people_alt_rounded, label: 'Members'),
    (icon: Icons.account_balance_wallet_rounded, label: 'Finance'),
    (icon: Icons.settings_rounded, label: 'Settings'),
  ];

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(32),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.08),
            blurRadius: 24,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Row(
        children: List.generate(_items.length, (i) {
          final item = _items[i];
          final active = i == currentIndex;
          return Expanded(
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                onTap: () => onSelect(i),
                borderRadius: BorderRadius.circular(24),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  curve: Curves.easeOutCubic,
                  padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
                  margin: const EdgeInsets.symmetric(horizontal: 2),
                  decoration: BoxDecoration(
                    color: active ? AppColors.primarySoft : Colors.transparent,
                    borderRadius: BorderRadius.circular(24),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        item.icon,
                        color: active ? AppColors.primary : AppColors.textMuted,
                        size: 22,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        item.label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: active ? FontWeight.w700 : FontWeight.w600,
                          color: active ? AppColors.primary : AppColors.textMuted,
                          height: 1.1,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        }),
      ),
    );
  }
}
