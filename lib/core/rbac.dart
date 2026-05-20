import '../models/app_session.dart';

/// Page keys aligned with web `allowedPages`.
abstract final class AppPages {
  static const dashboard = 'dashboard';
  static const members = 'members';
  static const plans = 'plans';
  static const billing = 'billing';
  static const attendance = 'attendance';
  static const leads = 'leads';
  static const classes = 'classes';
  static const staff = 'staff';
  static const reports = 'reports';
  static const extensions = 'extensions';
  static const settings = 'settings';
  static const help = 'help';
  static const learn = 'learn';
}

bool canAccessPage(AppSession session, String page, {List<String>? allowedPages}) {
  if (session.role == StaffRole.owner) return true;
  if (allowedPages == null || allowedPages.isEmpty) return true;
  return allowedPages.contains(page);
}

String routeForPage(String page) {
  switch (page) {
    case AppPages.dashboard:
      return '/';
    case AppPages.members:
      return '/members';
    case AppPages.plans:
      return '/plans';
    case AppPages.billing:
      return '/billing';
    case AppPages.attendance:
      return '/attendance';
    case AppPages.leads:
      return '/leads';
    case AppPages.classes:
      return '/classes';
    case AppPages.staff:
      return '/staff';
    case AppPages.reports:
      return '/reports';
    case AppPages.extensions:
      return '/modules';
    case AppPages.settings:
      return '/settings';
    case AppPages.help:
      return '/help';
    case AppPages.learn:
      return '/learn';
    default:
      return '/';
  }
}
