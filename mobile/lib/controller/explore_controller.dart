import 'package:get/get.dart';

import '../configs/pref_const.dart';
import '../configs/pref_defaults.dart';
import '../models/data_models/models.dart';
import '../repository/place_repository.dart';
import '../services/application/rules.dart';
import '../services/storage/pref_store.dart';
import '../utils/analytics.dart';
import 'session_controller.dart';

/// Cơ sở, tìm kiếm, bản đồ, lưu.
class ExploreController extends GetxController {
  ExploreController(this.repo, this.session);
  final PlaceRepository repo;
  final SessionController session;

  final RxList<Place> places = <Place>[].obs;
  final RxList<Category> categories = <Category>[].obs;
  final RxSet<int> saved = <int>{}.obs;
  final Rx<PlaceFilter> filter = const PlaceFilter().obs;
  final RxInt selectedId = 1.obs;
  final RxDouble zoom = 1.0.obs;

  Future<void> load() async {
    categories.assignAll(await repo.categories());
    places.assignAll(await repo.places());
    saved.assignAll(await repo.savedIds(session.actor.userId));
  }

  Place? byId(int id) => places.firstWhereOrNull((p) => p.id == id);
  Place get selected => byId(selectedId.value) ?? places.first;
  String categoryName(int id) => categories.firstWhereOrNull((c) => c.id == id)?.name ?? '';
  Category? category(int id) => categories.firstWhereOrNull((c) => c.id == id);

  List<Place> get results =>
      filter.value.apply(places, {for (final c in categories) c.id: c.name});

  void search(String q) {
    filter.value = filter.value.copyWith(query: q.trim());
    if (q.trim().isNotEmpty) Analytics.searched(results.isNotEmpty);
  }

  void explore(int categoryId) {
    filter.value = filter.value.copyWith(categoryId: categoryId, query: '');
    zoom.value = 1;
  }

  /// Đặt lại điều kiện, giữ khu vực đã chọn.
  void reset() {
    filter.value = const PlaceFilter();
    zoom.value = 1;
  }

  Future<void> toggleSaved(int placeId) async {
    session.actor.requireLogin();
    final on = !saved.contains(placeId);
    await repo.setSaved(session.actor.userId, placeId, on);
    on ? saved.add(placeId) : saved.remove(placeId);
  }

  String get collectionName =>
      PrefStore.getString('${PrefConst.collectionPrefix}${session.actor.userId}', PrefDefaults.collection);

  Future<void> renameCollection(String name) async {
    if (name.trim().isEmpty) return;
    await PrefStore.setString('${PrefConst.collectionPrefix}${session.actor.userId}', name.trim());
    saved.refresh();
  }
}
