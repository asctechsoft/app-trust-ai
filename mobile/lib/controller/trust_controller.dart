import 'package:get/get.dart';

import '../models/data_models/models.dart';
import '../repository/account_repository.dart';
import '../repository/case_repository.dart';
import '../repository/place_repository.dart';
import '../repository/plan_repository.dart';
import '../repository/qr_repository.dart';
import '../services/application/rules.dart';
import '../utils/analytics.dart';
import 'explore_controller.dart';
import 'session_controller.dart';

/// Vụ việc, eKYC, KYB, QR, gói dịch vụ, vận hành.
class TrustController extends GetxController {
  TrustController(this.accounts, this.placesRepo, this.casesRepo, this.plansRepo, this.qr, this.session, this.explore);
  final AccountRepository accounts;
  final PlaceRepository placesRepo;
  final CaseRepository casesRepo;
  final PlanRepository plansRepo;
  final QrRepository qr;
  final SessionController session;
  final ExploreController explore;

  final RxList<CaseTicket> cases = <CaseTicket>[].obs;
  final RxList<AppUser> pendingKyc = <AppUser>[].obs;
  final RxList<int> pendingKyb = <int>[].obs;
  final RxList<Map<String, Object?>> logs = <Map<String, Object?>>[].obs;
  final RxMap<String, Object?> kyb = <String, Object?>{}.obs;
  final RxString plan = 'free'.obs;
  final Rxn<DateTime> planExpires = Rxn<DateTime>();
  final RxBool planRenews = false.obs;
  final RxString lastQr = ''.obs;

  Future<void> load() async {
    final a = session.actor;
    cases.assignAll(await casesRepo.list(a));
    final (code, exp, renews) = await plansRepo.current(a);
    planRenews.value = renews;
    plan.value = code;
    planExpires.value = exp;
    if (a.role == Role.admin) {
      pendingKyc.assignAll(await accounts.pendingKyc());
      pendingKyb.assignAll(await placesRepo.pendingKyb());
      logs.assignAll(await accounts.logs(a));
    } else {
      pendingKyc.clear();
      pendingKyb.clear();
      logs.clear();
    }
    if (a.placeId != null) kyb.assignAll(await placesRepo.kyb(a.placeId!));
  }

  Future<void> _run(Future<void> Function() f) async {
    await f();
    await session.reloadUser();
    await explore.load();
    await load();
  }

  Future<void> report({required int placeId, required String reason, required String description, required String wish, required String evidence, int? reviewId}) =>
      _run(() async {
        await casesRepo.create(session.actor, placeId: placeId, reason: reason, description: description, wish: wish, evidence: evidence, reviewId: reviewId);
        Analytics.reportSent();
      });

  Future<void> transit(int caseId, CaseStatus to, String note) => _run(() => casesRepo.transit(session.actor, caseId, to, note));
  Future<void> submitKyc(bool agreed) => _run(() => accounts.submitKyc(session.actor, agreed: agreed));
  Future<void> withdrawKyc() => _run(() => accounts.withdrawKyc(session.actor));
  Future<void> decideKyc(int userId, String decision, String reason) =>
      _run(() => accounts.decideKyc(session.actor, userId, decision, reason));
  Future<void> submitKyb(String data, {required bool representative, required bool document}) => _run(() =>
      placesRepo.submitKyb(session.actor, session.actor.placeId!, data, hasRepresentative: representative, hasDocument: document));
  Future<void> decideKyb(int placeId, String decision, String reason) =>
      _run(() => placesRepo.decideKyb(session.actor, placeId, decision, reason));
  Future<void> updatePrice(String item, int price, String unit) =>
      _run(() => placesRepo.updatePrice(session.actor, session.actor.placeId!, item, price, unit, DateTime.now()));
  Future<void> addCategory(String name, String criterion, String unit) =>
      _run(() => placesRepo.addCategory(session.actor, name, criterion, unit));
  Future<void> createQr(int amount) => _run(() async => lastQr.value = await qr.create(session.actor, amount));

  Future<int> createOrder(Plan p) => plansRepo.createOrder(session.actor, p);
  Future<void> cancelOrder(int id) => plansRepo.cancelOrder(id);
  Future<void> confirmOrder(int id) => _run(() => plansRepo.applyPaymentEvent('demo-$id', id, success: true));
  Future<void> stopRenewal() => _run(() => plansRepo.stopRenewal(session.actor));
}
