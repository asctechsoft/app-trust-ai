import 'package:sqflite/sqflite.dart';

/// Dữ liệu mẫu lấy nguyên từ TrustMap_Mobile.html.
Future<void> seed(Database db, String demoPhone, String demoName) async {
  final b = db.batch();
  const cats = [
    [1, 'Ẩm thực', 'Hương vị', 'suất'],
    [2, 'Nông sản', 'Độ tươi', 'kg'],
    [3, 'Sửa chữa', 'Tay nghề', 'lần'],
    [4, 'Làm đẹp', 'Kỹ thuật', 'lần'],
    [5, 'Lưu trú', 'Tiện nghi', 'đêm'],
    [6, 'Thực phẩm', 'Nguồn gốc', 'kg'],
  ];
  for (final c in cats) {
    b.insert('categories', {'id': c[0], 'name': c[1], 'criterion': c[2], 'unit': c[3]});
  }
  // name, icon, cat, rating, distance, price, x, y, item, summary, color, count, verified, trust, ownerVerified, hours
  const places = <List<Object>>[
    ['Bếp Nhà Mộc', '🍜', 1, 4.9, 420, 45, 32, 32, 'Phở bò tái', 'Nước dùng thanh, giờ trưa thường phải chờ.', 0xffffc68b, 32, 1, 92, 1, '06:00 - 21:00'],
    ['Cùi Bưởi Nhà Nông', '🍊', 2, 4.8, 680, 25, 72, 20, 'Bưởi da xanh', 'Múi mọng, đóng gói kỹ. Nên đặt trước cuối tuần.', 0xffc9e595, 26, 1, 89, 0, '07:00 - 19:00'],
    ['Gara An Phát', '🚙', 3, 4.6, 950, 200, 63, 49, 'Bảo dưỡng xe', 'Báo giá rõ ràng, khá đông vào sáng thứ Bảy.', 0xffb7d5f9, 18, 1, 86, 0, '08:00 - 18:00'],
    ['Mây Hair Studio', '✂️', 4, 4.7, 1200, 150, 19, 60, 'Cắt tạo kiểu', 'Tư vấn kỹ, cần hẹn trước.', 0xfff8c8d6, 21, 1, 83, 0, '09:00 - 20:00'],
    ['Lá Homestay', '🏡', 5, 4.5, 1800, 550, 83, 70, 'Phòng đôi', 'Yên tĩnh, ngõ vào hơi hẹp.', 0xffefdfb4, 14, 1, 80, 0, '00:00 - 24:00'],
    ['Chợ Xanh', '🥬', 6, 4.8, 1400, 35, 44, 73, 'Rau theo mùa', 'Rau mới về mỗi sáng, ít lựa chọn buổi tối.', 0xffa9e2cb, 9, 0, 0, 0, '05:30 - 18:00'],
    ['Cà phê Thềm', '☕', 1, 4.7, 870, 39, 46, 14, 'Bạc xỉu', 'Có chỗ ngồi ngoài trời.', 0xffdfbea2, 11, 0, 0, 0, '07:00 - 22:00'],
  ];
  for (final p in places) {
    final cat = cats[(p[2] as int) - 1];
    final t = p[13] as int;
    b.insert('branches', {
      'name': p[0], 'icon': p[1], 'category_id': p[2], 'base_rating': p[3], 'distance': p[4], 'price': p[5],
      'map_x': p[6], 'map_y': p[7], 'item': p[8], 'summary': p[9], 'color': p[10], 'base_count': p[11],
      'base_verified': p[12], 'trust_parts': t == 0 ? null : '$t,$t,$t,$t,$t', 'owner_verified': p[14],
      'hours': p[15], 'unit': cat[3], 'address': 'Tây Mỗ, Nam Từ Liêm, Hà Nội', 'price_updated': '22/12/2026',
    });
  }
  b.insert('users', {'id': 1, 'phone': demoPhone, 'name': demoName});
  b.insert('users', {'id': 2, 'phone': '0911111111', 'name': 'Linh Chi', 'kyc_status': 'approved'});
  b.insert('users', {'id': 3, 'phone': '0922222222', 'name': 'Hoàng Nam'});
  void review(int id, int user, int place, String proof, String body, String crit) {
    b.insert('reviews', {'id': id, 'request_id': 'seed-$id', 'place_id': place, 'user_id': user, 'proof': proof});
    b.insert('review_versions', {
      'review_id': id, 'version': 1, 's1': 5, 's2': 5, 's3': 5, 'stars': 5.0, 'body': body,
      'returning_intent': 'yes', 'criterion': crit, 'created_at': DateTime(2026, 12, 20).millisecondsSinceEpoch,
    });
  }

  review(1, 2, 2, 'transaction', 'Bưởi ngọt, dễ bóc. Mình nhận hàng sau khoảng 40 phút.', 'Độ tươi');
  review(2, 3, 1, 'checkin', 'Phở thơm, thịt mềm. Đi trước 8 giờ sẽ dễ tìm chỗ hơn.', 'Hương vị');
  // Lượt hữu ích mẫu (12 và 8) đến từ các tài khoản mẫu ngoài thiết bị.
  for (var i = 0; i < 12; i++) {
    b.insert('helpful', {'user_id': 100 + i, 'review_id': 1});
  }
  for (var i = 0; i < 8; i++) {
    b.insert('helpful', {'user_id': 100 + i, 'review_id': 2});
  }
  await b.commit(noResult: true);
}
