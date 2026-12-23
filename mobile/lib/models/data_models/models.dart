/// Model đọc từ SQLite.
library;

class Category {
  final int id, version;
  final String name, criterion, unit;
  Category.fromMap(Map<String, Object?> m)
      : id = m['id'] as int,
        name = m['name'] as String,
        criterion = m['criterion'] as String,
        unit = m['unit'] as String,
        version = m['version'] as int;
}

class Place {
  final int id, categoryId, distance, price, color, ratingCount;
  final String name, icon, item, summary, unit, address, hours, priceUpdatedAt;
  final double mapX, mapY;
  final double? rating; // null = "Mới"
  final bool verifiedTx, onlineOnly, ownerVerified, negotiable;
  final int? trust;
  final String kybStatus;

  Place({
    required this.id,
    required this.name,
    required this.icon,
    required this.categoryId,
    required this.rating,
    required this.ratingCount,
    required this.distance,
    required this.price,
    required this.unit,
    required this.mapX,
    required this.mapY,
    required this.item,
    required this.summary,
    required this.color,
    this.address = '',
    this.hours = '',
    this.priceUpdatedAt = '',
    this.verifiedTx = false,
    this.onlineOnly = false,
    this.ownerVerified = false,
    this.negotiable = false,
    this.trust,
    this.kybStatus = 'none',
  });

  String get trustId => 'TM-${999 + id}';
}

class Review {
  final int id, placeId, userId, version, likes;
  final String author, body, proof, returning, criterion, placeName, hiddenReason;
  final double stars;
  final int s1, s2, s3;
  final String? photo, evidence;
  final bool sponsored, hidden, identified, likedByMe;
  final DateTime createdAt;
  final List<ReviewComment> comments;

  Review.fromMap(Map<String, Object?> m, {this.comments = const [], this.likedByMe = false, this.likes = 0})
      : id = m['id'] as int,
        placeId = m['place_id'] as int,
        userId = m['user_id'] as int,
        version = m['version'] as int,
        author = m['author'] as String,
        placeName = m['place_name'] as String,
        body = m['body'] as String,
        proof = m['proof'] as String,
        returning = m['returning_intent'] as String,
        criterion = m['criterion'] as String,
        stars = (m['stars'] as num).toDouble(),
        s1 = m['s1'] as int,
        s2 = m['s2'] as int,
        s3 = m['s3'] as int,
        photo = m['photo'] as String?,
        evidence = m['evidence'] as String?,
        sponsored = m['sponsored'] == 1,
        hidden = m['hidden'] == 1,
        hiddenReason = m['hidden_reason'] as String? ?? '',
        identified = m['kyc_status'] == 'approved',
        createdAt = DateTime.fromMillisecondsSinceEpoch(m['created_at'] as int);
}

class ReviewComment {
  final String author, body;
  final bool official;
  ReviewComment(this.author, this.body, this.official);
}

class AppUser {
  final int id;
  final String phone, name, kycStatus, kycNote;
  AppUser.fromMap(Map<String, Object?> m)
      : id = m['id'] as int,
        phone = m['phone'] as String,
        name = m['name'] as String,
        kycStatus = m['kyc_status'] as String,
        kycNote = m['kyc_note'] as String? ?? '';
}

class QrTransaction {
  final String code;
  final int placeId, amount;
  final DateTime expiresAt;
  final bool used;
  QrTransaction.fromMap(Map<String, Object?> m)
      : code = m['code'] as String,
        placeId = m['place_id'] as int,
        amount = m['amount'] as int,
        expiresAt = DateTime.fromMillisecondsSinceEpoch(m['expires_at'] as int),
        used = m['used_by'] != null;
}

class CaseEvent {
  final String actor, role, note, status;
  final DateTime at;
  CaseEvent.fromMap(Map<String, Object?> m)
      : actor = m['actor'] as String,
        role = m['role'] as String,
        note = m['note'] as String,
        status = m['status'] as String,
        at = DateTime.fromMillisecondsSinceEpoch(m['at'] as int);
}

class CaseTicket {
  final int id, placeId, userId;
  final int? parentId, reviewId;
  final String placeName, reason, description, wish, evidence, status;
  final List<CaseEvent> events;
  CaseTicket.fromMap(Map<String, Object?> m, this.events)
      : id = m['id'] as int,
        placeId = m['place_id'] as int,
        userId = m['user_id'] as int,
        parentId = m['parent_id'] as int?,
        reviewId = m['review_id'] as int?,
        placeName = m['place_name'] as String,
        reason = m['reason'] as String,
        description = m['description'] as String,
        wish = m['wish'] as String,
        evidence = m['evidence'] as String,
        status = m['status'] as String;

  String get code => 'VV-${1000 + id}';
}
