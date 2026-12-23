import 'dart:convert';

import 'package:sqflite/sqflite.dart';

import '../models/data_models/models.dart';
import '../services/application/rules.dart';
import 'common.dart';
import 'qr_repository.dart';

class ReviewInput {
  ReviewInput({required this.placeId, required this.s1, required this.s2, required this.s3, required this.body,
      this.returning = 'yes', this.proof = 'none', this.qrCode = '', this.sponsored = false, this.photo, this.evidence});
  final int placeId, s1, s2, s3;
  final String body, returning, proof, qrCode;
  final bool sponsored;
  final String? photo, evidence;

  void validate() {
    if (body.trim().isEmpty) throw AppError('err_body_empty');
    if ([s1, s2, s3].any((s) => s < 1 || s > 5)) throw AppError('err_star_range');
  }
}

class ReviewRepository {
  ReviewRepository(this.db, {DateTime Function()? now}) : now = now ?? DateTime.now;
  final Database db;
  final DateTime Function() now;

  static const _select = '''
    SELECT r.*, v.version, v.s1, v.s2, v.s3, v.stars, v.body, v.returning_intent, v.photo, v.criterion, v.created_at,
      u.name AS author, u.kyc_status, b.name AS place_name
    FROM reviews r
    JOIN review_versions v ON v.review_id=r.id AND v.version=(SELECT MAX(version) FROM review_versions WHERE review_id=r.id)
    JOIN users u ON u.id=r.user_id JOIN branches b ON b.id=r.place_id''';

  /// Hàng đợi kiểm duyệt: chỉ quản trị mới đọc được bài ẩn.
  Future<List<Review>> moderationList(Actor actor) {
    actor.require(Role.admin);
    return list(includeHidden: true);
  }

  /// BR-19: bài bị ẩn không xuất hiện ở danh sách công khai (chỉ admin và tác giả thấy).
  Future<List<Review>> list({int viewerId = 0, bool includeHidden = false, int? placeId, int? authorId}) async {
    final where = <String>[
      if (!includeHidden && authorId == null) 'r.hidden=0',
      if (placeId != null) 'r.place_id=$placeId',
      if (authorId != null) 'r.user_id=$authorId',
    ];
    final rows = await db.rawQuery(
        '$_select ${where.isEmpty ? '' : 'WHERE ${where.join(' AND ')}'} ORDER BY v.created_at DESC, r.id DESC');
    final likes = {
      for (final m in await db.rawQuery('SELECT review_id, COUNT(*) c FROM helpful GROUP BY review_id'))
        m['review_id'] as int: m['c'] as int
    };
    final mine = (await db.query('helpful', where: 'user_id=?', whereArgs: [viewerId]))
        .map((e) => e['review_id'] as int)
        .toSet();
    final comments = <int, List<ReviewComment>>{};
    for (final c in await db.query('comments', orderBy: 'id')) {
      (comments[c['review_id'] as int] ??= [])
          .add(ReviewComment(c['author'] as String, c['body'] as String, c['official'] == 1));
    }
    return rows
        .map((m) => Review.fromMap(m,
            comments: comments[m['id']] ?? const [],
            likes: likes[m['id']] ?? 0,
            likedByMe: mine.contains(m['id'])))
        .toList();
  }

  /// BR-13: một [requestId] tạo tối đa một bài. BR-15: dùng mã QR và lưu bài trong cùng transaction.
  Future<int> submit(Actor actor, ReviewInput input, String requestId) async {
    actor.requireLogin();
    input.validate();
    return db.transaction((t) async {
      final dup = await t.query('reviews', where: 'request_id=?', whereArgs: [requestId]);
      if (dup.isNotEmpty) return dup.first['id'] as int;
      var proof = input.proof;
      String? code;
      if (proof == 'qr') {
        code = input.qrCode.trim();
        final check = await QrRepository.check(t, code, input.placeId, now());
        if (check != QrStatus.ok) throw AppError('err_qr_${check.name}');
        final n = await t.update('transactions', {'used_by': actor.userId, 'used_at': now().millisecondsSinceEpoch},
            where: 'code=? AND used_by IS NULL', whereArgs: [code]);
        if (n != 1) throw AppError('err_qr_used');
        proof = 'transaction';
      }
      final id = await t.insert('reviews', {
        'request_id': requestId, 'place_id': input.placeId, 'user_id': actor.userId, 'proof': proof,
        'transaction_code': code, 'sponsored': input.sponsored ? 1 : 0, 'evidence': input.evidence,
      });
      await _insertVersion(t, id, 1, input);
      await t.delete('drafts', where: 'user_id=? AND place_id=?', whereArgs: [actor.userId, input.placeId]);
      return id;
    });
  }

