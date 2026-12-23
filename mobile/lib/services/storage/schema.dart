/// Schema SQLite (tên bảng theo mục "Dữ liệu" của tài liệu nghiệp vụ).
class Schema {
  Schema._();

  static const int version = 1;

  static const List<String> create = [
    'CREATE TABLE users(id INTEGER PRIMARY KEY AUTOINCREMENT, phone TEXT NOT NULL UNIQUE, name TEXT NOT NULL, '
        "kyc_status TEXT NOT NULL DEFAULT 'none', kyc_note TEXT, consent_version TEXT)",
    'CREATE TABLE categories(id INTEGER PRIMARY KEY, name TEXT NOT NULL UNIQUE, criterion TEXT NOT NULL, unit TEXT NOT NULL, version INTEGER NOT NULL DEFAULT 1)',
    'CREATE TABLE branches(id INTEGER PRIMARY KEY AUTOINCREMENT, name TEXT NOT NULL, icon TEXT NOT NULL, category_id INTEGER NOT NULL, '
        'base_rating REAL, base_count INTEGER NOT NULL DEFAULT 0, base_verified INTEGER NOT NULL DEFAULT 0, distance INTEGER NOT NULL, '
        'price INTEGER NOT NULL, unit TEXT NOT NULL, negotiable INTEGER NOT NULL DEFAULT 0, map_x REAL NOT NULL, map_y REAL NOT NULL, '
        "item TEXT NOT NULL, summary TEXT NOT NULL, color INTEGER NOT NULL, address TEXT NOT NULL DEFAULT '', hours TEXT NOT NULL DEFAULT '', "
        "price_updated TEXT NOT NULL DEFAULT '', online_only INTEGER NOT NULL DEFAULT 0, owner_verified INTEGER NOT NULL DEFAULT 0, "
        "trust_parts TEXT, kyb_status TEXT NOT NULL DEFAULT 'none', kyb_note TEXT, kyb_data TEXT, community INTEGER NOT NULL DEFAULT 0)",
    'CREATE TABLE price_history(id INTEGER PRIMARY KEY AUTOINCREMENT, place_id INTEGER NOT NULL, item TEXT NOT NULL, price INTEGER NOT NULL, unit TEXT NOT NULL, effective_at INTEGER NOT NULL)',
    'CREATE TABLE transactions(code TEXT PRIMARY KEY, place_id INTEGER NOT NULL, amount INTEGER NOT NULL, expires_at INTEGER NOT NULL, used_by INTEGER, used_at INTEGER, cancelled INTEGER NOT NULL DEFAULT 0)',
    'CREATE TABLE reviews(id INTEGER PRIMARY KEY AUTOINCREMENT, request_id TEXT NOT NULL UNIQUE, place_id INTEGER NOT NULL, user_id INTEGER NOT NULL, '
        'proof TEXT NOT NULL, transaction_code TEXT UNIQUE, sponsored INTEGER NOT NULL DEFAULT 0, evidence TEXT, hidden INTEGER NOT NULL DEFAULT 0, hidden_reason TEXT)',
    'CREATE TABLE review_versions(review_id INTEGER NOT NULL, version INTEGER NOT NULL, s1 INTEGER NOT NULL, s2 INTEGER NOT NULL, s3 INTEGER NOT NULL, '
        'stars REAL NOT NULL, body TEXT NOT NULL, returning_intent TEXT NOT NULL, photo TEXT, criterion TEXT NOT NULL, created_at INTEGER NOT NULL, PRIMARY KEY(review_id, version))',
    'CREATE TABLE helpful(user_id INTEGER NOT NULL, review_id INTEGER NOT NULL, PRIMARY KEY(user_id, review_id))',
    'CREATE TABLE comments(id INTEGER PRIMARY KEY AUTOINCREMENT, review_id INTEGER NOT NULL, author TEXT NOT NULL, body TEXT NOT NULL, official INTEGER NOT NULL DEFAULT 0)',
    'CREATE TABLE saved(user_id INTEGER NOT NULL, place_id INTEGER NOT NULL, PRIMARY KEY(user_id, place_id))',
    'CREATE TABLE drafts(user_id INTEGER NOT NULL, place_id INTEGER NOT NULL, criterion_version INTEGER NOT NULL, data TEXT NOT NULL, PRIMARY KEY(user_id, place_id, criterion_version))',
    'CREATE TABLE cases(id INTEGER PRIMARY KEY AUTOINCREMENT, place_id INTEGER NOT NULL, user_id INTEGER NOT NULL, parent_id INTEGER, review_id INTEGER, '
        'reason TEXT NOT NULL, description TEXT NOT NULL, wish TEXT NOT NULL, evidence TEXT NOT NULL, status TEXT NOT NULL)',
    'CREATE TABLE case_events(id INTEGER PRIMARY KEY AUTOINCREMENT, case_id INTEGER NOT NULL, actor TEXT NOT NULL, role TEXT NOT NULL, status TEXT NOT NULL, note TEXT NOT NULL, at INTEGER NOT NULL)',
    'CREATE TABLE orders(id INTEGER PRIMARY KEY AUTOINCREMENT, user_id INTEGER NOT NULL, scope TEXT NOT NULL, plan TEXT NOT NULL, price INTEGER NOT NULL, months INTEGER NOT NULL, status TEXT NOT NULL)',
    'CREATE TABLE payment_events(event_id TEXT PRIMARY KEY, order_id INTEGER NOT NULL, success INTEGER NOT NULL)',
    'CREATE TABLE entitlements(owner_key TEXT PRIMARY KEY, plan TEXT NOT NULL, expires_at INTEGER NOT NULL, renews INTEGER NOT NULL DEFAULT 1)',
    'CREATE TABLE audit_logs(id INTEGER PRIMARY KEY AUTOINCREMENT, actor TEXT NOT NULL, role TEXT NOT NULL, action TEXT NOT NULL, object TEXT NOT NULL, reason TEXT NOT NULL, at INTEGER NOT NULL)',
  ];
}
