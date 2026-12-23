import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../controller/app_controllers.dart';
import '../../controller/explore_controller.dart';
import '../../controller/session_controller.dart';
import '../../controller/trust_controller.dart';
import '../../configs/app_config.dart';
import '../../configs/app_figs.dart';
import '../../models/data_models/models.dart';
import '../../repository/plan_repository.dart';
import '../../repository/qr_repository.dart';
import '../../services/application/rules.dart';
import '../../utils/format.dart';
import '../../values/app_colors.dart';
import '../../values/route_name.dart';
import '../common_components/art.dart';
import '../common_components/place_card.dart';
import '../common_components/review_card.dart';
import '../common_components/ui.dart';

SessionController get _s => Get.find<SessionController>();
TrustController get _t => Get.find<TrustController>();
ExploreController get _e => Get.find<ExploreController>();

Future<void> _enterRole(Role role, String route) async {
  if (!_s.enterDemoRole(role)) return;
  await reloadAll();
  Get.toNamed(route);
}

class MeScreen extends StatelessWidget {
  const MeScreen({super.key});

  @override
  Widget build(BuildContext context) => AppPage(current: RouteName.me, topBar: false, children: [
        Obx(() {
          final user = _s.user.value;
          return HeroBox(title: user?.name ?? 'guest_name'.tr, children: [
            Text('${user == null ? 'guest_mode'.tr : 'signed_in'.tr} · ${'kyc_status_${user?.kycStatus ?? 'none'}'.tr}'),
            const SizedBox(height: 10),
            user == null
                ? SmallButton('login_action'.tr, onTap: () {
                    _s.rememberTarget(RouteName.me);
                    Get.toNamed(RouteName.phone);
                  })
                : SmallButton('verify_ekyc'.tr, onTap: () => Get.toNamed(RouteName.kyc)),
          ]);
        }),
        Obx(() => Menu([
              ('♡ ${'saved_label'.tr}', () => Get.toNamed(RouteName.saved)),
              ('menu_mine'.tr, () => Get.toNamed(RouteName.mine)),
              ('menu_scan'.tr, () => Get.toNamed(RouteName.scan)),
              ('alerts_title'.tr, () => Get.toNamed(RouteName.alerts)),
              ('menu_cases'.tr, () => Get.toNamed(RouteName.cases)),
              ('menu_plan'.trParams({'args1': _planName()}), () => Get.toNamed(RouteName.plans)),
              ('privacy_title'.tr, () => Get.toNamed(RouteName.privacy)),
              if (AppFigs.isShowTestOption) ('menu_biz'.tr, () => _enterRole(Role.owner, RouteName.biz)),
              if (AppFigs.isShowTestOption) ('menu_admin'.tr, () => _enterRole(Role.admin, RouteName.admin)),
              if (_s.user.value != null) ('logout_action'.tr, () async {
                await _s.signOut();
                _e.reset();
                await reloadAll();
                jump(RouteName.welcome);
              }),
            ])),
        WideButton('replay_splash'.tr, onTap: () async {
          await _s.replayIntro();
          jump(RouteName.splash);
        }),
      ]);

  String _planName() => userPlans.firstWhereOrNull((p) => p.code == _t.plan.value)?.name ?? 'Free';
}

class PrivacyScreen extends StatelessWidget {
  const PrivacyScreen({super.key});

  @override
  Widget build(BuildContext context) => AppPage(children: [
        Box(title: 'privacy_title'.tr, children: [
          Text('privacy_body'.tr),
          ActionButton('logout_session'.tr, primary: false, onTap: () async {
            await _s.signOut();
            _e.reset();
            await reloadAll();
            jump(RouteName.welcome);
          }),
        ]),
      ]);
}

class KycScreen extends StatefulWidget {
  const KycScreen({super.key});

  @override
  State<KycScreen> createState() => _KycScreenState();
}

class _KycScreenState extends State<KycScreen> {
  bool _agree = false;

