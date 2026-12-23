import 'dart:async';

import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../configs/app_config.dart';
import '../../controller/app_controllers.dart';
import '../../controller/session_controller.dart';
import '../../services/application/rules.dart';
import '../../values/app_assets.dart';
import '../../values/app_colors.dart';
import '../../values/route_name.dart';
import '../common_components/art.dart';
import '../common_components/ui.dart';

SessionController get _session => Get.find<SessionController>();

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key, required this.startup});

  /// Nạp dữ liệu khởi động; lỗi thì hiện nút thử lại.
  final Future<void> Function() startup;

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  Timer? _timer;
  bool _ready = false, _failed = false, _elapsed = false, _gone = false;

  @override
  void initState() {
    super.initState();
    _timer = Timer(AppConfig.splashDelay, () {
      _elapsed = true;
      _leave();
    });
    _load();
  }

  Future<void> _load() async {
    setState(() => _failed = false);
    try {
      await widget.startup();
      _ready = true;
      _leave();
    } catch (_) {
      if (mounted) setState(() => _failed = true);
    }
  }

  /// Một thao tác chỉ mở một màn (hủy hẹn giờ sau khi chuyển).
  void _leave() {
    if (_gone || !_ready || !_elapsed || !mounted) return;
    _gone = true;
    _timer?.cancel();
    final next = !_session.introSeen
        ? RouteName.intro
        : _session.loggedIn || _session.location.value.isNotEmpty
            ? RouteName.home
            : RouteName.welcome;
    Get.offAllNamed(next);
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _tap() {
    _elapsed = true;
    _leave();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: AppColors.splash,
        body: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: _tap,
          child: Center(
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Image.asset(AppAssets.logo, width: 108, semanticLabel: 'TrustMap'),
              const SizedBox(height: 12),
              const Text('TrustMap', style: TextStyle(fontSize: 39, fontWeight: FontWeight.w700, color: Colors.white)),
              // Chuỗi chỉ có sau khi nạp ngôn ngữ (đã xong trước runApp).
              Text('splash_tagline'.tr, style: const TextStyle(color: Colors.white)),
              const SizedBox(height: 26),
              if (_failed) ...[
                Text('startup_failed'.tr, style: const TextStyle(color: Colors.white)),
                PlainButton('retry_action'.tr, color: Colors.white, onTap: _load),
              ] else
                PlainButton('splash_tap'.tr, color: Colors.white, onTap: _tap),
            ]),
          ),
        ),
      );
}

class IntroScreen extends StatefulWidget {
  const IntroScreen({super.key});

  @override
  State<IntroScreen> createState() => _IntroScreenState();
}

class _IntroScreenState extends State<IntroScreen> {
  final _pages = PageController();
  int _step = 0;

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  Future<void> _done() async {
    await _session.markIntroSeen();
    Get.offAllNamed(RouteName.welcome);
  }

  void _next() => _step < 2
      ? _pages.nextPage(duration: const Duration(milliseconds: 240), curve: Curves.easeOut)
      : _done();