  /// BR-07: sửa bài tạo phiên bản mới, giữ lịch sử; nhãn tài trợ không gỡ được khi sửa.
  Future<void> revise(Actor actor, int reviewId,
      {required int s1, required int s2, required int s3, required String body, String? returning}) async {
    actor.requireLogin();
    await db.transaction((t) async {
      final r = await t.query('reviews', where: 'id=?', whereArgs: [reviewId]);
      if (r.isEmpty || r.first['user_id'] != actor.userId) throw AppError('err_no_permission');
      final last = (await t.query('review_versions',
              where: 'review_id=?', whereArgs: [reviewId], orderBy: 'version DESC', limit: 1))
          .first;
      final input = ReviewInput(
        placeId: r.first['place_id'] as int, s1: s1, s2: s2, s3: s3, body: body,
        returning: returning ?? last['returning_intent'] as String, photo: last['photo'] as String?,
      );
      input.validate();
      await _insertVersion(t, reviewId, (last['version'] as int) + 1, input, criterion: last['criterion'] as String);
    });
  }

  Future<List<Map<String, Object?>>> history(int reviewId) =>
      db.query('review_versions', where: 'review_id=?', whereArgs: [reviewId], orderBy: 'version DESC');

  Future<void> _insertVersion(DatabaseExecutor t, int id, int version, ReviewInput i, {String? criterion}) async {
    criterion ??= (await t.rawQuery(
            'SELECT c.criterion FROM branches b JOIN categories c ON c.id=b.category_id WHERE b.id=?', [i.placeId]))
        .first['criterion'] as String;
    await t.insert('review_versions', {
      'review_id': id, 'version': version, 's1': i.s1, 's2': i.s2, 's3': i.s3,
      'stars': reviewStars(i.s1, i.s2, i.s3), 'body': i.body.trim(), 'returning_intent': i.returning,
      'photo': i.photo, 'criterion': criterion, 'created_at': now().millisecondsSinceEpoch,
    });
  }

  /// BR-10b: mỗi tài khoản một lượt hữu ích; chạm lại để thu hồi.
  Future<void> toggleHelpful(Actor actor, int reviewId) async {
    actor.requireLogin();
    final n = await db.delete('helpful', where: 'user_id=? AND review_id=?', whereArgs: [actor.userId, reviewId]);
    if (n == 0) await db.insert('helpful', {'user_id': actor.userId, 'review_id': reviewId});
  }

  Future<void> comment(Actor actor, int reviewId, String body) async {
    actor.requireLogin();
    if (body.trim().isEmpty) throw AppError('err_body_empty');
    var official = false;
    if (actor.role == Role.owner) {
      final r = await db.query('reviews', where: 'id=?', whereArgs: [reviewId]);
      official = r.isNotEmpty && r.first['place_id'] == actor.placeId;
    }
    await db.insert('comments',
        {'review_id': reviewId, 'author': actor.name, 'body': body.trim(), 'official': official ? 1 : 0});
  }

  Future<void> setHidden(Actor actor, int reviewId, bool hidden, String reason) async {
    actor.require(Role.admin);
    if (hidden && reason.trim().isEmpty) throw AppError('err_need_reason');
    final n = await db.update('reviews', {'hidden': hidden ? 1 : 0, 'hidden_reason': hidden ? reason.trim() : null},
        where: 'id=? AND hidden=?', whereArgs: [reviewId, hidden ? 0 : 1]);
    if (n == 1) await audit(db, actor, hidden ? 'hide_review' : 'restore_review', 'review $reviewId', reason);
  }

  /// BR-16: bản nháp gắn ID tài khoản, chi nhánh và phiên bản tiêu chí.
  Future<void> saveDraft(int userId, int placeId, int criterionVersion, Map<String, Object?> data) =>
      db.insert('drafts', {
        'user_id': userId, 'place_id': placeId, 'criterion_version': criterionVersion, 'data': jsonEncode(data),
      }, conflictAlgorithm: ConflictAlgorithm.replace);

  Future<Map<String, Object?>?> draft(int userId, int placeId, int criterionVersion) async {
    final r = await db.query('drafts',
        where: 'user_id=? AND place_id=? AND criterion_version=?', whereArgs: [userId, placeId, criterionVersion]);
    return r.isEmpty ? null : (jsonDecode(r.first['data'] as String) as Map).cast<String, Object?>();
  }
}
