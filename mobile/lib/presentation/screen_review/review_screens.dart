import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../controller/explore_controller.dart';
import '../../controller/review_controller.dart';
import '../../controller/session_controller.dart';
import '../../controller/trust_controller.dart';
import '../../models/data_models/models.dart';
import '../../repository/review_repository.dart';
import '../../services/application/media_picker.dart';
import '../../services/application/rules.dart';
import '../../utils/format.dart';
import '../../values/route_name.dart';
import '../common_components/review_card.dart';
import '../common_components/ui.dart';

ReviewController get _r => Get.find<ReviewController>();
ExploreController get _e => Get.find<ExploreController>();
SessionController get _s => Get.find<SessionController>();

class PostScreen extends StatelessWidget {
  const PostScreen({super.key});

  @override
  Widget build(BuildContext context) => Obx(() {
        if (_s.actor.userId <= 0) {
          return AppPage(current: RouteName.post, children: [
            Box(title: 'post_box_title'.tr, children: [
              Text('post_need_login'.tr),
              ActionButton('login_action'.tr, primary: false, onTap: () {
                _s.rememberTarget(RouteName.post, Get.arguments);
                Get.toNamed(RouteName.login);
              }),
            ]),
          ]);
        }
        return const _PostForm();
      });
}

class _PostForm extends StatefulWidget {
  const _PostForm();

  @override
  State<_PostForm> createState() => _PostFormState();
}

class _PostFormState extends State<_PostForm> {
  late int _place = Get.arguments is Map
      ? (Get.arguments as Map)['place'] as int
      : Get.arguments is int
          ? Get.arguments as int
          : _e.selected.id;
  final _body = TextEditingController();
  final _code = TextEditingController();
  int _s1 = 5, _s2 = 5, _s3 = 5;
  String _returning = 'yes', _proof = 'none';
  bool _sponsored = false, _sending = false;
  String? _photo, _evidence;
  // Một mã yêu cầu cho một lần soạn: gửi trùng chỉ tạo một bài.
  String _requestId = 'r${DateTime.now().microsecondsSinceEpoch}';
  Timer? _debounce;

  int get _version => _e.category(_e.byId(_place)?.categoryId ?? 0)?.version ?? 1;

  @override
  void initState() {
    super.initState();
    if (Get.arguments is Map) {
      _code.text = (Get.arguments as Map)['code'] as String;
      _proof = 'qr';
    }
    _loadDraft();
  }

  Future<void> _loadDraft() async {
    final d = await _r.repo.draft(_s.actor.userId, _place, _version);
    if (!mounted) return;
    setState(() {
      _body.text = d?['body'] as String? ?? '';
      _s1 = d?['s1'] as int? ?? 5;
      _s2 = d?['s2'] as int? ?? 5;
      _s3 = d?['s3'] as int? ?? 5;
    });
  }

