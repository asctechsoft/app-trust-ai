import 'package:get/get.dart';

import '../configs/pref_const.dart';
import '../configs/pref_defaults.dart';
import '../models/data_models/models.dart';
import '../repository/review_repository.dart';
import '../services/application/rules.dart';
import '../services/storage/pref_store.dart';
import '../utils/analytics.dart';
import 'explore_controller.dart';
import 'session_controller.dart';

/// Bài đánh giá, bảng tin, bản nháp, nhắc lại.
class ReviewController extends GetxController {
  ReviewController(this.repo, this.session, this.explore);
  final ReviewRepository repo;
  final SessionController session;
  final ExploreController explore;

  final RxList<Review> feed = <Review>[].obs;
  final RxList<Review> mine = <Review>[].obs;
  final RxList<Review> all = <Review>[].obs; // gồm bài ẩn, chỉ cho admin
  final RxBool following = false.obs;

  Future<void> load() async {
    final a = session.actor;
    following.value = PrefStore.getBool(PrefConst.following, PrefDefaults.following);
    feed.assignAll(await repo.list(viewerId: a.userId));
    mine.assignAll(a.userId > 0 ? await repo.list(viewerId: a.userId, authorId: a.userId) : const []);
    all.assignAll(a.role == Role.admin ? await repo.moderationList(a) : const []);
  }

  Future<void> _refresh() async {
    await load();
    await explore.load();
  }

  Future<int> submit(ReviewInput input, String requestId) async {
    final id = await repo.submit(session.actor, input, requestId);
    Analytics.reviewPosted(input.proof);
    await _refresh();
    return id;
  }

  Future<void> revise(int id, {required int s1, required int s2, required int s3, required String body, String? returning}) async {
    await repo.revise(session.actor, id, s1: s1, s2: s2, s3: s3, body: body, returning: returning);
    await _refresh();
  }

  Future<void> toggleHelpful(int id) async {
    await repo.toggleHelpful(session.actor, id);
    await load();
  }

  Future<void> comment(int id, String body) async {
    await repo.comment(session.actor, id, body);
    await load();
  }

  Future<void> setHidden(int id, bool hidden, String reason) async {
    await repo.setHidden(session.actor, id, hidden, reason);
    await _refresh();
  }

  Future<void> toggleFollow() async {
    following.value = !following.value;
    await PrefStore.setBool(PrefConst.following, following.value);
  }

  bool reminderOn(int categoryId) =>
      !PrefStore.getBool('${PrefConst.remindOffPrefix}$categoryId', PrefDefaults.remindOff);

  Future<void> setReminder(int categoryId, bool on) async {
    await PrefStore.setBool('${PrefConst.remindOffPrefix}$categoryId', !on);
    mine.refresh();
  }
}
