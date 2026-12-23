import 'package:url_launcher/url_launcher.dart';

import '../../configs/app_config.dart';
import '../../utils/app_log.dart';

/// Bàn giao điểm đến cho ứng dụng bản đồ của máy (không tự dẫn đường).
class MapLauncher {
  MapLauncher._();

  static Future<bool> open(String placeName) async {
    final uri = Uri.parse('geo:0,0?q=${Uri.encodeComponent('$placeName, ${AppConfig.region}, Hà Nội')}');
    try {
      return await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (e, st) {
      AppLog.error('open map failed', e, st);
      return false;
    }
  }
}
