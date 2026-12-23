import 'package:flutter/widgets.dart';
import 'package:get/get.dart';

/// Observer vòng đời duy nhất.
class AppLifecycleService extends GetxService with WidgetsBindingObserver {
  final List<VoidCallback> _onResumed = [];

  @override
  void onInit() {
    super.onInit();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void onClose() {
    WidgetsBinding.instance.removeObserver(this);
    super.onClose();
  }

  void addResumedListener(VoidCallback l) => _onResumed.add(l);
  void removeResumedListener(VoidCallback l) => _onResumed.remove(l);

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) return;
    for (final l in List<VoidCallback>.of(_onResumed)) {
      l();
    }
  }
}
