// Ma trận QA: 41 màn x 3 cấu hình, không exception, không tràn.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:trustai/controller/app_controllers.dart';
import 'package:trustai/controller/review_controller.dart';
import 'package:trustai/controller/session_controller.dart';
import 'package:trustai/services/application/rules.dart';
import 'package:trustai/values/route_name.dart';

import 'harness.dart';

const member = [
  RouteName.intro, RouteName.welcome, RouteName.phone, RouteName.otp, RouteName.login, RouteName.location,
  RouteName.home, RouteName.map, RouteName.filter, RouteName.add, RouteName.detail, RouteName.route,
  RouteName.post, RouteName.mine, RouteName.feed, RouteName.comment, RouteName.saved, RouteName.later, RouteName.alerts,
  RouteName.me, RouteName.kyc, RouteName.face, RouteName.privacy,
  RouteName.scan, RouteName.product, RouteName.score, RouteName.ai, RouteName.report, RouteName.cases, RouteName.plans, RouteName.pay,
];
const owner = [RouteName.biz, RouteName.kyb, RouteName.edit, RouteName.manage, RouteName.qr];
const admin = [RouteName.admin, RouteName.category, RouteName.mod, RouteName.logs];

void main() {
  setUpAll(loadFonts);

  test('đủ 41 mã màn hình (kể cả splash)', () {
    expect({RouteName.splash, ...member, ...owner, ...admin}.length, 41);
  });

  for (final (name, size, scale) in [
    ('390x844', const Size(390, 844), 1.0),
    ('360x640 chữ 1.3x', const Size(360, 640), 1.3),
    ('430x932 chữ 0.9x', const Size(430, 932), .9),
  ]) {
    testWidgets('ma trận $name', (t) async {
      final failures = <String>[];
      await boot(t, size: size, textScale: scale, initial: RouteName.home, prefs: {'user_id': 1});
      final old = FlutterError.onError;
      var route = RouteName.home;
      FlutterError.onError = (d) => failures.add('$route: ${d.exceptionAsString().split('\n').first}');

      Future<void> visit(String r) async {
        route = r;
        final args = switch (r) {
          RouteName.comment => Get.find<ReviewController>().feed.first,
          RouteName.pay => (1, 'Premium'),
          _ => null,
        };
        Get.offAllNamed(r, arguments: args);
        await t.settle();
        final list = find.byType(Scrollable);
        if (list.evaluate().isNotEmpty) {
          for (var i = 0; i < 5; i++) {
            await t.drag(list.first, const Offset(0, -500), warnIfMissed: false);
            await t.pump();
          }
        }
        await t.settle();
      }

      for (final r in member) {
        await visit(r);
      }
      for (final (role, routes) in [(Role.owner, owner), (Role.admin, admin)]) {
        Get.find<SessionController>().enterDemoRole(role);
        await t.runAsync(reloadAll);
        for (final r in routes) {
          await visit(r);
        }
      }
      FlutterError.onError = old;
      expect(failures.toSet().toList(), isEmpty);
    });
  }
}
