import 'package:sqflite/sqflite.dart';

import '../services/application/rules.dart';

/// Lỗi nghiệp vụ; [key] là khóa chuỗi để UI hiển thị `key.tr`.
class AppError implements Exception {
  AppError(this.key);
  final String key;
  @override
  String toString() => 'AppError($key)';
}

/// Người đang thao tác. Mọi quyền được kiểm ở repository, không chỉ ẩn menu.
class Actor {
  const Actor({this.userId = 0, this.role = Role.guest, this.name = '', this.placeId});
  final int userId;
  final Role role;
  final String name;
  final int? placeId; // chi nhánh được phân công (chủ cơ sở)

  void require(Role r) {
    if (role != r) throw AppError('err_no_permission');
  }

  void requireLogin() {
    if (userId == 0) throw AppError('err_need_login');
  }
}

/// Nhật ký thao tác: người, vai trò, thời gian, đối tượng, lý do.
Future<void> audit(DatabaseExecutor db, Actor a, String action, String object, [String reason = '']) =>
    db.insert('audit_logs', {
      'actor': a.name,
      'role': a.role.name,
      'action': action,
      'object': object,
      'reason': reason,
      'at': DateTime.now().millisecondsSinceEpoch,
    });
