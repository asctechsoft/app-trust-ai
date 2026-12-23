// Ca kiểm thử đặt tên theo mã TC của tài liệu nghiệp vụ.
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:trustai/models/data_models/models.dart';
import 'package:trustai/repository/account_repository.dart';
import 'package:trustai/repository/case_repository.dart';
import 'package:trustai/repository/common.dart';
import 'package:trustai/repository/place_repository.dart';
import 'package:trustai/repository/plan_repository.dart';
import 'package:trustai/repository/qr_repository.dart';
import 'package:trustai/repository/review_repository.dart';
import 'package:trustai/services/application/rules.dart';
import 'package:trustai/services/storage/database_helper.dart';
import 'package:trustai/utils/analytics.dart';

const minhAnh = Actor(userId: 1, role: Role.member, name: 'Minh Anh');
const linhChi = Actor(userId: 2, role: Role.member, name: 'Linh Chi');
const owner = Actor(userId: -1, role: Role.owner, name: 'Chủ', placeId: 2);
const admin = Actor(userId: -2, role: Role.admin, name: 'KD');

Matcher appError(String key) => throwsA(isA<AppError>().having((e) => e.key, 'key', key));

void main() {
  sqfliteFfiInit();
  late Database db;
  late PlaceRepository places;
  late ReviewRepository reviews;
  late QrRepository qr;
  late CaseRepository cases;
  late AccountRepository accounts;
  late PlanRepository plans;

  setUp(() async {
    db = await DatabaseHelper.open(factory: databaseFactoryFfiNoIsolate, path: inMemoryDatabasePath);
    places = PlaceRepository(db);
    reviews = ReviewRepository(db);
    qr = QrRepository(db, random: Random(1));
    cases = CaseRepository(db);
    accounts = AccountRepository(db);
    plans = PlanRepository(db);
  });
  tearDown(() => db.close());

  ReviewInput input({int place = 2, int s1 = 5, int s2 = 4, int s3 = 4, String proof = 'none', String code = '', bool sponsored = false, String body = 'Ngon'}) =>
      ReviewInput(placeId: place, s1: s1, s2: s2, s3: s3, body: body, proof: proof, qrCode: code, sponsored: sponsored);

  Future<Map<int, String>> names() async => {for (final c in await places.categories()) c.id: c.name};

  test('TC-01A: tài khoản thường không lấy được dữ liệu quản trị', () async {
    expect(accounts.logs(minhAnh), appError('err_no_permission'));
    expect(reviews.setHidden(minhAnh, 1, true, 'x'), appError('err_no_permission'));
    expect(() => reviews.moderationList(minhAnh), appError('err_no_permission'));
    expect(places.addCategory(minhAnh, 'A', 'B', ''), appError('err_no_permission'));
  });

  test('TC-01B: chủ chi nhánh này không sửa được chi nhánh khác', () async {
    expect(places.updatePrice(owner, 1, 'Phở', 10, 'suất', DateTime.now()), appError('err_no_permission'));
  });

  test('TC-03B: gửi lại mã làm mã cũ mất hiệu lực', () {
    var n = 0;
    var now = DateTime(2026);
    final otp = OtpSession(
        generate: () => '${111111 * ++n}', now: () => now, ttl: const Duration(minutes: 2), maxAttempts: 3, maxResend: 1);
    expect(otp.resend(), isTrue);
    expect(otp.verify('111111'), OtpResult.wrong);
    expect(otp.verify('222222'), OtpResult.ok);
    expect(otp.verify('222222'), OtpResult.expired, reason: 'không tạo phiên thứ hai');
    expect(otp.resend(), isFalse);
    final late = OtpSession(generate: () => '1', now: () => now, ttl: const Duration(minutes: 2), maxAttempts: 2, maxResend: 1);
    now = now.add(const Duration(minutes: 3));
    expect(late.verify('1'), OtpResult.expired);
  });

  test('TC-04A/B: phở, 500 m, 50k thấy Bếp Nhà Mộc; 400 m thì loại', () async {
    final all = await places.places();
    final f = const PlaceFilter(query: 'phở', radius: 500, maxPrice: 50);
    expect(f.apply(all, await names()).map((p) => p.name), ['Bếp Nhà Mộc']);
    expect(f.copyWith(radius: () => 400).apply(all, await names()), isEmpty);
    expect(const PlaceFilter(query: 'pho').apply(all, await names()), isNotEmpty, reason: 'không dấu');
    expect(const PlaceFilter(query: 'TM-1001').apply(all, await names()).single.id, 2);
  });

  test('TC-05A: tên gần trùng được gợi ý; trùng cả tên và địa chỉ bị chặn', () async {
    final all = await places.places();
    expect(similarPlaces(all, 'Bep Nha Moc', '').map((p) => p.id), contains(1));
    expect(places.add(minhAnh, NewPlace(name: 'Bếp Nhà Mộc', categoryId: 1, item: 'Phở', price: 40, mapX: 1, mapY: 1, address: all.first.address)),
        appError('err_duplicate_place'));
    final id = await places.add(minhAnh, NewPlace(name: 'Bếp Nhà Mộc', categoryId: 1, item: 'Phở', price: 40, mapX: 1, mapY: 1, address: 'Ngõ 2'));
    final added = (await places.places()).firstWhere((p) => p.id == id);
    expect(added.rating, isNull, reason: 'chưa đủ đánh giá hiển thị Mới, không phải 0 sao');
    expect(added.verifiedTx, isFalse);
  });

  test('TC-05B: người bán chỉ giao hàng được đánh dấu để ẩn chỉ đường', () async {
    final id = await places.add(minhAnh, NewPlace(name: 'Mứt nhà làm', categoryId: 6, item: 'Mứt', price: 90, mapX: 1, mapY: 1, onlineOnly: true));
    expect((await places.places()).firstWhere((p) => p.id == id).onlineOnly, isTrue);
  });

  test('TC-06A: 5,4,4 = 4,3 sao; nhãn tài trợ còn sau khi sửa và không tính điểm', () async {
    expect(reviewStars(5, 4, 4), 4.3);
    final before = (await places.places()).firstWhere((p) => p.id == 2);
    final id = await reviews.submit(minhAnh, input(sponsored: true, s1: 1, s2: 1, s3: 1), 'a');
    await reviews.revise(minhAnh, id, s1: 5, s2: 4, s3: 4, body: 'sửa');
    final r = (await reviews.list()).firstWhere((e) => e.id == id);
    expect((r.sponsored, r.stars, r.version), (true, 4.3, 2));
    final after = (await places.places()).firstWhere((p) => p.id == 2);
    expect((after.rating, after.ratingCount), (before.rating, before.ratingCount));
  });

  test('TC-06B + gửi trùng: bản nháp tách theo tài khoản, một request một bài', () async {
    await reviews.saveDraft(1, 2, 1, {'body': 'của tôi'});
    expect(await reviews.draft(2, 2, 1), isNull);
    expect((await reviews.draft(1, 2, 1))!['body'], 'của tôi');
    final a = await reviews.submit(minhAnh, input(), 'same');
    final b = await reviews.submit(minhAnh, input(), 'same');
    expect(a, b);
    expect(await reviews.draft(1, 2, 1), isNull);
    expect(reviews.submit(minhAnh, input(body: '  '), 'c'), appError('err_body_empty'));
    expect(reviews.submit(minhAnh, input(s1: 6), 'd'), appError('err_star_range'));
  });

  test('TC-07A: điểm chỉ tính phiên bản mới nhất, lịch sử còn', () async {
    final id = await reviews.submit(minhAnh, input(place: 6, s1: 5, s2: 5, s3: 5), 'x');
    await reviews.revise(minhAnh, id, s1: 3, s2: 3, s3: 3, body: 'sau bảo hành');
    final p = (await places.places()).firstWhere((e) => e.id == 6);
    expect(p.ratingCount, 10);
    expect(p.rating, ((4.8 * 9 + 3) / 10 * 10).round() / 10);
    expect((await reviews.history(id)).length, 2);
    expect(reviews.revise(linhChi, id, s1: 1, s2: 1, s3: 1, body: 'x'), appError('err_no_permission'));
  });

  test('TC-07B + hữu ích: lưu hai lần một liên kết, hữu ích bật/tắt', () async {
    await places.setSaved(1, 3, true);
    await places.setSaved(1, 3, true);
    expect((await db.query('saved', where: 'place_id=3')).length, 1);
    await reviews.toggleHelpful(minhAnh, 1);
    expect((await reviews.list(viewerId: 1)).firstWhere((r) => r.id == 1).likes, 13);
    await reviews.toggleHelpful(minhAnh, 1);
    expect((await reviews.list(viewerId: 1)).firstWhere((r) => r.id == 1).likes, 12);
  });

  test('TC-08A: duyệt eKYC chỉ thêm huy hiệu định danh, không thêm nhãn giao dịch', () async {
    await accounts.submitKyc(minhAnh, agreed: true);
    await accounts.decideKyc(admin, 1, 'approved', '');
    await reviews.submit(minhAnh, input(), 'k');
    final r = (await reviews.list()).firstWhere((e) => e.userId == 1);
    expect((r.identified, r.proof), (true, 'none'));
    expect(accounts.decideKyc(admin, 1, 'approved', ''), appError('err_already_handled'));
  });

  test('TC-09A: đổi giá 25k -> 28k, giao dịch cũ giữ giá gốc', () async {
    final code = await qr.create(owner, 25000);
    await places.updatePrice(owner, 2, 'Bưởi da xanh', 28, 'kg', DateTime.now());
    expect((await places.places()).firstWhere((p) => p.id == 2).price, 28);
    expect((await qr.find(code))!.amount, 25000);
    expect((await places.priceHistory(2)).length, 1);
  });

  test('TC-09B: trả hồ sơ KYB có lý do, nộp lại không tạo cơ sở mới', () async {
    final n = (await places.places()).length;
    await places.submitKyb(owner, 2, 'hs', hasRepresentative: true, hasDocument: true);
    await places.decideKyb(admin, 2, 'need_more', 'thiếu giấy');
    expect((await places.kyb(2))['kyb_note'], 'thiếu giấy');
    await places.submitKyb(owner, 2, 'hs2', hasRepresentative: true, hasDocument: true);
    await places.decideKyb(admin, 2, 'approved', '');
    expect((await places.places()).length, n);
  });

  test('TC-10A/B: mã dùng một lần; lỗi trước khi lưu không mất mã', () async {
    final code = await qr.create(owner, 100000);
    await expectLater(reviews.submit(minhAnh, input(proof: 'qr', code: code, body: ' '), 'q0'), appError('err_body_empty'));
    await expectLater(reviews.submit(minhAnh, input(place: 1, proof: 'qr', code: code), 'q1'), appError('err_qr_wrongStore'));
    expect(await qr.status(code), QrStatus.ok);
    final results = await Future.wait([
      reviews.submit(minhAnh, input(proof: 'qr', code: code), 'q2').then((_) => true).catchError((_) => false),
      reviews.submit(linhChi, input(proof: 'qr', code: code), 'q3').then((_) => true).catchError((_) => false),
    ]);
    expect(results.where((ok) => ok).length, 1);
    await expectLater(reviews.submit(minhAnh, input(proof: 'qr', code: code), 'q4'), appError('err_qr_used'));
    expect(await qr.status('000000'), QrStatus.notFound);
    final old = await QrRepository(db, now: () => DateTime(2020), random: Random(9)).create(owner, 1);
    expect(await qr.status(old), QrStatus.expired);
  });

  test('TC-11: công thức 76,5; trợ lý không vượt ngân sách; KYB không tăng điểm', () async {
    expect(trustScore([80, 70, 60, 90, 80]), 76.5);
    final all = await places.places();
    expect(const PlaceFilter(maxPrice: 50).apply(all, const {}).any((p) => p.price > 50), isFalse);
    final before = all.firstWhere((p) => p.id == 2);
    await places.submitKyb(owner, 2, 'hs', hasRepresentative: true, hasDocument: true);
    await places.decideKyb(admin, 2, 'approved', '');
    final after = (await places.places()).firstWhere((p) => p.id == 2);
    expect((after.trust, after.rating), (before.trust, before.rating));
  });

  test('TC-12A/B: chuyển chủ, giao bù, khách xác nhận, kháng nghị tạo lượt mới', () async {
    final id = await cases.create(minhAnh, placeId: 2, reason: 'service', description: 'thiếu 1 quả, gọi 0900000128', evidence: 'ảnh riêng');
    expect(await cases.list(owner), isEmpty, reason: 'chưa chuyển thì chủ chưa thấy');
    await cases.transit(admin, id, CaseStatus.waitingReply, '');
    final seen = (await cases.list(owner)).single;
    expect(seen.evidence, '');
    expect(seen.description, isNot(contains('0900000128')));
    await expectLater(cases.transit(owner, id, CaseStatus.resolved, 'x'), appError('err_case_state'));
    await cases.transit(owner, id, CaseStatus.waitingConfirm, 'giao bù');
    await cases.transit(minhAnh, id, CaseStatus.resolved, '');
    expect((await cases.list(minhAnh)).single.status, 'resolved');

    final other = await cases.create(minhAnh, placeId: 2, reason: 'price', description: 'sai giá');
    await cases.transit(admin, other, CaseStatus.decided, 'kết luận');
    await cases.transit(minhAnh, other, CaseStatus.appealed, 'chưa đồng ý');
    final list = await cases.list(minhAnh);
    expect(list.first.parentId, other);
    expect(list.firstWhere((c) => c.id == other).events.length, 3);
    await expectLater(
        cases.transit(const Actor(userId: -2, role: Role.admin, placeId: 2), list.first.id, CaseStatus.waitingReply, ''),
        appError('err_conflict_interest'));
  });

  test('TC-13A/B: sự kiện thanh toán lặp chỉ cấp một lần; lỗi giữ quyền cũ', () async {
    final order = await plans.createOrder(minhAnh, userPlans[1]);
    expect(await plans.createOrder(minhAnh, userPlans[1]), order, reason: 'đang chờ thì không mua lại');
    await plans.applyPaymentEvent('e1', order, success: true);
    final first = await plans.current(minhAnh);
    await plans.applyPaymentEvent('e1', order, success: true);
    expect(await PlanRepository(db).current(minhAnh), first);
    final failed = await plans.createOrder(minhAnh, userPlans[2]);
    await plans.applyPaymentEvent('e2', failed, success: false);
    expect((await plans.current(minhAnh)).$1, 'premium_m');
    expect((await plans.current(linhChi)).$1, 'free');
  });

  test('TC-14A: ngành mới có tiêu chí riêng, bài cũ không đổi', () async {
    await places.addCategory(admin, 'Sửa điện lạnh', 'Độ bền sau sửa', 'lần');
    final cat = (await places.categories()).last;
    final id = await places.add(minhAnh, NewPlace(name: 'Lạnh 24h', categoryId: cat.id, item: 'Vệ sinh', price: 200, mapX: 1, mapY: 1));
    final rid = await reviews.submit(minhAnh, input(place: id), 'n');
    final all = await reviews.list();
    expect(all.firstWhere((r) => r.id == rid).criterion, 'Độ bền sau sửa');
    expect(all.firstWhere((r) => r.id == 1).criterion, 'Độ tươi');
  });

  test('TC-14B: ẩn thì biến mất, phục hồi xuất hiện một lần, có lịch sử', () async {
    await reviews.setHidden(admin, 1, true, 'rà soát');
    expect((await reviews.list()).any((r) => r.id == 1), isFalse);
    expect((await reviews.list(authorId: 2)).single.hidden, isTrue);
    await reviews.setHidden(admin, 1, false, '');
    expect((await reviews.list()).where((r) => r.id == 1).length, 1);
    final logs = await accounts.logs(admin);
    expect(logs.map((l) => l['action']), containsAll(['hide_review', 'restore_review']));
  });

  test('Trả lời của chủ chỉ là chính thức ở chi nhánh của mình', () async {
    await reviews.comment(owner, 1, 'cảm ơn');
    await reviews.comment(owner, 2, 'ghé nhé');
    final List<Review> all = await reviews.list();
    expect(all.firstWhere((r) => r.id == 1).comments.single.official, isTrue);
    expect(all.firstWhere((r) => r.id == 2).comments.single.official, isFalse);
  });

  test('Analytics: tên event hợp lệ', () {
    expect(Analytics.isValidEventName('review_posted'), isTrue);
    expect(Analytics.isValidEventName('firebase_x'), isFalse);
  });
}