  @override
  Widget build(BuildContext context) => Obx(() {
        final user = _s.user.value;
        if (user == null) {
          return AppPage(children: [ActionButton('login_to_verify'.tr, primary: false, onTap: () => Get.toNamed(RouteName.login))]);
        }
        return AppPage(children: [
          Box(title: 'kyc_title'.tr, children: [
            if (user.kycStatus == 'pending' || user.kycStatus == 'approved') ...[
              Text('kyc_status_${user.kycStatus}'.tr),
              if (user.kycStatus == 'approved') Tag('tag_identified'.tr),
              ActionButton('withdraw_kyc'.tr, primary: false, onTap: () => guard(_t.withdrawKyc)),
            ] else ...[
              if (user.kycStatus != 'none') ...[
                Tag('kyc_status_${user.kycStatus}'.tr),
                Text('reason_value'.trParams({'args1': user.kycNote})),
                const SizedBox(height: 8),
              ],
              Text('kyc_purpose'.tr),
              const SizedBox(height: 6),
              Muted('kyc_data'.trParams({'args1': AppConfig.consentVersion})),
              Check('kyc_agree'.tr, value: _agree, onChanged: (v) => setState(() => _agree = v)),
              Wrap(spacing: 8, children: [
ActionButton('continue_action'.tr, onTap: () => _agree ? Get.toNamed(RouteName.face) : toast('err_need_consent'.tr)),
              ActionButton('skip_action'.tr, primary: false, onTap: () => Get.back()),
]),
            ],
          ]),
        ]);
      });
}

class FaceScreen extends StatelessWidget {
  const FaceScreen({super.key});

  @override
  Widget build(BuildContext context) => AppPage(children: [
        const _Frame(child: Art(1)),
        Box(title: 'face_title'.tr, children: [
          Text('face_ocr'.trParams({'args1': _s.user.value?.name ?? ''})),
          Muted('face_note'.tr),
          Wrap(spacing: 8, children: [
ActionButton('face_check'.tr, onTap: () async {
            if (!await guard(() => _t.submitKyc(true))) return;
            Get.back();
            toast('face_done'.tr);
          }),
          ActionButton('retake_action'.tr, primary: false, onTap: () => Get.back()),
]),
        ]),
      ]);
}

class _Frame extends StatelessWidget {
  const _Frame({required this.child, this.color = AppColors.frame});
  final Widget child;
  final Color color;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 18),
        child: CustomPaint(
          foregroundPainter: const _DashedBorder(),
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 24),
            decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(22)),
            child: child,
          ),
        ),
      );
}

class _DashedBorder extends CustomPainter {
  const _DashedBorder();

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = AppColors.frameBorder
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    final path = Path()..addRRect(RRect.fromRectAndRadius((Offset.zero & size).deflate(1), const Radius.circular(21)));
    for (final m in path.computeMetrics()) {
      for (var d = 0.0; d < m.length; d += 9) {
        canvas.drawPath(m.extractPath(d, d + 6), paint);
      }
    }
  }

  @override
  bool shouldRepaint(_DashedBorder old) => false;
}

class ScanScreen extends StatefulWidget {
  const ScanScreen({super.key});

  @override
  State<ScanScreen> createState() => _ScanScreenState();
}

class _ScanScreenState extends State<ScanScreen> {
  final _input = TextEditingController();
  Widget? _result;

  @override
  void dispose() {
    _input.dispose();
    super.dispose();
  }

