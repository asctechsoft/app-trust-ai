import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../configs/app_config.dart';
import '../../controller/app_controllers.dart';
import '../../controller/explore_controller.dart';
import '../../controller/review_controller.dart';
import '../../controller/session_controller.dart';
import '../../controller/trust_controller.dart';
import '../../models/data_models/models.dart';
import '../../repository/plan_repository.dart';
import '../../services/application/rules.dart';
import '../../utils/format.dart';
import '../../values/route_name.dart';
import '../common_components/review_card.dart';
import '../common_components/ui.dart';

TrustController get _t => Get.find<TrustController>();
ExploreController get _e => Get.find<ExploreController>();

Place get _branch => _e.byId(AppConfig.demoOwnerPlaceId)!;
String get _kybStatus => _t.kyb['kyb_status'] as String? ?? 'none';

class BizScreen extends StatelessWidget {
  const BizScreen({super.key});

  @override
  Widget build(BuildContext context) => RoleGate(
        role: Role.owner,
        builder: (context) => Obx(() {
          final p = _branch;
          final plan = businessPlans.firstWhereOrNull((e) => e.code == _t.plan.value)?.name ?? 'Free';
          return DemoRoleScope(child: AppPage(current: RouteName.me, children: [
            HeroBox(title: '${p.icon} ${p.name}', children: [
              Text('${p.trustId} · ${'kyb_status_$_kybStatus'.tr}'),
              const SizedBox(height: 10),
              SmallButton('create_tx_qr'.tr, onTap: () => Get.toNamed(RouteName.qr)),
            ]),
            Box(title: 'biz_stats_title'.tr, children: [
              Text('biz_stats'.trParams({'args1': p.rating == null ? 'place_new'.tr : Fmt.stars(p.rating!)}),
                  style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700)),
              const SizedBox(height: 8),
              const LinearProgressIndicator(value: .82),
              const SizedBox(height: 8),
              Text('biz_insight'.tr),
            ]),
            Menu([
              ('menu_kyb'.tr, () => Get.toNamed(RouteName.kyb)),
              ('menu_products'.tr, () => Get.toNamed(RouteName.edit)),
              ('menu_customer_cases'.tr, () => Get.toNamed(RouteName.cases)),
              ('menu_manage_reviews'.tr, () => Get.toNamed(RouteName.manage)),
              ('menu_plan'.trParams({'args1': plan}), () => Get.toNamed(RouteName.plans)),
              ('leave_demo_role'.tr, () async {
                Get.find<SessionController>().leaveDemoRole();
                await reloadAll();
                Get.offAllNamed(RouteName.me);
              }),
            ]),
          ]));
        }),
      );
}

class KybScreen extends StatefulWidget {
  const KybScreen({super.key});

  @override
  State<KybScreen> createState() => _KybScreenState();
}

class _KybScreenState extends State<KybScreen> {
  String _type = 'household';
  late final _name = TextEditingController(text: _branch.name);
  final _reg = TextEditingController(text: '000•••');
  late final _address = TextEditingController(text: _branch.address);
  final _rep = TextEditingController();
  bool _paper = false, _owner = false;

