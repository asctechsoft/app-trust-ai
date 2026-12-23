import 'package:sqflite/sqflite.dart';

import '../models/data_models/models.dart';
import '../services/application/rules.dart';
import 'common.dart';

/// Vụ việc: trạng thái + lịch sử chỉ thêm, không ghi đè.
class CaseRepository {
  CaseRepository(this.db);
  final Database db;

  Future<int> create(Actor actor,
      {required int placeId, required String reason, required String description,
      String wish = '', String evidence = '', int? reviewId, int? parentId}) async {
    actor.requireLogin();
    if (description.trim().isEmpty) throw AppError('err_body_empty');
    return db.transaction((t) async {
      final id = await t.insert('cases', {
        'place_id': placeId, 'user_id': actor.userId, 'parent_id': parentId, 'review_id': reviewId,
        'reason': reason, 'description': description.trim(), 'wish': wish.trim(), 'evidence': evidence.trim(),
        'status': CaseStatus.pendingCheck.name,
      });
      await _event(t, id, actor, CaseStatus.pendingCheck, description.trim());
      return id;
    });
  }

  /// BR-20: khách thấy vụ của mình, chủ chỉ thấy chi nhánh mình (đã che SĐT, không thấy chứng từ riêng).
  Future<List<CaseTicket>> list(Actor actor) async {
    if (actor.role == Role.guest) return const [];
    final where = switch (actor.role) {
      Role.member => 'WHERE c.user_id=${actor.userId}',
      Role.owner => "WHERE c.place_id=${actor.placeId} AND c.status NOT IN ('pendingCheck','needInfo')",
      _ => '',
    };
    final rows = await db.rawQuery(
        'SELECT c.*, b.name AS place_name FROM cases c JOIN branches b ON b.id=c.place_id $where ORDER BY c.id DESC');
    final out = <CaseTicket>[];
    for (final m in rows) {
      final events = (await db.query('case_events', where: 'case_id=?', whereArgs: [m['id']], orderBy: 'id'))
          .map(CaseEvent.fromMap)
          .toList();
      final row = Map<String, Object?>.of(m);
      if (actor.role == Role.owner) {
        row['evidence'] = '';
        row['description'] = maskSensitive(row['description'] as String);
        row['wish'] = maskSensitive(row['wish'] as String);
      }
      out.add(CaseTicket.fromMap(
          row,
          actor.role == Role.owner
              ? [
                  for (final e in events)
                    CaseEvent.fromMap({
                      'actor': e.role == Role.member.name ? '•••' : e.actor, 'role': e.role,
                      'note': maskSensitive(e.note), 'status': e.status, 'at': e.at.millisecondsSinceEpoch,
                    })
                ]
              : events));
    }
    return out;
  }

  Future<void> transit(Actor actor, int caseId, CaseStatus to, String note) async {
    await db.transaction((t) async {
      final r = await t.query('cases', where: 'id=?', whereArgs: [caseId]);
      if (r.isEmpty) throw AppError('err_no_permission');
      final c = r.first;
      final from = CaseStatus.values.byName(c['status'] as String);
      if (actor.role == Role.member && c['user_id'] != actor.userId) throw AppError('err_no_permission');
      if (actor.role == Role.owner && c['place_id'] != actor.placeId) throw AppError('err_no_permission');
      // Người có quan hệ với cơ sở không xử lý khiếu nại đó.
      if (actor.role == Role.admin && (c['place_id'] == actor.placeId || c['user_id'] == actor.userId)) {
        throw AppError('err_conflict_interest');
      }
      if (!canTransit(from, to, actor.role)) throw AppError('err_case_state');
      final needsNote = to == CaseStatus.needInfo || to == CaseStatus.decided || to == CaseStatus.appealed || to == CaseStatus.waitingConfirm;
      if (needsNote && note.trim().isEmpty) throw AppError('err_need_reason');
      await t.update('cases', {'status': to.name}, where: 'id=?', whereArgs: [caseId]);
      await _event(t, caseId, actor, to, note.trim());
      if (to == CaseStatus.appealed) {
        final id = await t.insert('cases', {
          'place_id': c['place_id'], 'user_id': c['user_id'], 'parent_id': caseId, 'review_id': c['review_id'],
          'reason': c['reason'], 'description': note.trim(), 'wish': c['wish'], 'evidence': c['evidence'],
          'status': CaseStatus.pendingCheck.name,
        });
        await _event(t, id, actor, CaseStatus.pendingCheck, note.trim());
      }
      if (actor.role != Role.member) await audit(t, actor, 'case_${to.name}', 'VV-${1000 + caseId}', note);
    });
  }

  Future<void> _event(DatabaseExecutor t, int caseId, Actor a, CaseStatus s, String note) =>
      t.insert('case_events', {
        'case_id': caseId, 'actor': a.name, 'role': a.role.name, 'status': s.name, 'note': note,
        'at': DateTime.now().millisecondsSinceEpoch,
      });
}
