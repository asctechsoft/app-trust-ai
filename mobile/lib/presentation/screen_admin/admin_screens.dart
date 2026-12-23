import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../configs/app_config.dart';

import '../../controller/app_controllers.dart';
import '../../controller/explore_controller.dart';
import '../../controller/review_controller.dart';
import '../../controller/session_controller.dart';
import '../../controller/trust_controller.dart';
import '../../services/application/rules.dart';
import '../../utils/format.dart';
import '../../values/route_name.dart';
import '../common_components/ui.dart';

TrustController get _t => Get.find<TrustController>();
ExploreController get _e => Get.find<ExploreController>();
ReviewController get _r => Get.find<ReviewController>();

class AdminScreen extends StatelessWidget {
  const AdminScreen({super.key});

  Widget _queue(String title, Future<void> Function(String decision, String reason) decide) => Box(title: title, children: [
        Wrap(spacing: 8, runSpacing: 8, children: [
          SmallButton('approve_action'.tr, primary: true, onTap: () => guard(() => decide('approved', ''))),
          for (final (label, decision) in const [('need_more_action', 'need_more'), ('reject_action', 'rejected')])
            SmallButton(label.tr, onTap: () async {
              final reason = await askText('reason_label'.tr);
              if (reason != null) await guard(() => decide(decision, reason));
            }),
        ]),
      ]);

  @override
  Widget build(BuildContext context) => RoleGate(
        role: Role.admin,
        builder: (context) => DemoRoleScope(child: AppPage(current: RouteName.me, children: [
          Obx(() => HeroBox(title: 'admin_title'.tr, children: [
                Text('admin_counts'.trParams({'args1': '${_t.cases.length}', 'args2': '${_r.all.length}'})),
                const SizedBox(height: 10),
                SmallButton('handle_disputes'.tr, onTap: () => Get.toNamed(RouteName.cases)),
              ])),
          Obx(() {
            final member = Get.find<SessionController>().user.value;
            final shop = _e.byId(AppConfig.demoOwnerPlaceId);
            return Column(children: [
              for (final u in _t.pendingKyc) _queue('eKYC · ${u.name}', (d, reason) => _t.decideKyc(u.id, d, reason)),
              if (_t.pendingKyc.isEmpty) Box(title: 'eKYC · ${member?.name ?? 'guest_name'.tr}', children: [Text('kyc_status_${member?.kycStatus ?? 'none'}'.tr)]),
              for (final id in _t.pendingKyb) _queue('KYB · ${_e.byId(id)?.name ?? ''}', (d, reason) => _t.decideKyb(id, d, reason)),
              if (_t.pendingKyb.isEmpty) Box(title: 'KYB · ${shop?.name ?? ''}', children: [Text('kyb_status_${shop?.kybStatus ?? 'none'}'.tr)]),
            ]);
          }),
          Menu([
            ('menu_moderation'.tr, () => Get.toNamed(RouteName.mod)),
            ('menu_category'.tr, () => Get.toNamed(RouteName.category)),
            ('menu_logs'.tr, () => Get.toNamed(RouteName.logs)),
            ('leave_demo_role'.tr, () async {
              Get.find<SessionController>().leaveDemoRole();
              await reloadAll();
              Get.offAllNamed(RouteName.me);
            }),
          ]),
        ])),
      );
}

class CategoryScreen extends StatefulWidget {
  const CategoryScreen({super.key});

  @override
  State<CategoryScreen> createState() => _CategoryScreenState();
}

class _CategoryScreenState extends State<CategoryScreen> {
  final _name = TextEditingController();
  final _criterion = TextEditingController();
  final _unit = TextEditingController();

  @override
  void dispose() {
    for (final c in [_name, _criterion, _unit]) {
      c.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => RoleGate(
        role: Role.admin,
        builder: (context) => AppPage(children: [
          Box(title: 'category_title'.tr, children: [
            Obx(() => Text(_e.categories.map((c) => '${c.name} – ${c.criterion}').join(' · '))),
            const SizedBox(height: 12),
            Field('category_name'.tr, _name),
            Field('category_criterion'.tr, _criterion),
            Field('unit_label'.tr, _unit),
            Muted('category_preview'.trParams({
              'args1': _criterion.text.isEmpty ? '…' : _criterion.text,
              'args2': '${'criterion_price'.tr}, ${'criterion_service'.tr}',
            })),
            ActionButton('add_category'.tr, onTap: () async {
              if (!await guard(() => _t.addCategory(_name.text, _criterion.text, _unit.text))) return;
              setState(() {
                _name.clear();
                _criterion.clear();
                _unit.clear();
              });
              toast('saved_done'.tr);
            }),
          ]),
        ]),
      );
}

class ModScreen extends StatelessWidget {
  const ModScreen({super.key});

  @override
  Widget build(BuildContext context) => RoleGate(
        role: Role.admin,
        builder: (context) => AppPage(children: [
          Obx(() => Column(children: [
                for (final r in _r.all)
                  Box(title: r.author, children: [
                    Muted('${r.placeName} · v${r.version} · ${'proof_${r.proof}'.tr}'),
                    Text(r.body),
                    if (r.hidden) Text('hidden_reason'.trParams({'args1': r.hiddenReason})),
                    const Divider(),
                    SmallButton(r.hidden ? 'restore_action'.tr : 'hide_action'.tr, onTap: () async {
                      if (r.hidden) return guard(() => _r.setHidden(r.id, false, '')).then((_) => _t.load());
                      final reason = await askText('reason_label'.tr);
                      if (reason == null) return;
                      await guard(() => _r.setHidden(r.id, true, reason));
                      await _t.load();
                    }),
                  ]),
              ])),
        ]),
      );
}

class LogsScreen extends StatelessWidget {
  const LogsScreen({super.key});

  @override
  Widget build(BuildContext context) => RoleGate(
        role: Role.admin,
        builder: (context) => AppPage(children: [
          Obx(() => Box(title: 'menu_logs'.tr, children: [
                if (_t.logs.isEmpty) Text('logs_empty'.tr),
                for (final l in _t.logs) ...[
                  Text('${'log_${l['action']}'.tr} · ${l['object']}', style: const TextStyle(fontWeight: FontWeight.w700)),
                  Muted('${l['actor']} (${'role_${l['role']}'.tr}) · ${Fmt.dateTime(DateTime.fromMillisecondsSinceEpoch(l['at'] as int))}'
                      '${(l['reason'] as String).isEmpty ? '' : ' — ${l['reason']}'}'),
                  const Divider(),
                ],
              ])),
        ]),
      );
}
