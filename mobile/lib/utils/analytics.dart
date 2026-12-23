import 'dart:async';

import 'package:dsp_base/dsp_base.dart';
import 'package:flutter/foundation.dart';
import 'package:get/get.dart';

typedef AnalyticsSink = void Function(String name, Map<String, Object>? parameters);

/// Cổng analytics duy nhất. Không gửi dữ liệu cá nhân, tham số chỉ là chuỗi.
/// Danh sách event: docs/analytics_spec.md.
class Analytics {
  Analytics._();

  static final RegExp _valid = RegExp(r'^[A-Za-z][A-Za-z0-9_]{0,39}$');

  static AnalyticsSink sink = _toFirebase;

  static bool isValidEventName(String name) =>
      _valid.hasMatch(name) && !const ['firebase_', 'google_', 'ga_'].any(name.startsWith);

  static void _log(String name, [Map<String, Object>? params]) {
    final ok = isValidEventName(name) && (params?.values.every((v) => v is String) ?? true);
    assert(ok, 'Invalid analytics event: $name');
    if (!ok) return;
    try {
      sink(name, params);
    } catch (e) {
      debugPrint('Analytics($name) failed: $e');
    }
  }

  static void _toFirebase(String name, Map<String, Object>? params) {
    if (!DspFirebaseService.isCoreReady || !Get.isRegistered<DspAnalytics>()) return;
    unawaited(DspAnalytics.to.log(DspAnalyticsEvent(name, params)).catchError((Object e) {
      debugPrint('Analytics($name) failed: $e');
    }));
  }

  static void screenView(String route) => _log('screen_view', {'screen_name': route});
  static void reviewPosted(String proof) => _log('review_posted', {'proof': proof});
  static void reportSent() => _log('report_sent');
  static void searched(bool hasResult) => _log('search', {'has_result': '$hasResult'});
}
