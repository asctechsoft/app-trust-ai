import 'package:dsp_base/dsp_base.dart';
import 'package:get/get.dart';

import '../../configs/app_config.dart';
import '../../configs/app_figs.dart';
import '../../utils/app_log.dart';

/// Firebase qua dsp_base (core + App Check + Crashlytics + Analytics). Không bật quảng cáo.
/// Có timeout và không ném lỗi: hỏng thì app vẫn chạy.
class FirebaseBootstrap {
  FirebaseBootstrap._();

  static Future<void> init() async {
    try {
      final service = Get.put(DspFirebaseService(), permanent: true);
      final ok = await service
          .start(appCheckDebugProvider: !AppFigs.isProduct)
          .timeout(AppConfig.startupTimeout);
      if (ok) Get.put(DspAnalytics(), permanent: true);
    } catch (e, st) {
      AppLog.error('firebase init failed', e, st);
    }
  }
}
