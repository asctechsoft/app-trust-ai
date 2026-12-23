import 'dart:io';

import 'package:image_picker/image_picker.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../../utils/app_log.dart';

/// Chọn ảnh và chép vào thư mục riêng của app.
class MediaPicker {
  MediaPicker._();

  static Future<String?> pick() async {
    try {
      final x = await ImagePicker().pickImage(source: ImageSource.gallery, maxWidth: 1600, imageQuality: 85);
      if (x == null) return null;
      final dir = await getApplicationDocumentsDirectory();
      final target = p.join(dir.path, '${DateTime.now().microsecondsSinceEpoch}${p.extension(x.path)}');
      await File(x.path).copy(target);
      return target;
    } catch (e, st) {
      AppLog.error('pick image failed', e, st);
      return null;
    }
  }
}