  @override
  void dispose() {
    for (final c in [_name, _reg, _address, _rep]) {
      c.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => RoleGate(
        role: Role.owner,
        builder: (context) => Obx(() {
          final status = _kybStatus;
          final note = _t.kyb['kyb_note'] as String? ?? '';
          return AppPage(children: [
            Box(title: 'kyb_title'.tr, children: [
              if (status == 'pending' || status == 'approved') ...[
                Text('kyb_status_$status'.tr),
                Muted(_t.kyb['kyb_data'] as String? ?? ''),
              ] else ...[
                if (status != 'none') ...[Tag('kyb_status_$status'.tr), Text('reason_value'.trParams({'args1': note})), const SizedBox(height: 8)],
                Muted('kyb_intro'.tr),
                const SizedBox(height: 10),
                Pick<String>(
                  label: 'kyb_type'.tr,
                  value: _type,
                  items: {for (final k in ['household', 'company', 'online']) k: 'kyb_type_$k'.tr},
                  onChanged: (v) => setState(() => _type = v),
                ),
                Field('kyb_trade_name'.tr, _name),
                Field('kyb_reg_no'.tr, _reg),
                Field('address_label'.tr, _address),
                Field('kyb_representative'.tr, _rep),
                Check('kyb_attach'.tr, value: _paper, onChanged: (v) => setState(() => _paper = v)),
                Check('kyb_confirm_rep'.tr, value: _owner, onChanged: (v) => setState(() => _owner = v)),
                WideButton('submit_profile'.tr, onTap: () => guard(() => _t.submitKyb(
                      '${'kyb_type_$_type'.tr} · ${_name.text} · ${_reg.text} · ${_address.text} · ${_rep.text}',
                      representative: _owner,
                      document: _paper,
                    ))),
              ],
            ]),
          ]);
        }),
      );
}

class EditScreen extends StatefulWidget {
  const EditScreen({super.key});

  @override
  State<EditScreen> createState() => _EditScreenState();
}

class _EditScreenState extends State<EditScreen> {
  late final _name = TextEditingController(text: _branch.item);
  late final _cost = TextEditingController(text: '${_branch.price}');
  late final _unit = TextEditingController(text: _branch.unit);
  List<Map<String, Object?>> _history = const [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final h = await _e.repo.priceHistory(AppConfig.demoOwnerPlaceId);
    if (mounted) setState(() => _history = h);
  }

  @override
  void dispose() {
    for (final c in [_name, _cost, _unit]) {
      c.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => RoleGate(
        role: Role.owner,
        builder: (context) => AppPage(children: [
          Box(title: 'edit_title'.tr, children: [
            Field('product_name'.tr, _name),
            Field('cost_label'.tr, _cost, number: true),
            Field('unit_label'.tr, _unit),
            WideButton('save_action'.tr, onTap: () async {
              if (!await guard(() => _t.updatePrice(_name.text, int.tryParse(_cost.text) ?? 0, _unit.text))) return;
              await _load();
              toast('saved_done'.tr);
            }),
          ]),
          if (_history.isNotEmpty)
            Box(title: 'price_history'.tr, children: [
              for (final h in _history)
                Muted('${Fmt.dateTime(DateTime.fromMillisecondsSinceEpoch(h['effective_at'] as int))} · ${h['item']} · ${h['price']}k/${h['unit']}'),
            ]),
        ]),
      );
}

/// Chủ cơ sở chỉ phản hồi; không sửa sao, không xóa bài khách.
class ManageScreen extends StatelessWidget {
  const ManageScreen({super.key});

  @override
  Widget build(BuildContext context) => RoleGate(
        role: Role.owner,
        builder: (context) => AppPage(children: [
          H1('menu_manage_reviews'.tr),
          Muted('manage_note'.tr),
          const SizedBox(height: 10),
          Obx(() => Column(children: [
                for (final r in Get.find<ReviewController>().feed.where((r) => r.placeId == AppConfig.demoOwnerPlaceId)) ReviewCard(r),
              ])),
        ]),
      );
}

class QrScreen extends StatefulWidget {
  const QrScreen({super.key});

  @override
  State<QrScreen> createState() => _QrScreenState();
}

class _QrScreenState extends State<QrScreen> {
  final _amount = TextEditingController(text: '100000');
  QrTransaction? _tx;

  @override
  void dispose() {
    _amount.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => RoleGate(
        role: Role.owner,
        builder: (context) => AppPage(children: [
          Box(title: 'qr_title'.tr, children: [
            Field('qr_amount'.tr, _amount, number: true),
            WideButton('create_code'.tr, onTap: () async {
              if (!await guard(() => _t.createQr(int.tryParse(_amount.text) ?? 0))) return;
              final tx = await _t.qr.find(_t.lastQr.value);
              if (mounted) setState(() => _tx = tx);
            }),
            if (_tx != null) ...[
              const SizedBox(height: 12),
              SelectableText('▦ ${_tx!.code} · ${Fmt.money(_tx!.amount)}', key: const Key('qrCode'), style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w700)),
              Muted('qr_expires'.trParams({'args1': Fmt.dateTime(_tx!.expiresAt)})),
              WideButton('act_as_customer'.tr, primary: false, onTap: () async {
                final code = _tx!.code;
                Get.find<SessionController>().leaveDemoRole();
                await reloadAll();
                Get.offAllNamed(RouteName.post, arguments: {'place': AppConfig.demoOwnerPlaceId, 'code': code});
              }),
            ],
          ]),
        ]),
      );
}
