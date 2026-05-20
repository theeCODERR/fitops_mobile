import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/app_session.dart';
import '../models/gym_checkin.dart';
import '../models/gym_class.dart';
import '../models/gym_invoice.dart';
import '../models/gym_lead.dart';
import '../models/gym_member.dart';
import '../models/gym_plan.dart';
import '../models/gym_profile.dart';
import '../models/gym_staff.dart';
import '../repositories/checkins_repository.dart';
import '../repositories/classes_repository.dart';
import '../repositories/gym_repository.dart';
import '../repositories/invoices_repository.dart';
import '../repositories/leads_repository.dart';
import '../repositories/members_repository.dart';
import '../repositories/plans_repository.dart';
import '../repositories/sales_repository.dart';
import '../repositories/staff_repository.dart';
import '../services/analytics_service.dart';
import '../services/auth_service.dart';
import '../services/member_portal_service.dart';

final authServiceProvider = Provider<AuthService>((ref) => AuthService());
final gymRepositoryProvider = Provider<GymRepository>((ref) => GymRepository());
final membersRepositoryProvider = Provider<MembersRepository>((ref) => MembersRepository());
final checkinsRepositoryProvider = Provider<CheckinsRepository>((ref) => CheckinsRepository());
final invoicesRepositoryProvider = Provider<InvoicesRepository>((ref) => InvoicesRepository());
final plansRepositoryProvider = Provider<PlansRepository>((ref) => PlansRepository());
final leadsRepositoryProvider = Provider<LeadsRepository>((ref) => LeadsRepository());
final classesRepositoryProvider = Provider<ClassesRepository>((ref) => ClassesRepository());
final staffRepositoryProvider = Provider<StaffRepository>((ref) => StaffRepository());
final salesRepositoryProvider = Provider<SalesRepository>((ref) => SalesRepository());
final analyticsServiceProvider = Provider<AnalyticsService>((ref) => AnalyticsService());
final memberPortalServiceProvider = Provider<MemberPortalService>((ref) => MemberPortalService());

final memberCheckinsProvider =
    StreamProvider.family<List<GymCheckIn>, ({String gymUid, String memberId})>((ref, args) {
  return ref.watch(checkinsRepositoryProvider).watchMemberCheckins(args.gymUid, args.memberId);
});

final authControllerProvider =
    StateNotifierProvider<AuthController, AsyncValue<AppSession?>>((ref) {
  return AuthController(ref.watch(authServiceProvider));
});

class AuthController extends StateNotifier<AsyncValue<AppSession?>> {
  AuthController(this._auth) : super(const AsyncValue.loading()) {
    _init();
  }

  final AuthService _auth;

  Future<void> _init() async {
    final user = _auth.currentUser;
    if (user == null) {
      state = const AsyncValue.data(null);
      return;
    }
    final persisted = await _auth.loadPersistedSession();
    state = AsyncValue.data(persisted);
  }

  Future<void> signInStaff({
    required String email,
    required String password,
    String? gymId,
    StaffRole? role,
  }) async {
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(() async {
      return _auth.signInStaffOrOwner(
        email: email,
        password: password,
        gymId: gymId,
        explicitRole: role,
      );
    });
  }

  Future<void> signInMember({required String phone, required String password}) async {
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(() async {
      return _auth.signInMember(phone: phone, password: password);
    });
  }

  Future<void> signOut() async {
    await _auth.signOut();
    state = const AsyncValue.data(null);
  }
}

final sessionProvider = Provider<AppSession?>((ref) {
  return ref.watch(authControllerProvider).valueOrNull;
});

final gymProfileProvider = StreamProvider.family<GymProfile?, String>((ref, gymUid) {
  return ref.watch(gymRepositoryProvider).watchGymProfile(gymUid);
});

final membersProvider = StreamProvider.family<List<GymMember>, String>((ref, gymUid) {
  return ref.watch(membersRepositoryProvider).watchMembers(gymUid);
});

final checkinsProvider = StreamProvider.family<List<GymCheckIn>, String>((ref, gymUid) {
  return ref.watch(checkinsRepositoryProvider).watchRecent(gymUid);
});

final gymInvoicesProvider = StreamProvider.family<List<GymInvoice>, String>((ref, gymUid) {
  return ref.watch(invoicesRepositoryProvider).watchGymInvoices(gymUid);
});

final posSalesProvider = StreamProvider.family<List<SaleRow>, String>((ref, gymUid) {
  return ref.watch(salesRepositoryProvider).watchPosSales(gymUid);
});

final cafeSalesProvider = StreamProvider.family<List<SaleRow>, String>((ref, gymUid) {
  return ref.watch(salesRepositoryProvider).watchCafeSales(gymUid);
});

final plansProvider = StreamProvider.family<List<GymPlan>, String>((ref, gymUid) {
  return ref.watch(plansRepositoryProvider).watchPlans(gymUid);
});

final leadsProvider = StreamProvider.family<List<GymLead>, String>((ref, gymUid) {
  return ref.watch(leadsRepositoryProvider).watchLeads(gymUid);
});

final classesProvider = StreamProvider.family<List<GymClass>, String>((ref, gymUid) {
  return ref.watch(classesRepositoryProvider).watchClasses(gymUid);
});

final staffListProvider = StreamProvider.family<List<GymStaff>, String>((ref, gymUid) {
  return ref.watch(staffRepositoryProvider).watchStaff(gymUid);
});

final memberInvoicesProvider =
    StreamProvider.family<List<GymInvoice>, ({String gymUid, String memberId})>((ref, args) {
  return ref.watch(invoicesRepositoryProvider).watchMemberInvoices(args.gymUid, args.memberId);
});

final staffAllowedPagesProvider = FutureProvider<List<String>?>((ref) async {
  final session = ref.watch(sessionProvider);
  if (session == null || session.isMember || session.isOwner) return null;
  final staffId = session.staffId;
  if (staffId == null) return [];
  final list = await ref.watch(staffListProvider(session.gymUid).future);
  for (final s in list) {
    if (s.id == staffId) return s.allowedPages;
  }
  return [];
});

final dashboardSummaryProvider = Provider.family<DashboardSummary?, String>((ref, gymUid) {
  final members = ref.watch(membersProvider(gymUid)).valueOrNull;
  final invoices = ref.watch(gymInvoicesProvider(gymUid)).valueOrNull;
  final pos = ref.watch(posSalesProvider(gymUid)).valueOrNull;
  final cafe = ref.watch(cafeSalesProvider(gymUid)).valueOrNull;
  final checkins = ref.watch(checkinsProvider(gymUid)).valueOrNull;
  if (members == null || invoices == null || pos == null || cafe == null || checkins == null) {
    return null;
  }
  final today = CheckinsRepository().countToday(checkins);
  return ref.watch(analyticsServiceProvider).computeSummary(
        members: members,
        invoices: invoices,
        posSales: pos,
        cafeSales: cafe,
        todaysCheckins: today,
      );
});

final revenueTrendProvider = Provider.family<List<({String date, double amount})>?, String>((ref, gymUid) {
  final members = ref.watch(membersProvider(gymUid)).valueOrNull;
  final invoices = ref.watch(gymInvoicesProvider(gymUid)).valueOrNull;
  final pos = ref.watch(posSalesProvider(gymUid)).valueOrNull;
  final cafe = ref.watch(cafeSalesProvider(gymUid)).valueOrNull;
  if (members == null || invoices == null || pos == null || cafe == null) return null;
  return ref.watch(analyticsServiceProvider).revenueTrend30Days(
        invoices: invoices,
        members: members,
        posSales: pos,
        cafeSales: cafe,
      );
});
