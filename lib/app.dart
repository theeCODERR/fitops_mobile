import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'core/navigation/page_transitions.dart';
import 'core/theme/app_theme.dart';
import 'features/attendance/attendance_screen.dart';
import 'features/attendance/qr_scan_screen.dart';
import 'features/auth/login_screen.dart';
import 'features/auth/member_login_screen.dart';
import 'features/billing/billing_screen.dart';
import 'features/billing/invoice_detail_screen.dart';
import 'features/bug/report_bug_screen.dart';
import 'features/classes/classes_screen.dart';
import 'features/dashboard/dashboard_screen.dart';
import 'features/help/help_screen.dart';
import 'features/leads/leads_screen.dart';
import 'features/learn/learn_screen.dart';
import 'features/members/add_member_screen.dart';
import 'features/members/member_detail_screen.dart';
import 'features/members/member_portal_screen.dart';
import 'features/members/members_screen.dart';
import 'features/modules/modules_screen.dart';
import 'features/plans/plans_screen.dart';
import 'features/reports/reports_screen.dart';
import 'features/settings/settings_screen.dart';
import 'features/shell/main_shell.dart';
import 'features/staff/staff_screen.dart';
import 'providers/providers.dart';

class FitOpsApp extends ConsumerWidget {
  const FitOpsApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final auth = ref.watch(authControllerProvider);

    return MaterialApp.router(
      title: 'FitOps',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      routerConfig: ref.watch(routerProvider),
      builder: (context, child) {
        if (auth.isLoading && child != null) {
          return Stack(
            children: [
              child,
              const ColoredBox(
                color: Color(0xCCEDEAFE),
                child: Center(child: CircularProgressIndicator()),
              ),
            ],
          );
        }
        return child ?? const SizedBox.shrink();
      },
    );
  }
}

final routerProvider = Provider<GoRouter>((ref) {
  final auth = ref.watch(authControllerProvider);

  return GoRouter(
    initialLocation: '/login',
    refreshListenable: _RouterRefresh(ref),
    redirect: (context, state) {
      final session = auth.valueOrNull;
      final loc = state.matchedLocation;
      final isAuthRoute = loc == '/login' || loc == '/member-login';

      if (auth.isLoading) return null;
      if (session == null) return isAuthRoute ? null : '/login';

      if (session.isMember) {
        if (isAuthRoute) return '/member';
        if (!loc.startsWith('/member')) return '/member';
        return null;
      }

      if (isAuthRoute) return '/';
      return null;
    },
    routes: [
      GoRoute(
        path: '/login',
        pageBuilder: (c, s) => AppTransitions.fadeSlide(state: s, child: const LoginScreen()),
      ),
      GoRoute(
        path: '/member-login',
        pageBuilder: (c, s) => AppTransitions.fadeSlide(state: s, child: const MemberLoginScreen()),
      ),
      GoRoute(
        path: '/member',
        pageBuilder: (c, s) => AppTransitions.fadeSlide(state: s, child: const MemberPortalScreen()),
      ),
      GoRoute(
        path: '/member/scan',
        pageBuilder: (c, s) => AppTransitions.slideUp(state: s, child: const QrScanScreen()),
      ),
      ShellRoute(
        builder: (_, __, child) => MainShell(child: child),
        routes: [
          GoRoute(
            path: '/',
            pageBuilder: (c, s) => AppTransitions.fadeSlide(state: s, child: const DashboardScreen()),
          ),
          GoRoute(
            path: '/more',
            redirect: (context, state) => '/settings',
          ),
          GoRoute(
            path: '/members',
            pageBuilder: (c, s) => AppTransitions.fadeSlide(state: s, child: const MembersScreen()),
          ),
          GoRoute(
            path: '/members/add',
            pageBuilder: (c, s) => AppTransitions.slideUp(state: s, child: const AddMemberScreen()),
          ),
          GoRoute(
            path: '/members/:id/edit',
            pageBuilder: (c, s) => AppTransitions.slideUp(
              state: s,
              child: AddMemberScreen(memberId: s.pathParameters['id']!),
            ),
          ),
          GoRoute(
            path: '/members/:id',
            pageBuilder: (c, s) => AppTransitions.slideFromRight(
              state: s,
              child: MemberDetailScreen(memberId: s.pathParameters['id']!),
            ),
          ),
          GoRoute(
            path: '/billing',
            pageBuilder: (c, s) => AppTransitions.fadeSlide(state: s, child: const BillingScreen()),
          ),
          GoRoute(
            path: '/billing/:memberId/:invoiceId',
            pageBuilder: (c, s) => AppTransitions.slideFromRight(
              state: s,
              child: InvoiceDetailScreen(
                memberId: s.pathParameters['memberId']!,
                invoiceId: s.pathParameters['invoiceId']!,
              ),
            ),
          ),
          GoRoute(
            path: '/plans',
            pageBuilder: (c, s) => AppTransitions.fadeSlide(state: s, child: const PlansScreen()),
          ),
          GoRoute(
            path: '/attendance',
            pageBuilder: (c, s) => AppTransitions.fadeSlide(state: s, child: const AttendanceScreen()),
          ),
          GoRoute(
            path: '/attendance/scan',
            pageBuilder: (c, s) => AppTransitions.slideUp(state: s, child: const QrScanScreen()),
          ),
          GoRoute(
            path: '/leads',
            pageBuilder: (c, s) => AppTransitions.fadeSlide(state: s, child: const LeadsScreen()),
          ),
          GoRoute(
            path: '/classes',
            pageBuilder: (c, s) => AppTransitions.fadeSlide(state: s, child: const ClassesScreen()),
          ),
          GoRoute(
            path: '/staff',
            pageBuilder: (c, s) => AppTransitions.fadeSlide(state: s, child: const StaffScreen()),
          ),
          GoRoute(
            path: '/reports',
            pageBuilder: (c, s) => AppTransitions.fadeSlide(state: s, child: const ReportsScreen()),
          ),
          GoRoute(
            path: '/modules',
            pageBuilder: (c, s) => AppTransitions.fadeSlide(state: s, child: const ModulesScreen()),
          ),
          GoRoute(
            path: '/settings',
            pageBuilder: (c, s) => AppTransitions.fadeSlide(state: s, child: const SettingsScreen()),
          ),
          GoRoute(
            path: '/help',
            pageBuilder: (c, s) => AppTransitions.fadeSlide(state: s, child: const HelpScreen()),
          ),
          GoRoute(
            path: '/learn',
            pageBuilder: (c, s) => AppTransitions.fadeSlide(state: s, child: const LearnScreen()),
          ),
          GoRoute(
            path: '/report-bug',
            pageBuilder: (c, s) => AppTransitions.slideUp(state: s, child: const ReportBugScreen()),
          ),
        ],
      ),
    ],
  );
});

class _RouterRefresh extends ChangeNotifier {
  _RouterRefresh(this.ref) {
    ref.listen(authControllerProvider, (_, __) => notifyListeners());
  }
  final Ref ref;
}