  /// Phân loại QR địa điểm / mã sản phẩm / QR giao dịch; nguồn lạ chỉ hiển thị, không tự mở.
  Future<void> _check() async {
    final v = _input.text.trim();
    Widget result;
    final trust = RegExp(r'^TM-(\d+)$', caseSensitive: false).firstMatch(v);
    if (trust != null) {
      final p = _e.byId(int.parse(trust.group(1)!) - 999);
      result = p == null ? Text('err_qr_notFound'.tr) : Column(children: [Muted('scan_place_note'.tr), PlaceCard(p)]);
    } else if (RegExp(r'^\d{6}$').hasMatch(v)) {
      final status = await _t.qr.status(v);
      final tx = await _t.qr.find(v);
      if (status != QrStatus.ok || tx == null) {
        result = Column(children: [
          Text('err_qr_${status.name}'.tr),
          SmallButton('post_normal'.tr, onTap: () => jump(RouteName.post)),
        ]);
      } else {
        final p = _e.byId(tx.placeId)!;
        result = Column(children: [
          Text('scan_tx'.trParams({'args1': p.name, 'args2': Fmt.money(tx.amount)})),
          ActionButton('confirm_tx'.tr, onTap: () {
            final args = {'place': tx.placeId, 'code': tx.code};
            if (!needLogin(returnTo: RouteName.post, args: args)) Get.toNamed(RouteName.post, arguments: args);
          }),
        ]);
      }
    } else if (RegExp(r'^\d{8,14}$').hasMatch(v)) {
      result = SmallButton('scan_open_product'.tr, onTap: () => Get.toNamed(RouteName.product));
    } else if (v.isEmpty) {
      result = Text('err_qr_notFound'.tr);
    } else {
      result = Text('scan_unknown'.trParams({'args1': v.contains('://') ? 'scan_type_link'.tr : 'scan_type_text'.tr, 'args2': v}));
    }
    if (mounted) setState(() => _result = result);
  }

  @override
  Widget build(BuildContext context) => AppPage(children: [
        H1('scan_title'.tr),
        _Frame(
          color: AppColors.scanBg,
          child: Column(children: [
            const Text('▦', style: TextStyle(fontSize: 94, color: Colors.white, height: 1)),
            const SizedBox(height: 8),
            Text('scan_frame'.tr, style: const TextStyle(color: Colors.white, fontSize: 14)),
          ]),
        ),
        Box(title: 'scan_box_title'.tr, children: [
          Text('scan_box_desc'.tr),
          const SizedBox(height: 8),
          Wrap(spacing: 8, runSpacing: 8, children: [
            SmallButton('scan_barcode'.tr, onTap: () => Get.toNamed(RouteName.product)),
            SmallButton('Trust ID TM-1001', onTap: () => openPlace(AppConfig.demoOwnerPlaceId)),
            SmallButton('scan_tx_qr'.tr, onTap: () {
              _e.selectedId.value = AppConfig.demoOwnerPlaceId;
              jump(RouteName.post);
            }),
          ]),
          const SizedBox(height: 12),
          Field('scan_manual'.tr, _input),
          SmallButton('check_action'.tr, onTap: _check),
          if (_result != null) Padding(padding: const EdgeInsets.only(top: 12), child: _result),
        ]),
      ]);
}

class ProductScreen extends StatelessWidget {
  const ProductScreen({super.key});

  @override
  Widget build(BuildContext context) => AppPage(children: [
        Obx(() {
          final p = _e.byId(AppConfig.demoOwnerPlaceId)!;
          return Box(title: '${p.item} · ${p.price}k', children: [Text('product_note'.tr), PlaceCard(p)]);
        }),
      ]);
}

class PlansScreen extends StatefulWidget {
  const PlansScreen({super.key});

  @override
  State<PlansScreen> createState() => _PlansScreenState();
}

class _PlansScreenState extends State<PlansScreen> {
  String? _tier;

  String _label(Plan p) =>
      p.price == 0 ? p.name : '${p.name} · ${Fmt.money(p.price)}/${p.months == 12 ? 'per_year'.tr : 'per_month'.tr}';

