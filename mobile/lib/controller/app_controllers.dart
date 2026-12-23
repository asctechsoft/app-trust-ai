import 'package:get/get.dart';
import 'package:sqflite/sqflite.dart';

import '../repository/account_repository.dart';
import '../repository/case_repository.dart';
import '../repository/place_repository.dart';
import '../repository/plan_repository.dart';
import '../repository/qr_repository.dart';
import '../repository/review_repository.dart';
import 'explore_controller.dart';
import 'review_controller.dart';
import 'session_controller.dart';
import 'trust_controller.dart';

/// Đăng ký DI theo thứ tự phụ thuộc: repository -> session -> controller.
Future<void> registerDependencies(Database db) async {
  final accounts = Get.put(AccountRepository(db), permanent: true);
  final places = Get.put(PlaceRepository(db), permanent: true);
  final reviews = Get.put(ReviewRepository(db), permanent: true);
  final qr = Get.put(QrRepository(db), permanent: true);
  final cases = Get.put(CaseRepository(db), permanent: true);
  final plans = Get.put(PlanRepository(db), permanent: true);
  final session = Get.put(SessionController(accounts), permanent: true);
  await session.restore();
  final explore = Get.put(ExploreController(places, session), permanent: true);
  Get.put(ReviewController(reviews, session, explore), permanent: true);
  Get.put(TrustController(accounts, places, cases, plans, qr, session, explore), permanent: true);
  await reloadAll();
}

/// Nạp lại mọi dữ liệu khi đổi tài khoản / vai trò.
Future<void> reloadAll() async {
  await Get.find<ExploreController>().load();
  await Get.find<ReviewController>().load();
  await Get.find<TrustController>().load();
}
