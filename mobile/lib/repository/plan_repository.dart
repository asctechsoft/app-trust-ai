import 'package:sqflite/sqflite.dart';

import '../services/application/rules.dart';
import 'common.dart';

class Plan {
  const Plan(this.code, this.name, this.price, this.months);
  final String code, name;
  final int price, months;
}

/// Giá thử nghiệm theo tài liệu nghiệp vụ.
const userPlans = [Plan('free', 'Free', 0, 0), Plan('premium_m', 'Premium', 39000, 1), Plan('premium_y', 'Premium', 299000, 12)];
const businessPlans = [
  Plan('free', 'Free', 0, 0),
  Plan('starter', 'Starter', 99000, 1),
  Plan('business', 'Business', 299000, 1),
  Plan('professional', 'Professional', 599000, 1),
];

/// Thanh toán giả lập. Tách trạng thái đơn khỏi hiệu lực quyền.
class PlanRepository {
  PlanRepository(this.db, {DateTime Function()? now}) : now = now ?? DateTime.now;
  final Database db;
  final DateTime Function() now;

  /// Gói người dùng gắn tài khoản; gói cơ sở gắn chi nhánh.
  String ownerKey(Actor a) => a.role == Role.owner ? 'branch:${a.placeId}' : 'user:${a.userId}';

  Future<int> createOrder(Actor actor, Plan plan) async {
    actor.requireLogin();
    final pending = await db.query('orders',
        where: "user_id=? AND scope=? AND plan=? AND status='pending'",
        whereArgs: [actor.userId, ownerKey(actor), plan.code]);
    if (pending.isNotEmpty) return pending.first['id'] as int;
    return db.insert('orders', {
      'user_id': actor.userId, 'scope': ownerKey(actor), 'plan': plan.code, 'price': plan.price,
      'months': plan.months, 'status': 'pending',
    });
  }

  /// BR-21: hủy trước khi trả giữ nguyên gói cũ.
  Future<void> cancelOrder(int orderId) =>
      db.update('orders', {'status': 'cancelled'}, where: "id=? AND status='pending'", whereArgs: [orderId]);

  /// BR-22: mỗi sự kiện thanh toán có mã duy nhất, chỉ cấp quyền một lần.
  Future<void> applyPaymentEvent(String eventId, int orderId, {required bool success}) async {
    await db.transaction((t) async {
      if ((await t.query('payment_events', where: 'event_id=?', whereArgs: [eventId])).isNotEmpty) return;
      await t.insert('payment_events', {'event_id': eventId, 'order_id': orderId, 'success': success ? 1 : 0});
      final o = await t.query('orders', where: "id=? AND status='pending'", whereArgs: [orderId]);
      if (o.isEmpty) return;
      await t.update('orders', {'status': success ? 'paid' : 'failed'}, where: 'id=?', whereArgs: [orderId]);
      if (!success) return;
      final n = now();
      final months = o.first['months'] as int;
      await t.insert(
          'entitlements',
          {
            'owner_key': o.first['scope'], 'plan': o.first['plan'],
            'expires_at': DateTime(n.year, n.month + months, n.day).millisecondsSinceEpoch,
          },
          conflictAlgorithm: ConflictAlgorithm.replace);
    });
  }

  /// Gói hiện hành (đọc lại từ kho nên khôi phục đúng ngày hết hạn).
  Future<(String, DateTime?, bool)> current(Actor actor) async {
    final r = await db.query('entitlements', where: 'owner_key=?', whereArgs: [ownerKey(actor)]);
    if (r.isEmpty) return ('free', null, false);
    final exp = DateTime.fromMillisecondsSinceEpoch(r.first['expires_at'] as int);
    return now().isBefore(exp) ? (r.first['plan'] as String, exp, r.first['renews'] == 1) : ('free', null, false);
  }

  /// BR-21b: dừng gia hạn không cắt quyền đã trả; hoàn tiền xử lý riêng.
  Future<void> stopRenewal(Actor actor) =>
      db.update('entitlements', {'renews': 0}, where: 'owner_key=?', whereArgs: [ownerKey(actor)]);
}