  @override
  Widget build(BuildContext context) => Obx(() {
        final business = _s.role.value == Role.owner;
        final plans = business ? businessPlans : userPlans;
        final current = plans.firstWhereOrNull((p) => p.code == _t.plan.value) ?? plans.first;
        final tier = plans.firstWhere((p) => p.code == (_tier ?? plans[1].code), orElse: () => plans[1]);
        final expires = _t.planExpires.value;
        return AppPage(children: [
          Box(title: 'upgrade_title'.trParams({'args1': current.name}), children: [
            Text(business ? 'plan_business_desc'.tr : 'plan_user_desc'.tr),
            if (expires != null)
              Muted((_t.planRenews.value ? 'plan_expires' : 'plan_no_renew').trParams({'args1': Fmt.date(expires)})),
            const SizedBox(height: 10),
            Pick<String>(value: tier.code, items: {for (final p in plans) p.code: _label(p)}, onChanged: (v) => setState(() => _tier = v)),
            Muted('plan_terms'.tr),
            ActionButton('view_order'.tr, onTap: () async {
              if (needLogin()) return;
              if (tier.price == 0) return toast('plan_free_note'.tr);
              if (tier.code == _t.plan.value) return toast('plan_current_note'.tr);
              var id = 0;
              if (await guard(() async => id = await _t.createOrder(tier))) {
                Get.toNamed(RouteName.pay, arguments: (id, _label(tier)));
              }
            }),
            if (current.price > 0 && _t.planRenews.value)
              ActionButton('cancel_plan'.tr, primary: false, onTap: () => guard(_t.stopRenewal)),
          ]),
        ]);
      });
}

class PayScreen extends StatelessWidget {
  const PayScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final (id, label) = Get.arguments as (int, String);
    return AppPage(children: [
      Box(title: 'pay_title'.tr, children: [
        Text(label),
        const SizedBox(height: 8),
        Text('pay_note'.tr),
        Wrap(spacing: 8, children: [
ActionButton('confirm_action'.tr, onTap: () async {
          if (!await guard(() => _t.confirmOrder(id))) return;
          if (_s.role.value == Role.owner) {
            Get.offNamedUntil(RouteName.biz, (r) => r.settings.name != RouteName.plans && r.settings.name != RouteName.pay && r.settings.name != RouteName.biz);
          } else {
            jump(RouteName.me);
          }
          toast('pay_done'.tr);
        }),
        ActionButton('cancel_action'.tr, primary: false, onTap: () async {
          await _t.cancelOrder(id);
          Get.back();
        }),
]),
      ]),
    ]);
  }
}

class ReportScreen extends StatefulWidget {
  const ReportScreen({super.key});

  @override
  State<ReportScreen> createState() => _ReportScreenState();
}

class _ReportScreenState extends State<ReportScreen> {
  final Review? _review = Get.arguments is Review ? Get.arguments as Review : null;
  late final Place _place =
      _e.byId(_review?.placeId ?? (Get.arguments is int ? Get.arguments as int : _e.selectedId.value)) ?? _e.selected;
  final _description = TextEditingController();
  final _wish = TextEditingController();
  late final _evidence = TextEditingController(text: 'evidence_default'.tr);
  late String _reason = _review == null ? 'service' : 'content';

  @override
  void dispose() {
    for (final c in [_description, _wish, _evidence]) {
      c.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AppPage(children: [
        Box(title: 'report_title'.trParams({'args1': _place.name}), children: [
          if (_review != null) Muted('report_post_ref'.trParams({'args1': '${_review.id}', 'args2': _review.author})),
          Pick<String>(
            label: 'reason_label'.tr,
            value: _reason,
            items: {for (final k in ['service', 'content', 'price', 'info']) k: 'reason_$k'.tr},
            onChanged: (v) => setState(() => _reason = v),
          ),
          TextField(key: const Key('reportBody'), controller: _description, minLines: 3, maxLines: 5, decoration: InputDecoration(hintText: 'report_hint'.tr)),
          const SizedBox(height: 12),
          Field('wish_label'.tr, _wish),
          Field('evidence_label'.tr, _evidence),
          Muted('evidence_mask'.tr),
          ActionButton('send_report'.tr, onTap: () async {
            if (needLogin()) return;
            final ok = await guard(() => _t.report(
                  placeId: _place.id, reason: _reason, description: _description.text, wish: _wish.text, evidence: _evidence.text, reviewId: _review?.id,
                ));
            if (ok) Get.offNamed(RouteName.cases);
          }),
        ]),
      ]);
}

class CasesScreen extends StatelessWidget {
  const CasesScreen({super.key});

  @override
  Widget build(BuildContext context) => AppPage(children: [
        H1('cases_title'.tr),
        Obx(() {
          final role = _s.role.value;
          final create = role == Role.member || role == Role.guest
              ? ActionButton('create_report'.tr, primary: false, onTap: () {
                  if (!needLogin()) Get.toNamed(RouteName.report);
                })
              : const SizedBox.shrink();
          if (_t.cases.isEmpty) {
            return Wrap(spacing: 4, crossAxisAlignment: WrapCrossAlignment.center, children: [
              Padding(padding: const EdgeInsets.only(top: 8), child: Text('cases_empty'.tr)),
              create,
            ]);
          }
          return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            for (final c in _t.cases) _CaseCard(c, role, key: ValueKey('${c.id}-${c.status}')),
            create,
          ]);
        }),
      ]);
}

