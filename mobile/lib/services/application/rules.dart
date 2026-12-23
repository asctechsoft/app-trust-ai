/// Quy tắc nghiệp vụ thuần (không plugin) - xem docs/ai-workflow/input/05.
library;

import '../../models/data_models/models.dart';

const _from = 'àáạảãâầấậẩẫăằắặẳẵèéẹẻẽêềếệểễìíịỉĩòóọỏõôồốộổỗơờớợởỡùúụủũưừứựửữỳýỵỷỹđ';
const _to = 'aaaaaaaaaaaaaaaaaeeeeeeeeeeeiiiiiooooooooooooooooouuuuuuuuuuuyyyyyd';

/// BR-04: chuẩn hoá từ khoá (bỏ dấu, chữ thường, gộp khoảng trắng).
String normalize(String s) {
  final b = StringBuffer();
  for (final ch in s.toLowerCase().trim().split('')) {
    final i = _from.indexOf(ch);
    b.write(i < 0 ? ch : _to[i]);
  }
  return b.toString().replaceAll(RegExp(r'\s+'), ' ');
}

enum PlaceSort { distance, price, rating }

class PlaceFilter {
  final String query;
  final int categoryId; // 0 = tất cả
  final int? radius; // mét
  final int? maxPrice; // nghìn đồng
  final bool verifiedOnly;
  final PlaceSort sort;

  const PlaceFilter({
    this.query = '',
    this.categoryId = 0,
    this.radius,
    this.maxPrice,
    this.verifiedOnly = false,
    this.sort = PlaceSort.distance,
  });

  bool get hasConditions => radius != null || maxPrice != null || verifiedOnly;

  PlaceFilter copyWith({
    String? query,
    int? categoryId,
    int? Function()? radius,
    int? Function()? maxPrice,
    bool? verifiedOnly,
    PlaceSort? sort,
  }) =>
      PlaceFilter(
        query: query ?? this.query,
        categoryId: categoryId ?? this.categoryId,
        radius: radius != null ? radius() : this.radius,
        maxPrice: maxPrice != null ? maxPrice() : this.maxPrice,
        verifiedOnly: verifiedOnly ?? this.verifiedOnly,
        sort: sort ?? this.sort,
      );

  /// BR-05: danh sách và ghim dùng chung một kết quả lọc.
  List<Place> apply(List<Place> all, Map<int, String> categoryNames) {
    final q = normalize(query);
    final out = all.where((p) {
      if (categoryId != 0 && p.categoryId != categoryId) return false;
      if (radius != null && p.distance > radius!) return false;
      if (maxPrice != null && p.price > maxPrice!) return false;
      if (verifiedOnly && !p.verifiedTx) return false;
      if (q.isEmpty) return true;
      return normalize('${p.name} ${p.item} ${categoryNames[p.categoryId] ?? ''} ${p.trustId} ${p.address}')
          .contains(q);
    }).toList();
    out.sort((a, b) => switch (sort) {
          PlaceSort.distance => a.distance.compareTo(b.distance),
          PlaceSort.price => a.price.compareTo(b.price),
          PlaceSort.rating => (b.rating ?? 0).compareTo(a.rating ?? 0),
        });
    return out;
  }
}

/// BR-06: sao của một bài = trung bình 3 tiêu chí, làm tròn 1 chữ số.
double reviewStars(int a, int b, int c) => ((a + b + c) / 3 * 10).round() / 10;

/// BR-11: điểm tin cậy = 35% xác thực + 20% độc lập + 15% số lượng + 15% mới + 15% nhất quán.
double trustScore(List<int> parts) {
  const w = [35, 20, 15, 15, 15];
  var sum = 0;
  for (var i = 0; i < w.length; i++) {
    sum += parts[i] * w[i];
  }
  return sum / 100;
}

/// BR-05b: gợi ý cơ sở gần trùng trước khi tạo mới.
List<Place> similarPlaces(List<Place> all, String name, String address) {
  final n = normalize(name), a = normalize(address);
  if (n.length < 3) return const [];
  final words = n.split(' ').toSet();
  return all.where((p) {
    final pn = normalize(p.name);
    if (pn.contains(n) || n.contains(pn)) return true;
    if (a.isNotEmpty && normalize(p.address) == a) return true;
    final other = pn.split(' ').toSet();
    return words.intersection(other).length * 3 >= words.union(other).length * 2;
  }).toList();
}

/// BR-07b: giờ nhắc đánh giá lại theo nhóm ngành (đề xuất).
List<Duration> reminderSchedule(int categoryId) => switch (categoryId) {
      1 => const [Duration(hours: 24)],
      2 || 6 => const [Duration(days: 1), Duration(days: 3)],
      3 => const [Duration(days: 7), Duration(days: 30)],
      _ => const [Duration(days: 7)],
    };

enum OtpResult { ok, wrong, expired, locked }

/// BR-03: mã mới làm mã cũ mất hiệu lực; giới hạn thử và gửi lại.
class OtpSession {
  OtpSession({required this.generate, required this.now, required this.ttl, required this.maxAttempts, required this.maxResend}) {
    _issue();
  }

  final String Function() generate;
  final DateTime Function() now;
  final Duration ttl;
  final int maxAttempts, maxResend;
  late String _code;
  late DateTime expiresAt;
  int attempts = 0, resends = 0;
  bool _used = false;

  void _issue() {
    _code = generate();
    expiresAt = now().add(ttl);
    attempts = 0;
    _used = false;
  }

  bool resend() {
    if (resends >= maxResend) return false;
    resends++;
    _issue();
    return true;
  }

  OtpResult verify(String input) {
    if (attempts >= maxAttempts) return OtpResult.locked;
    if (_used || !now().isBefore(expiresAt)) return OtpResult.expired;
    if (input != _code) {
      attempts++;
      return attempts >= maxAttempts ? OtpResult.locked : OtpResult.wrong;
    }
    _used = true;
    return OtpResult.ok;
  }
}

String maskPhone(String p) => p.length < 5 ? p : '${p.substring(0, 2)}•• ••• ${p.substring(p.length - 3)}';

/// BR-12b: che số điện thoại trong nội dung chia sẻ cho bên kia.
String maskSensitive(String s) => s.replaceAll(RegExp(r'(\+84|0)[\d .]{8,12}\d'), '••• ••• •••');

enum CaseStatus { pendingCheck, needInfo, waitingReply, waitingConfirm, resolved, decided, appealed }

enum Role { guest, member, owner, admin }

/// BR-12: máy trạng thái vụ việc; mỗi vai chỉ đi được bước của mình.
bool canTransit(CaseStatus from, CaseStatus to, Role role) => switch (role) {
      Role.admin => (from == CaseStatus.pendingCheck || from == CaseStatus.needInfo || from == CaseStatus.waitingReply) &&
          (to == CaseStatus.needInfo || to == CaseStatus.waitingReply || to == CaseStatus.decided) &&
          from != to,
      Role.owner => from == CaseStatus.waitingReply && to == CaseStatus.waitingConfirm,
      Role.member => ((from == CaseStatus.waitingConfirm || from == CaseStatus.decided) &&
              (to == CaseStatus.resolved || to == CaseStatus.appealed)) ||
          (from == CaseStatus.needInfo && to == CaseStatus.pendingCheck),
      Role.guest => false,
    };