  @override
  Widget build(BuildContext context) => Scaffold(
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(18, 13, 18, 20),
            child: Column(children: [
              Row(children: [
                const Text.rich(TextSpan(style: TextStyle(fontSize: 24, fontWeight: FontWeight.w700, letterSpacing: -1), children: [
                  TextSpan(text: 'Trust'),
                  TextSpan(text: 'Map', style: TextStyle(color: AppColors.brand)),
                ])),
                const Spacer(),
                PlainButton('skip_action'.tr, onTap: _done),
              ]),
              Expanded(
                child: PageView(
                  controller: _pages,
                  onPageChanged: (i) => setState(() => _step = i),
                  children: [
                    for (var i = 0; i < 3; i++)
                      LayoutBuilder(
                        builder: (context, c) => SingleChildScrollView(
                          child: ConstrainedBox(
                            constraints: BoxConstraints(minHeight: c.maxHeight),
                            child: IntrinsicHeight(
                              child: Column(children: [
                                const Spacer(),
                                SizedBox(
                                  height: (c.maxHeight * .5).clamp(0, (c.maxWidth * 302 / 360)).toDouble(),
                                  child: FittedBox(child: SizedBox(width: 360, child: Art(i))),
                                ),
                                const SizedBox(height: 24),
                                _Dots(_step),
                                const SizedBox(height: 18),
                                Text('intro_title_$i'.tr, textAlign: TextAlign.center,
                                    style: const TextStyle(fontSize: 29, height: 1.17, fontWeight: FontWeight.w700, letterSpacing: -1.2)),
                                const SizedBox(height: 10),
                                Padding(
                                  padding: const EdgeInsets.symmetric(horizontal: 12),
                                  child: Text('intro_desc_$i'.tr, textAlign: TextAlign.center, style: const TextStyle(fontSize: 16, color: AppColors.muted)),
                                ),
                                const Spacer(),
                              ]),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              WideButton(_step == 2 ? 'start_action'.tr : 'continue_action'.tr, onTap: _next),
            ]),
          ),
        ),
      );
}

class _Dots extends StatelessWidget {
  const _Dots(this.step);
  final int step;

  @override
  Widget build(BuildContext context) => Row(mainAxisAlignment: MainAxisAlignment.center, children: [
        for (var i = 0; i < 3; i++)
          Container(
            margin: const EdgeInsets.all(3),
            width: i == step ? 24 : 8,
            height: 8,
            decoration: BoxDecoration(color: i == step ? AppColors.orange : AppColors.dot, borderRadius: BorderRadius.circular(10)),
          ),
      ]);
}

class _Center extends StatelessWidget {
  const _Center({required this.children});
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Scaffold(
        body: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(18),
              child: Column(mainAxisSize: MainAxisSize.min, children: children),
            ),
          ),
        ),
      );
}

class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key});

  @override
  Widget build(BuildContext context) => _Center(children: [
        Image.asset(AppAssets.logo, width: 108),
        const SizedBox(height: 14),
        H1('welcome_title'.tr),
        Text('welcome_desc'.tr, textAlign: TextAlign.center, style: const TextStyle(color: AppColors.muted)),
        const SizedBox(height: 8),
        WideButton('login_by_phone'.tr, onTap: () {
          _session.rememberTarget(null);
          Get.toNamed(RouteName.phone);
        }),
        WideButton('continue_guest'.tr, primary: false, onTap: () => Get.toNamed(RouteName.location)),
        const SizedBox(height: 14),
        Muted('demo_notice'.tr),
      ]);
}

/// Hộp xác nhận ngắn khi khách muốn đóng góp.
class LoginScreen extends StatelessWidget {
  const LoginScreen({super.key});

  @override
  Widget build(BuildContext context) => AppPage(nav: false, children: [
        Box(title: 'login_title'.tr, children: [
          Text('login_desc'.tr),
          Wrap(spacing: 8, children: [
            ActionButton('login_by_phone'.tr, onTap: () => Get.offNamed(RouteName.phone)),
            ActionButton('later_action'.tr, primary: false, onTap: () {
              _session.rememberTarget(null);
              Get.back();
            }),
          ]),
        ]),
      ]);
}

class PhoneScreen extends StatefulWidget {
  const PhoneScreen({super.key});

  @override
  State<PhoneScreen> createState() => _PhoneScreenState();
}

class _PhoneScreenState extends State<PhoneScreen> {
  final _phone = TextEditingController(text: AppConfig.demoPhone);

  @override
  void dispose() {
    _phone.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    if (!_session.requestOtp(_phone.text)) return toast('err_phone'.tr);
    final ok = await Get.dialog<bool>(Builder(
      builder: (context) => AlertDialog(
        content: Text('phone_confirm'.trParams({'args1': maskPhone(_session.phone)})),
        actions: [
          PlainButton('change_number'.tr, onTap: () => Navigator.pop(context, false)),
          SmallButton('ok_action'.tr, primary: true, onTap: () => Navigator.pop(context, true)),
        ],
      ),
    ));
    if (ok == true) Get.toNamed(RouteName.otp);
  }

  @override
  Widget build(BuildContext context) => AppPage(nav: false, children: [
        H1('phone_title'.tr),
        Text('phone_desc'.tr),
        const SizedBox(height: 10),
        TextField(controller: _phone, keyboardType: TextInputType.phone, decoration: const InputDecoration(prefixText: '+84  ')),
        WideButton('get_otp'.tr, onTap: _send),
      ]);
}

class OtpScreen extends StatefulWidget {
  const OtpScreen({super.key});

  @override
  State<OtpScreen> createState() => _OtpScreenState();
}