class _CaseCard extends StatefulWidget {
  const _CaseCard(this.ticket, this.role, {super.key});
  final CaseTicket ticket;
  final Role role;

  @override
  State<_CaseCard> createState() => _CaseCardState();
}

class _CaseCardState extends State<_CaseCard> {
  final _note = TextEditingController();

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  Widget _action(String label, CaseStatus to, {bool primary = false}) => SmallButton(label.tr,
      primary: primary, onTap: () => guard(() => _t.transit(widget.ticket.id, to, _note.text)));

  @override
  Widget build(BuildContext context) {
    final c = widget.ticket;
    final status = CaseStatus.values.byName(c.status);
    final actions = switch (widget.role) {
      Role.admin => [
          if (canTransit(status, CaseStatus.waitingReply, Role.admin)) _action('forward_to_place', CaseStatus.waitingReply),
          if (canTransit(status, CaseStatus.needInfo, Role.admin)) _action('ask_more', CaseStatus.needInfo),
          if (canTransit(status, CaseStatus.decided, Role.admin)) _action('decide_action', CaseStatus.decided),
        ],
      Role.owner => [
          if (canTransit(status, CaseStatus.waitingConfirm, Role.owner)) _action('send_to_customer', CaseStatus.waitingConfirm, primary: true),
        ],
      Role.member => [
          if (canTransit(status, CaseStatus.resolved, Role.member)) _action('mark_resolved', CaseStatus.resolved, primary: true),
          if (canTransit(status, CaseStatus.appealed, Role.member)) _action('appeal_action', CaseStatus.appealed),
          if (canTransit(status, CaseStatus.pendingCheck, Role.member)) _action('send_more', CaseStatus.pendingCheck, primary: true),
        ],
      Role.guest => const <Widget>[],
    };
    return Box(children: [
      Wrap(spacing: 8, children: [
        Text('${c.code} · ${c.placeName}', style: const TextStyle(fontWeight: FontWeight.w700)),
        Tag('case_${c.status}'.tr),
      ]),
      if (c.reviewId != null) Muted('case_post_ref'.trParams({'args1': '${c.reviewId}'})),
      if (c.parentId != null) Muted('case_parent'.trParams({'args1': 'VV-${1000 + c.parentId!}'})),
      const SizedBox(height: 6),
      Text('${'reason_${c.reason}'.tr}: ${c.description}'),
      if (c.wish.isNotEmpty) Muted('${'wish_label'.tr}: ${c.wish}'),
      if (c.evidence.isNotEmpty) Muted('${'evidence_label'.tr}: ${c.evidence}'),
      const Divider(),
      for (final ev in c.events)
        Muted('${Fmt.dateTime(ev.at)} · ${'role_${ev.role}'.tr} · ${'case_${ev.status}'.tr}${ev.note.isEmpty ? '' : ' — ${ev.note}'}'),
      if (actions.isNotEmpty) ...[
        const SizedBox(height: 8),
        TextField(key: Key('note${c.id}'), controller: _note, decoration: InputDecoration(hintText: 'note_hint'.tr)),
        const SizedBox(height: 8),
        Wrap(spacing: 8, runSpacing: 8, children: actions),
      ],
    ]);
  }
}
