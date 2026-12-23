import 'package:get/get.dart';

import '../configs/app_config.dart';
import '../configs/app_figs.dart';
import '../configs/pref_const.dart';
import '../configs/pref_defaults.dart';
import '../models/data_models/models.dart';
import '../repository/account_repository.dart';
import '../repository/common.dart';
import '../services/application/rules.dart';
import '../services/storage/pref_store.dart';

/// Phiên đăng nhập, vai trò và luồng OTP.
class SessionController extends GetxController {
  SessionController(this.accounts, {String Function()? otpGenerator, DateTime Function()? now})
      : _otp = otpGenerator ?? (() => AppConfig.demoOtp),
        _now = now ?? DateTime.now;

  final AccountRepository accounts;
  final String Function() _otp;
  final DateTime Function() _now;

  final Rxn<AppUser> user = Rxn<AppUser>();
  final Rx<Role> role = Role.guest.obs;
  final RxString location = ''.obs;

  String phone = '';
  OtpSession? otp;
  String? returnTo; // đích quay lại sau đăng nhập
  Object? returnArgs;

  void rememberTarget(String? route, [Object? args]) {
    returnTo = route;
    returnArgs = args;
  }

  bool get loggedIn => user.value != null;

  Actor get actor => switch (role.value) {
        Role.owner => const Actor(userId: -1, role: Role.owner, name: 'Cùi Bưởi Nhà Nông', placeId: AppConfig.demoOwnerPlaceId),
        Role.admin => const Actor(userId: -2, role: Role.admin, name: 'Kiểm duyệt viên'),
        _ => Actor(userId: user.value?.id ?? 0, role: role.value, name: user.value?.name ?? ''),
      };

  Future<void> restore() async {
    location.value = PrefStore.getString(PrefConst.locationLabel, PrefDefaults.locationLabel);
    final id = PrefStore.getInt(PrefConst.userId, PrefDefaults.userId);
    user.value = id == 0 ? null : await accounts.byId(id);
    role.value = user.value == null ? Role.guest : Role.member;
  }

  Future<void> reloadUser() async {
    final id = user.value?.id;
    if (id != null) user.value = await accounts.byId(id);
  }

  bool requestOtp(String input) {
    var digits = input.replaceAll(RegExp(r'\D'), '');
    // Cùng một số dù nhập kèm +84, 0 hoặc bỏ 0.
    if (digits.startsWith('84') && digits.length >= 11) digits = digits.substring(2);
    if (digits.isNotEmpty && !digits.startsWith('0')) digits = '0$digits';
    if (digits.length < 9 || digits.length > 11) return false;
    phone = digits;
    otp = OtpSession(
      generate: _otp, now: _now, ttl: AppConfig.otpTtl,
      maxAttempts: AppConfig.otpMaxAttempts, maxResend: AppConfig.otpMaxResend,
    );
    return true;
  }

  Future<bool> isNewPhone() async => await accounts.byPhone(phone) == null;

  Future<void> signIn({String? newName}) async {
    final u = await accounts.byPhone(phone) ?? await accounts.create(phone, newName ?? '');
    user.value = u;
    role.value = Role.member;
    otp = null;
    await PrefStore.setInt(PrefConst.userId, u.id);
  }

  /// BR-03b: đổi tài khoản thì xóa dữ liệu riêng của phiên trước.
  Future<void> signOut() async {
    user.value = null;
    role.value = Role.guest;
    otp = null;
    phone = '';
    rememberTarget(null);
    await PrefStore.remove(PrefConst.userId);
  }

  /// BR-02: lối tắt đổi vai chỉ dành cho demo.
  bool enterDemoRole(Role r) {
    if (!AppFigs.isShowTestOption) return false;
    role.value = r;
    return true;
  }

  void leaveDemoRole() {
    if (role.value == Role.owner || role.value == Role.admin) role.value = loggedIn ? Role.member : Role.guest;
  }

  Future<void> setLocation(String label) async {
    location.value = label;
    await PrefStore.setString(PrefConst.locationLabel, label);
  }

  bool get introSeen => PrefStore.getBool(PrefConst.introSeen, PrefDefaults.introSeen);
  Future<void> markIntroSeen() => PrefStore.setBool(PrefConst.introSeen, true);
  Future<void> replayIntro() => PrefStore.setBool(PrefConst.introSeen, false);
}
