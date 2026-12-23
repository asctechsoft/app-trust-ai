import 'package:sqflite/sqflite.dart';

import '../models/data_models/models.dart';
import '../services/application/rules.dart';
import 'common.dart';

class NewPlace {
  NewPlace({required this.name, required this.categoryId, required this.item, required this.price,
      required this.mapX, required this.mapY, this.address = '', this.onlineOnly = false});
  final String name, item, address;
  final int categoryId, price;
  final double mapX, mapY;
  final bool onlineOnly;
}

class PlaceRepository {
  PlaceRepository(this.db);
  final Database db;

  Future<List<Category>> categories() async =>
      (await db.query('categories', orderBy: 'id')).map(Category.fromMap).toList();

  /// BR-08: điểm sao chỉ tính phiên bản mới nhất của bài không ẩn, không tài trợ.
  /// BR-09: "đã xác thực" đến từ giao dịch liên kết với chi nhánh.
  Future<List<Place>> places() async {
    final rows = await db.rawQuery('''
      SELECT b.*,
        (SELECT COALESCE(SUM(v.stars),0) FROM reviews r JOIN review_versions v ON v.review_id=r.id
           AND v.version=(SELECT MAX(version) FROM review_versions WHERE review_id=r.id)
         WHERE r.place_id=b.id AND r.hidden=0 AND r.sponsored=0 AND r.request_id NOT LIKE 'seed-%') AS new_sum,
        (SELECT COUNT(*) FROM reviews r
         WHERE r.place_id=b.id AND r.hidden=0 AND r.sponsored=0 AND r.request_id NOT LIKE 'seed-%') AS new_count,
        (SELECT COUNT(*) FROM reviews r JOIN transactions t ON t.code=r.transaction_code
         WHERE r.place_id=b.id AND r.hidden=0 AND t.cancelled=0) AS tx_count
      FROM branches b ORDER BY b.id''');
    return rows.map((m) {
      final base = (m['base_rating'] as num?)?.toDouble();
      final baseCount = base == null ? 0 : m['base_count'] as int;
      final count = baseCount + (m['new_count'] as int);
      final sum = (base ?? 0) * baseCount + (m['new_sum'] as num).toDouble();
      final parts = m['trust_parts'] as String?;
      return Place(
        id: m['id'] as int,
        name: m['name'] as String,
        icon: m['icon'] as String,
        categoryId: m['category_id'] as int,
        rating: count == 0 ? null : (sum / count * 10).round() / 10,
        ratingCount: count,
        distance: m['distance'] as int,
        price: m['price'] as int,
        unit: m['unit'] as String,
        negotiable: m['negotiable'] == 1,
        mapX: (m['map_x'] as num).toDouble(),
        mapY: (m['map_y'] as num).toDouble(),
        item: m['item'] as String,
        summary: m['summary'] as String,
        color: m['color'] as int,
        address: m['address'] as String,
        hours: m['hours'] as String,
        priceUpdatedAt: m['price_updated'] as String,
        verifiedTx: m['base_verified'] == 1 || (m['tx_count'] as int) > 0,
        onlineOnly: m['online_only'] == 1,
        ownerVerified: m['owner_verified'] == 1,
        trust: parts == null ? null : trustScore(parts.split(',').map(int.parse).toList()).round(),
        kybStatus: m['kyb_status'] as String,
      );
    }).toList();
  }

  Future<int> add(Actor actor, NewPlace p) async {
    final name = p.name.trim();
    if (name.isEmpty || p.item.trim().isEmpty || p.categoryId <= 0 || p.price <= 0) throw AppError('err_check_place');
    final all = await places();
    // Cùng thương hiệu khác địa chỉ được tạo độc lập; chỉ chặn trùng cả tên và địa chỉ.
    if (all.any((e) => normalize(e.name) == normalize(name) && normalize(e.address) == normalize(p.address))) {
      throw AppError('err_duplicate_place');
    }
    final unit = (await db.query('categories', where: 'id=?', whereArgs: [p.categoryId])).first['unit'];
    final id = await db.insert('branches', {
      'name': name, 'icon': '📍', 'category_id': p.categoryId, 'distance': 800, 'price': p.price, 'unit': unit,
      'map_x': p.mapX, 'map_y': p.mapY, 'item': p.item.trim(), 'summary': '', 'color': 0xffaae3ce,
      'address': p.address.trim(), 'online_only': p.onlineOnly ? 1 : 0, 'community': 1,
    });
    await audit(db, actor, 'add_place', 'TM-${999 + id}');
    return id;
  }

