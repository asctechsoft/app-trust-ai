import 'dart:math';

import 'package:sqflite/sqflite.dart';

import '../configs/app_config.dart';
import '../models/data_models/models.dart';
import '../services/application/rules.dart';
import 'common.dart';

enum QrStatus { ok, notFound, wrongStore, used, expired }

/// Mã giao dịch một lần. Không chứa thông tin cá nhân.
class QrRepository {
  QrRepository(this.db, {DateTime Function()? now, Random? random})
      : now = now ?? DateTime.now,
        _random = random ?? Random.secure();
  final Database db;
  final DateTime Function() now;
  final Random _random;

  Future<String> create(Actor actor, int amount) async {
    actor.require(Role.owner);
    if (amount <= 0) throw AppError('err_amount');
    while (true) {
      final code = '${100000 + _random.nextInt(900000)}';
      if ((await find(code)) != null) continue;
      await db.insert('transactions', {
        'code': code, 'place_id': actor.placeId, 'amount': amount,
        'expires_at': now().add(AppConfig.qrTtl).millisecondsSinceEpoch,
      });
      await audit(db, actor, 'create_qr', 'TM-${999 + actor.placeId!}');
      return code;
    }
  }

  Future<QrTransaction?> find(String code) async {
    final r = await db.query('transactions', where: 'code=?', whereArgs: [code]);
    return r.isEmpty ? null : QrTransaction.fromMap(r.first);
  }

  static Future<QrStatus> check(DatabaseExecutor db, String code, int? placeId, DateTime now) async {
    final r = await db.query('transactions', where: 'code=?', whereArgs: [code]);
    if (r.isEmpty || r.first['cancelled'] == 1) return QrStatus.notFound;
    final t = QrTransaction.fromMap(r.first);
    if (placeId != null && t.placeId != placeId) return QrStatus.wrongStore;
    if (t.used) return QrStatus.used;
    if (!now.isBefore(t.expiresAt)) return QrStatus.expired;
    return QrStatus.ok;
  }

  Future<QrStatus> status(String code) => check(db, code, null, now());
}