  void _saveDraft() {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 500), _flush);
  }

  void _flush() {
    final user = _s.actor.userId;
    if (user <= 0 || _body.text.isEmpty) return;
    _r.repo.saveDraft(user, _place, _version, {'body': _body.text, 's1': _s1, 's2': _s2, 's3': _s3});
  }

  @override
  void dispose() {
    if (_debounce?.isActive ?? false) {
      _debounce!.cancel();
      _flush();
    }
    _body.dispose();
    _code.dispose();
    super.dispose();
  }

  Future<void> _publish() async {
    if (_sending) return;
    setState(() => _sending = true);
    _debounce?.cancel();
    final ok = await guard(() => _r.submit(
          ReviewInput(
            placeId: _place, s1: _s1, s2: _s2, s3: _s3, body: _body.text, returning: _returning, proof: _proof,
            qrCode: _code.text, sponsored: _sponsored, photo: _photo, evidence: _evidence,
          ),
          _requestId,
        ));
    if (!mounted) return;
    setState(() => _sending = false);
    if (!ok) return;
    _requestId = 'r${DateTime.now().microsecondsSinceEpoch}';
    _body.clear();
    _e.selectedId.value = _place;
    jump(RouteName.feed);
    toast('post_done'.tr);
  }

  Widget _rate(String label, String key, int value, ValueChanged<int> set) => Pick<int>(
        key: Key(key),
        label: label,
        value: value,
        items: {for (var i = 5; i >= 1; i--) i: 'n_stars'.trParams({'args1': '$i'})},
        onChanged: (v) {
          setState(() => set(v));
          _saveDraft();
        },
      );

  @override
  Widget build(BuildContext context) {
    final place = _e.byId(_place) ?? _e.selected;
    return AppPage(current: RouteName.post, children: [
      Box(title: 'post_title'.tr, children: [
        Pick<int>(
          value: _place,
          items: {for (final p in _e.places) p.id: p.name},
          onChanged: (v) {
            _flush();
            setState(() => _place = v);
            _loadDraft();
          },
        ),
        SmallButton('＋ ${'add_place'.tr}', onTap: () => Get.toNamed(RouteName.add)),
        const SizedBox(height: 8),
        Muted('product_label'.trParams({'args1': place.item})),
        const Divider(),
        _rate(_e.category(place.categoryId)?.criterion ?? '', 'rate1', _s1, (v) => _s1 = v),
        _rate('criterion_price'.tr, 'rate2', _s2, (v) => _s2 = v),
        _rate('criterion_service'.tr, 'rate3', _s3, (v) => _s3 = v),
        Muted('stars_preview'.trParams({'args1': Fmt.stars(reviewStars(_s1, _s2, _s3))})),
        const SizedBox(height: 10),
        Text('photo_label'.tr),
        Wrap(spacing: 8, children: [
          SmallButton('add_photo'.tr, onTap: () async {
            final path = await MediaPicker.pick();
            if (path != null && mounted) setState(() => _photo = path);
          }),
          if (_photo != null) PlainButton('remove_photo'.tr, onTap: () => setState(() => _photo = null)),
        ]),
        if (_photo != null)
          ClipRRect(borderRadius: BorderRadius.circular(16), child: Image.file(File(_photo!), height: 180, width: double.infinity, fit: BoxFit.cover)),
        const SizedBox(height: 10),
        TextField(
          key: const Key('body'),
          controller: _body,
          minLines: 4,
          maxLines: 6,
          onChanged: (_) => _saveDraft(),
          decoration: InputDecoration(hintText: 'body_hint'.tr),
        ),
        const SizedBox(height: 12),
        Pick<String>(
          value: _returning,
          items: {for (final k in ['yes', 'maybe', 'no']) k: 'returning_$k'.tr},
          onChanged: (v) => setState(() => _returning = v),
        ),
        Pick<String>(
          label: 'proof_label'.tr,
          value: _proof,
          items: {for (final k in ['none', 'checkin', 'invoice', 'qr']) k: 'proof_$k'.tr},
          onChanged: (v) => setState(() => _proof = v),
        ),
        if (_proof == 'qr') Field('qr_code_label'.tr, _code, number: true),
        if (_proof == 'invoice') ...[
          Muted('evidence_private'.tr),
          Wrap(spacing: 8, children: [
            SmallButton('add_evidence'.tr, onTap: () async {
              final path = await MediaPicker.pick();
              if (path != null && mounted) setState(() => _evidence = path);
            }),
            if (_evidence != null) Tag('evidence_attached'.tr),
          ]),
        ],
        Check('sponsored_label'.tr, value: _sponsored, onChanged: (v) => setState(() => _sponsored = v)),
        ActionButton('post_action'.tr, onTap: _sending ? null : _publish),
      ]),
    ]);
  }
}

class FeedScreen extends StatelessWidget {
  const FeedScreen({super.key});

  @override
  Widget build(BuildContext context) => AppPage(current: RouteName.feed, topBar: false, children: [
        H1('feed_title'.tr),
        HeroBox(title: 'Reviewer · Linh Chi', children: [
          Text('reviewer_stats'.tr),
          const SizedBox(height: 8),
          Obx(() => SmallButton(_r.following.value ? 'following_label'.tr : '＋ ${'follow_action'.tr}', onTap: _r.toggleFollow)),
        ]),
        Obx(() => Column(children: [for (final r in _r.feed) ReviewCard(r)])),
      ]);
}

class CommentScreen extends StatefulWidget {
  const CommentScreen({super.key});

  @override
  State<CommentScreen> createState() => _CommentScreenState();
}

class _CommentScreenState extends State<CommentScreen> {
  final Review _review = Get.arguments as Review;
  final _text = TextEditingController();

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AppPage(children: [
        Box(title: 'comment_title'.trParams({'args1': _review.author}), children: [
          Field('comment_label'.tr, _text),
          ActionButton('send_action'.tr, onTap: () async {
            if (await guard(() => _r.comment(_review.id, _text.text))) Get.back();
          }),
        ]),
      ]);
}

class MineScreen extends StatelessWidget {
  const MineScreen({super.key});

  @override
  Widget build(BuildContext context) => AppPage(children: [
        Obx(() {
          if (_r.mine.isEmpty) {
            return Box(title: 'mine_empty'.tr, children: [ActionButton('write_review'.tr, primary: false, onTap: () => jump(RouteName.post))]);
          }
          return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            for (final r in _r.mine) ...[
              if (r.hidden)
                Box(title: r.placeName, children: [
                  Tag('tag_hidden'.tr),
                  Text('hidden_reason'.trParams({'args1': r.hiddenReason})),
                  SmallButton('appeal_action'.tr, onTap: () => Get.toNamed(RouteName.report, arguments: r)),
                ])
              else
                ReviewCard(r),
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Wrap(spacing: 8, children: [
                  SmallButton('edit_review'.tr, onTap: () => Get.toNamed(RouteName.later, arguments: r.id)),
                  PlainButton('history_action'.tr, onTap: () async {
                    final rows = await _r.repo.history(r.id);
                    Get.dialog(AlertDialog(
                      title: Text('history_action'.tr),
                      content: SingleChildScrollView(
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          for (final v in rows)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 8),
                              child: Text('v${v['version']} · ★ ${Fmt.stars((v['stars'] as num).toDouble())}\n${v['body']}'),
                            ),
                        ]),
                      ),
                    ));
                  }),
                ]),
              ),
            ],
          ]);
        }),
      ]);
}

