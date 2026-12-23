import 'package:get/get.dart';

import 'analytics.dart';

/// `screen_view` cho mọi route có tên, gắn vào routingCallback.
class RouteAnalytics {
  RouteAnalytics._();

  static String? _last;

  static void onRouting(Routing? routing) {
    if (routing == null || routing.isBottomSheet == true || routing.isDialog == true) return;
    final route = routing.current;
    if (route.isEmpty || route == _last) return;
    _last = route;
    Analytics.screenView(route);
  }
}
