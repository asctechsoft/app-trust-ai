import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:trustai/controller/explore_controller.dart';
import 'package:trustai/controller/session_controller.dart';
import 'package:trustai/controller/trust_controller.dart';
import 'package:trustai/repository/common.dart';
import 'package:trustai/services/application/rules.dart';
import 'package:trustai/values/route_name.dart';

import 'harness.dart';

Finder field(int i) => find.byType(TextField).at(i);

Future<void> login(WidgetTester t) async {
  await t.tapText('login_by_phone', last: true);
  await t.tapText('get_otp');
  await t.tapText('ok_action');
  await t.tapText('confirm_action');
}

void main() {
  setUpAll(loadFonts);

  testWidgets('Luồng 1: splash -> giới thiệu -> đăng nhập OTP -> vị trí -> trang chủ', (t) async {
    await boot(t);
    t.see('splash_tagline');
    await t.pump(const Duration(milliseconds: 2200));
    await t.settle();
    expect(Get.currentRoute, RouteName.intro);
    await t.tapText('continue_action');
    await t.tapText('continue_action');
    await t.tapText('start_action');
    expect(Get.currentRoute, RouteName.welcome);
    await login(t);
    expect(Get.currentRoute, RouteName.location);
    await t.tapText('use_demo_location');
    expect(Get.currentRoute, RouteName.home);
    t.see('nearest_title');
    expect(Get.find<SessionController>().user.value!.name, 'Minh Anh');
  });

  testWidgets('TC-02 + TC-03A: chạm splash một lần, bỏ qua, khách vẫn tìm được và xem bản đồ', (t) async {
    await boot(t);
    await t.tap(find.text('splash_tap'.tr));
    await t.pump(const Duration(milliseconds: 2200));
    await t.settle();
    expect(Get.currentRoute, RouteName.intro);
    await t.tapText('skip_action');
    await t.tapText('continue_guest');
    await t.tapText('choose_tay_mo');
    await t.type(find.byKey(const Key('homeSearch')), 'phở');
    await t.tapText('search_action');
    expect(Get.currentRoute, RouteName.map);
    t.see('Bếp Nhà Mộc');
    t.see('map_illustration');
  });

  testWidgets('Luồng 2: lọc 400 m, chi tiết, lưu, bộ sưu tập, chỉ đường, điểm, trợ lý', (t) async {
    await boot(t, initial: RouteName.map, prefs: {'user_id': 1});
    await t.tapKey('pin2');
    await t.tapText('☷ ${'filter_title'.tr}');
    await t.type(field(0), '400');
    await t.tapText('apply_action');
    expect(find.byKey(const Key('pin1')), findsNothing);
    t.see('no_result');
    await t.tapText('reset_action');
    expect(find.byKey(const Key('pin1')), findsOneWidget);
    await t.tapText('Bếp Nhà Mộc', last: true);
    expect(Get.currentRoute, RouteName.detail);
    t.see('tag_owner_verified');
    await t.tapText('♡ ${'save_place'.tr}');
    t.see('saved_label');
    await t.tapText('directions');
    t.see('route_note');
    await t.back();
    await t.tapText('how_scored');
    t.see('score_part_0');
    await t.back();
    await t.tapText('compare_action');
    await t.type(field(0), '50');
    await t.tapText('suggest_action');
    expect(find.text('Gara An Phát'), findsNothing, reason: 'TC-11A');
    await t.go(RouteName.saved);
    t.see('Bếp Nhà Mộc');
    await t.type(field(0), 'Quán ruột');
    await t.tapText('rename_action');
    expect(Get.find<ExploreController>().collectionName, 'Quán ruột');
    await t.tapText('unsave_action');
    t.see('saved_empty');
  });

  testWidgets('Luồng 3: khách đăng bài -> đăng nhập -> quay lại -> đăng -> bảng tin -> hữu ích, phản hồi, sửa', (t) async {
    await boot(t, initial: RouteName.home);
    await t.tapKey('nav/post');
    t.see('post_need_login');
    await t.tapText('login_action');
    await login(t);
    expect(Get.currentRoute, RouteName.post);
    await t.type(find.byKey(const Key('body')), 'Nước dùng ngon');
    await t.tapText('post_action');
    expect(Get.currentRoute, RouteName.feed);
    t.see('Nước dùng ngon');
    await t.tapText('♡ 0');
    t.see('♥ 1');
    await t.tapText('reply_action');
    await t.type(field(0), 'Cảm ơn bạn');
    await t.tapText('send_action');
    t.see('Cảm ơn bạn');
    await t.go(RouteName.mine);
    await t.tapText('edit_review');
    await t.type(field(0), 'Ăn lại vẫn ngon');
    await t.tapText('update_action');
    t.see('Ăn lại vẫn ngon');
    t.see('v2');
  });

  testWidgets('Luồng 4: chủ tạo QR -> khách quét đăng bài -> nhãn giao dịch; mã dùng lại bị từ chối', (t) async {
    await boot(t, initial: RouteName.me, prefs: {'user_id': 1});
    await t.tapText('menu_biz');
    expect(Get.currentRoute, RouteName.biz);
    await t.tapText('create_tx_qr');
    await t.tapText('create_code');
    final code = RegExp(r'\d{6}').firstMatch(t.widget<SelectableText>(find.byKey(const Key('qrCode'))).data!)!.group(0)!;
    await t.tapText('act_as_customer');
    expect(Get.currentRoute, RouteName.post);
    await t.type(find.byKey(const Key('body')), 'Bưởi ngon');
    await t.tapText('post_action');
    t.see('proof_transaction');
    await t.go(RouteName.scan);
    await t.type(field(0), code);
    await t.tapText('check_action');
    t.see('err_qr_used');
    await t.type(field(0), 'http://la.example');
    await t.tapText('check_action');
    t.see('scan_type_link');
    await t.tapText('scan_barcode');
    t.see('product_note');
  });

  testWidgets('Luồng 5: phản ánh -> kiểm duyệt chuyển -> chủ đề xuất -> khách xác nhận', (t) async {
    await boot(t, initial: RouteName.me, prefs: {'user_id': 1});
    await t.go(RouteName.report, args: 2);
    await t.type(find.byKey(const Key('reportBody')), 'Thiếu một quả');
    await t.tapText('send_report');
    expect(Get.currentRoute, RouteName.cases);
    t.see('case_pendingCheck');
    await t.go(RouteName.me);
    await t.tapText('menu_admin');
    await t.tapText('handle_disputes');
    await t.tapText('forward_to_place');
    t.see('case_waitingReply');
    await t.back();
    await t.tapText('leave_demo_role');
    await t.tapText('menu_biz');
    await t.tapText('menu_customer_cases');
    await t.type(field(0), 'Giao bù 1 quả');
    await t.tapText('send_to_customer');
    t.see('case_waitingConfirm');
    await t.back();
    await t.tapText('leave_demo_role');
    await t.tapText('menu_cases');
    await t.tapText('mark_resolved');
    t.see('case_resolved');
  });

  testWidgets('Luồng 6: eKYC và KYB nộp, kiểm duyệt duyệt, ẩn bài, thêm ngành, nhật ký', (t) async {
    await boot(t, initial: RouteName.me, prefs: {'user_id': 1});
    await t.tapText('verify_ekyc');
    await t.tapText('kyc_agree');
    await t.tapText('continue_action');
    await t.tapText('face_check');
    t.see('kyc_status_pending');
    await t.go(RouteName.me);
    await t.tapText('menu_biz');
    await t.tapText('menu_kyb');
    await t.tapText('kyb_attach');
    await t.tapText('kyb_confirm_rep');
    await t.tapText('submit_profile');
    t.see('kyb_status_pending');
    await t.back();
    await t.tapText('leave_demo_role');
    await t.tapText('menu_admin');
    await t.tapText('approve_action');
    await t.tapText('approve_action');
    t.see('kyc_status_approved');
    t.see('kyb_status_approved');
    await t.tapText('menu_moderation');
    await t.tapText('hide_action');
    await t.type(find.byType(TextField).last, 'Cần rà soát');
    await t.tapText('ok_action');
    t.see('restore_action');
    await t.back();
    await t.tapText('menu_category');
    await t.type(field(0), 'Sửa điện lạnh');
    await t.type(field(1), 'Độ bền sau sửa');
    await t.tapText('add_category');
    t.see('Sửa điện lạnh');
    await t.back();
    await t.tapText('menu_logs');
    t.see('log_hide_review');
    t.see('log_kyb_approved');
    t.see('log_kyc_approved');
    await t.back();
    await t.tapText('leave_demo_role');
    t.see('kyc_status_approved');
  });

  testWidgets('Luồng 7: mua gói Premium, huỷ đơn giữ gói cũ, đăng xuất', (t) async {
    await boot(t, initial: RouteName.me, prefs: {'user_id': 1});
    await t.tapText('menu_plan'.trParams({'args1': 'Free'}));
    await t.tapText('view_order');
    await t.tapText('cancel_action');
    expect(Get.find<TrustController>().plan.value, 'free');
    await t.tapText('view_order');
    await t.tapText('confirm_action');
    expect(Get.currentRoute, RouteName.me);
    t.see('menu_plan'.trParams({'args1': 'Premium'}));
    await t.tapText('logout_action');
    expect(Get.currentRoute, RouteName.welcome);
    expect(Get.find<SessionController>().loggedIn, isFalse);
    expect(Get.find<TrustController>().plan.value, 'free');
  });

  testWidgets('Luồng 8: thêm cơ sở có gợi ý trùng; bán online không có chỉ đường (TC-05)', (t) async {
    await boot(t, initial: RouteName.map, prefs: {'user_id': 1});
    await t.tapText('＋ ${'add_place'.tr}');
    await t.type(find.byKey(const Key('newName')), 'Bếp Nhà Mộc');
    t.see('similar_title');
    await t.type(find.byKey(const Key('newName')), 'Mứt Nhà Làm');
    expect(find.text('similar_title'.tr), findsNothing);
    await t.tapText('online_only');
    await t.type(field(2), 'Mứt dâu');
    await t.tapText('add_place', last: true);
    expect(Get.currentRoute, RouteName.detail);
    t.see('online_only_note');
    expect(find.text('directions'.tr), findsNothing);
    t.see('place_new');
  });

  testWidgets('TC-01A: khách mở thẳng màn quản trị bị từ chối', (t) async {
    await boot(t, initial: RouteName.home);
    for (final route in [RouteName.admin, RouteName.mod, RouteName.logs, RouteName.category, RouteName.biz, RouteName.qr]) {
      await t.go(route);
      t.see('no_access_title');
    }
  });

  testWidgets('Số mới phải tạo hồ sơ và đồng ý điều khoản', (t) async {
    await boot(t, initial: RouteName.phone);
    await t.type(field(0), '0987654321');
    await t.tapText('get_otp');
    await t.tapText('ok_action');
    await t.tapText('confirm_action');
    t.see('terms_title');
    await t.type(field(0), 'Bảo');
    await t.tapText('terms_agree');
    await t.tapText('confirm_action');
    expect(Get.find<SessionController>().user.value!.name, 'Bảo');
  });

  testWidgets('Back khỏi công cụ chủ cơ sở / quản trị trả lại vai khách hàng', (t) async {
    await boot(t, initial: RouteName.me, prefs: {'user_id': 1});
    for (final menu in ['menu_biz', 'menu_admin']) {
      await t.tapText(menu);
      await t.tapText('‹');
      await t.pump(const Duration(milliseconds: 500));
      await t.settle();
      expect(Get.currentRoute, RouteName.me);
      expect(Get.find<SessionController>().role.value, Role.member);
    }
  });

  testWidgets('Chủ cơ sở mua gói rồi dừng gia hạn vẫn còn quyền', (t) async {
    await boot(t, initial: RouteName.me, prefs: {'user_id': 1});
    await t.tapText('menu_biz');
    await t.tapText('menu_plan'.trParams({'args1': 'Free'}));
    await t.tapText('view_order');
    await t.tapText('confirm_action');
    expect(Get.currentRoute, RouteName.biz);
    t.see('menu_plan'.trParams({'args1': 'Starter'}));
    expect(Get.find<SessionController>().role.value, Role.owner);
    await t.tapText('menu_plan'.trParams({'args1': 'Starter'}));
    await t.tapText('cancel_plan');
    expect(Get.find<TrustController>().plan.value, 'starter');
    expect(Get.find<TrustController>().planRenews.value, isFalse);
  });

  testWidgets('Trust ID TM-1001 mở đúng Cùi Bưởi; khách quét QR rồi đăng nhập không mất mã', (t) async {
    await boot(t, initial: RouteName.scan);
    await t.tapText('Trust ID TM-1001');
    t.see('Cùi Bưởi Nhà Nông');
    await t.back();
    late String code;
    await t.runAsync(() async {
      code = await Get.find<TrustController>().qr.create(
          const Actor(userId: -1, role: Role.owner, name: 'c', placeId: 2), 5000);
    });
    await t.type(field(0), code);
    await t.tapText('check_action');
    await t.tapText('confirm_tx');
    await login(t);
    expect(Get.currentRoute, RouteName.post);
    expect(find.widgetWithText(TextField, code), findsOneWidget);
  });

  testWidgets('Phản ánh một bài ghi kèm mã bài; +84 và 0 là cùng tài khoản', (t) async {
    await boot(t, initial: RouteName.feed, prefs: {'user_id': 1});
    await t.tapText('report_action');
    await t.type(find.byKey(const Key('reportBody')), 'Sai sự thật');
    await t.tapText('send_report');
    t.see('case_post_ref'.trParams({'args1': '2'}));
    final s = Get.find<SessionController>();
    for (final input in ['0900000128', '900000128', '+84900000128']) {
      s.requestOtp(input);
      expect(s.phone, '0900000128');
    }
  });

  testWidgets('Khách lưu cơ sở -> đăng nhập -> quay lại đúng cơ sở, nút ‹ về trang chủ', (t) async {
    await boot(t, initial: RouteName.home);
    await t.tapText('Bếp Nhà Mộc');
    await t.tapText('♡ ${'save_place'.tr}');
    await login(t);
    expect(Get.currentRoute, RouteName.detail);
    await t.tapText('‹');
    expect(Get.currentRoute, RouteName.home);
  });
}