/// Đánh giá lại: cập nhật bài cũ, chọn lại điểm, giữ lịch sử.
class LaterScreen extends StatefulWidget {
  const LaterScreen({super.key});

  @override
  State<LaterScreen> createState() => _LaterScreenState();
}

class _LaterScreenState extends State<LaterScreen> {
  int? _id = Get.arguments as int?;
  final _text = TextEditingController();
  int _s1 = 0, _s2 = 0, _s3 = 0;

  @override
  void initState() {
    super.initState();
    _select(_id ?? _r.mine.where((r) => !r.hidden).firstOrNull?.id);
  }

  void _select(int? id) {
    final r = _r.mine.where((e) => e.id == id).firstOrNull;
    _id = r?.id;
    _s1 = r?.s1 ?? 0;
    _s2 = r?.s2 ?? 0;
    _s3 = r?.s3 ?? 0;
    _text.text = r?.body ?? '';
  }

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  Widget _rate(String label, int value, ValueChanged<int> set) => Pick<int>(
        label: label,
        value: value,
        items: {for (var i = 5; i >= 1; i--) i: 'n_stars'.trParams({'args1': '$i'})},
        onChanged: (v) => setState(() => set(v)),
      );

  @override
  Widget build(BuildContext context) {
    final review = _r.mine.where((e) => e.id == _id).firstOrNull;
    final cat = review == null ? 0 : _e.byId(review.placeId)?.categoryId ?? 0;
    return AppPage(children: [
      Box(title: 'later_title'.tr, children: [
        if (review == null) ...[
          Text('later_empty'.tr),
          ActionButton('write_review'.tr, primary: false, onTap: () => jump(RouteName.post)),
        ] else ...[
          Pick<int>(
            value: review.id,
            items: {for (final r in _r.mine.where((r) => !r.hidden)) r.id: r.placeName},
            onChanged: (v) => setState(() => _select(v)),
          ),
          Muted('remind_after'.trParams({
            'args1': reminderSchedule(cat).map((d) => d.inHours <= 24 ? '${d.inHours}h' : 'n_days'.trParams({'args1': '${d.inDays}'})).join(', ')
          })),
          const SizedBox(height: 8),
          _rate(review.criterion, _s1, (v) => _s1 = v),
          _rate('criterion_price'.tr, _s2, (v) => _s2 = v),
          _rate('criterion_service'.tr, _s3, (v) => _s3 = v),
          Field('later_question'.tr, _text, lines: 3),
          Material(
            type: MaterialType.transparency,
            child: Obx(() => SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text('remind_toggle'.tr),
                  value: _r.mine.isNotEmpty && _r.reminderOn(cat),
                  onChanged: (v) => _r.setReminder(cat, v),
                )),
          ),
          ActionButton('update_action'.tr, onTap: () async {
            final ok = await guard(() => _r.revise(review.id, s1: _s1, s2: _s2, s3: _s3, body: _text.text));
            if (!ok) return;
            jump(RouteName.feed);
            toast('saved_done'.tr);
          }),
        ],
      ]),
    ]);
  }
}

class AlertsScreen extends StatelessWidget {
  const AlertsScreen({super.key});

  @override
  Widget build(BuildContext context) => AppPage(children: [
        Obx(() {
          final reminders = _r.mine.where((r) => !r.hidden && _r.reminderOn(_e.byId(r.placeId)?.categoryId ?? 0));
          final openCases = Get.find<TrustController>().cases.where((c) => c.status != CaseStatus.resolved.name);
          return Menu([
            for (final r in reminders) ('alert_review_again'.trParams({'args1': r.placeName}), () => Get.toNamed(RouteName.later, arguments: r.id)),
            for (final r in _r.mine.where((r) => r.hidden)) ('alert_hidden'.trParams({'args1': r.placeName}), () => Get.toNamed(RouteName.mine)),
            for (final c in openCases) ('alert_case'.trParams({'args1': c.code, 'args2': 'case_${c.status}'.tr}), () => Get.toNamed(RouteName.cases)),
            ('alert_case_status'.tr, () => Get.toNamed(RouteName.cases)),
            ('alert_complete_kyc'.tr, () => Get.toNamed(RouteName.kyc)),
          ]);
        }),
      ]);
}