  Future<Set<int>> savedIds(int userId) async =>
      (await db.query('saved', where: 'user_id=?', whereArgs: [userId])).map((e) => e['place_id'] as int).toSet();

  /// BR-10: mỗi cặp (tài khoản, cơ sở) chỉ có một liên kết.
  Future<void> setSaved(int userId, int placeId, bool saved) async {
    if (saved) {
      await db.insert('saved', {'user_id': userId, 'place_id': placeId}, conflictAlgorithm: ConflictAlgorithm.ignore);
    } else {
      await db.delete('saved', where: 'user_id=? AND place_id=?', whereArgs: [userId, placeId]);
    }
  }

  /// BR-14: giá mới có ngày hiệu lực; giao dịch cũ giữ số tiền đã trả.
  Future<void> updatePrice(Actor actor, int placeId, String item, int price, String unit, DateTime now) async {
    _requireOwnerOf(actor, placeId);
    if (item.trim().isEmpty || unit.trim().isEmpty || price <= 0) throw AppError('err_check_price');
    await db.transaction((t) async {
      await t.update('branches',
          {'item': item.trim(), 'price': price, 'unit': unit.trim(), 'price_updated': '${now.day}/${now.month}/${now.year}'},
          where: 'id=?', whereArgs: [placeId]);
      await t.insert('price_history', {
        'place_id': placeId, 'item': item.trim(), 'price': price, 'unit': unit.trim(),
        'effective_at': now.millisecondsSinceEpoch,
      });
      await audit(t, actor, 'update_price', 'TM-${999 + placeId}', '${price}k');
    });
  }

  Future<List<Map<String, Object?>>> priceHistory(int placeId) =>
      db.query('price_history', where: 'place_id=?', whereArgs: [placeId], orderBy: 'effective_at DESC, id DESC');

  Future<Map<String, Object?>> kyb(int placeId) async =>
      (await db.query('branches', columns: ['kyb_status', 'kyb_note', 'kyb_data'], where: 'id=?', whereArgs: [placeId])).first;

  Future<void> submitKyb(Actor actor, int placeId, String data, {required bool hasRepresentative, required bool hasDocument}) async {
    _requireOwnerOf(actor, placeId);
    if (!hasRepresentative || !hasDocument) throw AppError('err_kyb_need_both');
    await db.update('branches', {'kyb_status': 'pending', 'kyb_data': data, 'kyb_note': null},
        where: 'id=?', whereArgs: [placeId]);
    await audit(db, actor, 'submit_kyb', 'TM-${999 + placeId}');
  }

  Future<void> decideKyb(Actor actor, int placeId, String decision, String reason) async {
    actor.require(Role.admin);
    if (actor.placeId == placeId) throw AppError('err_conflict_interest');
    if (decision != 'approved' && reason.trim().isEmpty) throw AppError('err_need_reason');
    final n = await db.update('branches', {'kyb_status': decision, 'kyb_note': reason},
        where: "id=? AND kyb_status='pending'", whereArgs: [placeId]);
    if (n == 0) throw AppError('err_already_handled');
    await audit(db, actor, 'kyb_$decision', 'TM-${999 + placeId}', reason);
  }

  Future<List<int>> pendingKyb() async =>
      (await db.query('branches', where: "kyb_status='pending'")).map((e) => e['id'] as int).toList();

  /// BR-18: bộ tiêu chí có phiên bản; bài cũ giữ tiêu chí lúc đăng.
  Future<void> addCategory(Actor actor, String name, String criterion, String unit) async {
    actor.require(Role.admin);
    if (name.trim().isEmpty || criterion.trim().isEmpty) throw AppError('err_category_fields');
    final all = await categories();
    if (all.any((c) => normalize(c.name) == normalize(name))) throw AppError('err_category_exists');
    await db.insert('categories',
        {'name': name.trim(), 'criterion': criterion.trim(), 'unit': unit.trim().isEmpty ? 'lần' : unit.trim()});
    await audit(db, actor, 'add_category', name.trim(), criterion.trim());
  }

  void _requireOwnerOf(Actor a, int placeId) {
    a.require(Role.owner);
    if (a.placeId != placeId) throw AppError('err_no_permission');
  }
}
