import 'package:sqflite/sqflite.dart';

import '../configs/app_config.dart';
import '../models/data_models/models.dart';
import '../services/application/rules.dart';
import 'common.dart';

class AccountRepository {
  AccountRepository(this.db);
  final Database db;

  Future<AppUser?> byPhone(String phone) => _one('phone=?', phone);
  Future<AppUser?> byId(int id) => _one('id=?', id);

  Future<AppUser?> _one(String where, Object arg) async {
    final r = await db.query('users', where: where, whereArgs: [arg]);
    return r.isEmpty ? null : AppUser.fromMap(r.first);
  }

  Future<AppUser> create(String phone, String name) async {
    if (name.trim().isEmpty) throw AppError('err_name_empty');
    final id = await db.insert('users', {'phone': phone, 'name': name.trim()});
    return (await byId(id))!;
  }

  /// BR-17: ghi phiên bản thông báo đồng ý; chỉ lưu trạng thái, không lưu ảnh giấy tờ.
  Future<void> submitKyc(Actor actor, {required bool agreed}) async {
    actor.requireLogin();
    if (!agreed) throw AppError('err_need_consent');
    await db.update('users', {'kyc_status': 'pending', 'consent_version': AppConfig.consentVersion, 'kyc_note': null},
        where: 'id=?', whereArgs: [actor.userId]);
  }

  /// Rút lựa chọn / yêu cầu xóa: kết quả cũ không ghi đè hồ sơ đã hủy.
  Future<void> withdrawKyc(Actor actor) async {
    actor.requireLogin();
    await db.update('users', {'kyc_status': 'none', 'consent_version': null, 'kyc_note': null},
        where: 'id=?', whereArgs: [actor.userId]);
  }

  Future<List<AppUser>> pendingKyc() async =>
      (await db.query('users', where: "kyc_status='pending'")).map(AppUser.fromMap).toList();

  Future<void> decideKyc(Actor actor, int userId, String decision, String reason) async {
    actor.require(Role.admin);
    if (actor.userId == userId) throw AppError('err_conflict_interest');
    if (decision != 'approved' && reason.trim().isEmpty) throw AppError('err_need_reason');
    final n = await db.update('users', {'kyc_status': decision, 'kyc_note': reason},
        where: "id=? AND kyc_status='pending'", whereArgs: [userId]);
    if (n == 0) throw AppError('err_already_handled');
    await audit(db, actor, 'kyc_$decision', 'user $userId', reason);
  }

  Future<List<Map<String, Object?>>> logs(Actor actor) async {
    actor.require(Role.admin);
    return db.query('audit_logs', orderBy: 'id DESC', limit: 200);
  }
}