class _OtpScreenState extends State<OtpScreen> {
  final _code = TextEditingController(text: AppConfig.demoOtp);
  final _name = TextEditingController();
  Timer? _tick;
  bool _needProfile = false, _agreed = false, _busy = false;

  @override
  void initState() {
    super.initState();
    _tick = Timer.periodic(const Duration(seconds: 1), (_) => setState(() {}));
  }

  @override
  void dispose() {
    _tick?.cancel();
    _code.dispose();
    _name.dispose();
    super.dispose();
  }

  Future<void> _verify() async {
    final otp = _session.otp;
    if (otp == null || _busy) return;
    final result = otp.verify(_code.text.trim());
    if (result != OtpResult.ok) return toast('otp_${result.name}'.tr);
    if (await _session.isNewPhone()) {
      setState(() => _needProfile = true);
    } else {
      await _finish();
    }
  }

  Future<void> _finish() async {
    if (_needProfile && (!_agreed || _name.text.trim().isEmpty)) return toast('err_profile'.tr);
    _busy = true;
    final back = _session.returnTo;
    final args = _session.returnArgs;
    final ok = await guard(() async {
      await _session.signIn(newName: _name.text);
      await reloadAll();
    });
    _busy = false;
    if (!ok) return;
    _session.rememberTarget(null);
    if (back != null && back != RouteName.login) {
      Get.offAllNamed(back, arguments: args);
    } else {
      Get.offAllNamed(_session.location.value.isEmpty ? RouteName.location : RouteName.home);
    }
  }

  @override
  Widget build(BuildContext context) {
    final otp = _session.otp;
    final left = otp == null ? 0 : otp.expiresAt.difference(DateTime.now()).inSeconds.clamp(0, 999);
    return AppPage(nav: false, children: [
      if (!_needProfile) ...[
        H1('otp_title'.tr),
        Text('otp_desc'.trParams({'args1': AppConfig.demoOtp})),
        const SizedBox(height: 10),
        TextField(
          controller: _code,
          keyboardType: TextInputType.number,
          maxLength: 6,
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 24, letterSpacing: 10),
          decoration: const InputDecoration(counterText: ''),
        ),
        const SizedBox(height: 6),
        Muted('otp_left'.trParams({'args1': '$left'})),
        WideButton('confirm_action'.tr, onTap: _verify),
        Wrap(children: [
          PlainButton('resend_code'.tr, onTap: () {
            if (otp == null) return;
            toast(otp.resend() ? 'otp_resent'.trParams({'args1': AppConfig.demoOtp}) : 'otp_resend_limit'.tr);
          }),
          PlainButton('change_number'.tr, onTap: () => Get.back()),
        ]),
      ] else ...[
        H1('profile_title'.tr),
        Field('profile_name'.tr, _name),
        Box(title: 'terms_title'.tr, children: [Text('terms_body'.tr)]),
        Check('terms_agree'.tr, value: _agreed, onChanged: (v) => setState(() => _agreed = v)),
        WideButton('confirm_action'.tr, onTap: _finish),
      ],
    ]);
  }
}

class LocationScreen extends StatefulWidget {
  const LocationScreen({super.key});

  @override
  State<LocationScreen> createState() => _LocationScreenState();
}

class _LocationScreenState extends State<LocationScreen> {
  final _manual = TextEditingController();

  @override
  void dispose() {
    _manual.dispose();
    super.dispose();
  }

  Future<void> _use(String label) async {
    await _session.setLocation(label);
    Get.offAllNamed(RouteName.home);
  }

  @override
  Widget build(BuildContext context) => _Center(children: [
        const Art(0),
        const SizedBox(height: 14),
        H1('location_title'.tr),
        Text('location_desc'.tr, textAlign: TextAlign.center, style: const TextStyle(color: AppColors.muted)),
        WideButton('use_demo_location'.tr, onTap: () => _use('default_location'.tr)),
        PlainButton('choose_tay_mo'.tr, onTap: () => _use('default_location'.tr)),
        const SizedBox(height: 8),
        Field('', _manual, hint: 'location_manual'.tr),
        SmallButton('use_this_address'.tr, onTap: () {
          if (_manual.text.trim().isEmpty) return toast('err_address'.tr);
          _use(_manual.text.trim());
        }),
      ]);
}
