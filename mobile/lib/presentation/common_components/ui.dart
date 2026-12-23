/// Khối giao diện dùng chung, dựng theo CSS của bản mẫu.
library;

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:get/get.dart';

import '../../controller/app_controllers.dart';
import '../../controller/session_controller.dart';
import '../../repository/common.dart';
import '../../services/application/rules.dart';
import '../../utils/app_log.dart';
import '../../values/app_colors.dart';
import '../../values/route_name.dart';

void toast(String message) {
  final context = Get.context;
  if (context == null) return;
  ScaffoldMessenger.maybeOf(context)
    ?..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message, textAlign: TextAlign.center), duration: const Duration(milliseconds: 2500)));
}

/// Chạy thao tác nghiệp vụ; lỗi nghiệp vụ hiện thành toast. Trả true khi thành công.
Future<bool> guard(Future<void> Function() action) async {
  try {
    await action();
    return true;
  } on AppError catch (e) {
    toast(e.key.tr);
  } catch (e, st) {
    AppLog.error('action failed', e, st);
    toast('err_generic'.tr);
  }
  return false;
}

/// Điều hướng gốc (thanh dưới, nút ⌂): rời vai demo và làm mới dữ liệu.
Future<void> jump(String route) async {
  final session = Get.find<SessionController>();
  if (session.role.value == Role.owner || session.role.value == Role.admin) {
    session.leaveDemoRole();
    await reloadAll();
  }
  Get.offAllNamed(route);
}

const _navIcons = {
  RouteName.home: 'M3 11l9-8 9 8v10h-6v-7H9v7H3Z',
  RouteName.map: 'M12 22S4 14 4 9a8 8 0 1 1 16 0c0 5-8 13-8 13 M15 9a3 3 0 1 1-6 0 3 3 0 1 1 6 0',
  RouteName.post: 'M4 12h16M12 4v16',
  RouteName.feed: 'M3 4h18v16H3z M7 9h10M7 14h6',
  RouteName.me: 'M16 7a4 4 0 1 1-8 0 4 4 0 1 1 8 0 M4 21a8 8 0 0 1 16 0',
};

Widget _icon(String path, Color color) {
  final hex = '#${(color.toARGB32() & 0xffffff).toRadixString(16).padLeft(6, '0')}';
  return SvgPicture.string(
      '<svg viewBox="0 0 24 24" fill="none" stroke="$hex" stroke-width="1.9" stroke-linejoin="round" stroke-linecap="round"><path d="$path"/></svg>',
      width: 23, height: 23);
}

class BottomNav extends StatelessWidget {
  const BottomNav({super.key, required this.current});
  final String current;

  @override
  Widget build(BuildContext context) {
    Widget item(String route, String labelKey) {
      final on = current == route;
      final color = on ? AppColors.navOn : AppColors.navOff;
      return Expanded(
        child: InkWell(
          key: Key('nav$route'),
          onTap: () => jump(route),
          child: Semantics(
            label: labelKey.tr,
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              _icon(_navIcons[route]!, color),
              const SizedBox(height: 4),
              Text(labelKey.tr, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 11, color: color, fontWeight: FontWeight.w600)),
            ]),
          ),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.fromLTRB(4, 9, 4, 8),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        boxShadow: [BoxShadow(color: Color(0x14284840), blurRadius: 20, offset: Offset(0, -6))],
      ),
      child: SafeArea(
        top: false,
        child: Row(children: [
          item(RouteName.home, 'nav_home'),
          item(RouteName.map, 'nav_map'),
          InkWell(
            key: const Key('nav/post'),
            onTap: () => jump(RouteName.post),
            borderRadius: BorderRadius.circular(18),
            child: Semantics(
              label: 'nav_post'.tr,
              child: Container(
                width: 52, height: 46,
                decoration: BoxDecoration(color: AppColors.orange, borderRadius: BorderRadius.circular(18)),
                child: Center(child: _icon(_navIcons[RouteName.post]!, Colors.white)),
              ),
            ),
          ),
          item(RouteName.feed, 'nav_feed'),
          item(RouteName.me, 'nav_me'),
        ]),
      ),
    );
  }
}

/// Khung màn: thanh "‹ TrustMap ⌂", nội dung cuộn, thanh điều hướng.
class AppPage extends StatelessWidget {
  const AppPage({super.key, required this.children, this.current = '', this.topBar = true, this.nav = true});
  final List<Widget> children;
  final String current;
  final bool topBar, nav;

  @override
  Widget build(BuildContext context) => Scaffold(
        bottomNavigationBar: nav ? BottomNav(current: current) : null,
        body: SafeArea(
          bottom: false,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(18, 13, 18, 26),
            children: [
              if (topBar)
                Padding(
                  padding: const EdgeInsets.only(bottom: 14),
                  child: Row(children: [
                    SmallButton('‹', onTap: () => Navigator.of(context).canPop() ? Get.back() : jump(RouteName.home)),
                    const Expanded(child: Text('TrustMap', textAlign: TextAlign.center, style: TextStyle(fontWeight: FontWeight.w700))),
                    PlainButton('⌂', onTap: () => jump(RouteName.home)),
                  ]),
                ),
              ...children,
            ],
          ),
        ),
      );
}

ButtonStyle _style({required Color bg, required Color fg, Color? border, double radius = 14, EdgeInsets? padding, double font = 14}) =>
    TextButton.styleFrom(
      backgroundColor: bg,
      foregroundColor: fg,
      disabledForegroundColor: fg.withValues(alpha: .5),
      padding: padding ?? const EdgeInsets.symmetric(horizontal: 13, vertical: 11),
      minimumSize: const Size(44, 40),
      textStyle: TextStyle(fontSize: font, fontWeight: FontWeight.w600),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(radius),
        side: border == null ? BorderSide.none : BorderSide(color: border),
      ),
    );

class WideButton extends StatelessWidget {
  const WideButton(this.label, {super.key, required this.onTap, this.primary = true});
  final String label;
  final VoidCallback? onTap;
  final bool primary;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: 10),
        child: SizedBox(
          width: double.infinity,
          child: TextButton(
            style: _style(
              bg: primary ? AppColors.primary : Colors.white,
              fg: primary ? Colors.white : AppColors.ink,
              border: primary ? null : AppColors.inputBorder,
              radius: 17, font: 16, padding: const EdgeInsets.all(16),
            ),
            onPressed: onTap,
            child: Text(label, textAlign: TextAlign.center),
          ),
        ),
      );
}

/// Nút hành động trong khối nội dung (`button.primary` của bản mẫu): vừa chữ, căn trái.
class ActionButton extends StatelessWidget {
  const ActionButton(this.label, {super.key, required this.onTap, this.primary = true});
  final String label;
  final VoidCallback? onTap;
  final bool primary;

  @override
  Widget build(BuildContext context) => Align(
        alignment: Alignment.centerLeft,
        widthFactor: 1,
        child: Padding(padding: const EdgeInsets.only(top: 8), child: SmallButton(label, primary: primary, onTap: onTap)),
      );
}

class SmallButton extends StatelessWidget {
  const SmallButton(this.label, {super.key, required this.onTap, this.primary = false, this.selected = false, this.round = false});
  final String label;
  final VoidCallback? onTap;
  final bool primary, selected, round;

  @override
  Widget build(BuildContext context) => TextButton(
        style: _style(
          bg: primary ? AppColors.primary : selected ? AppColors.selectedBg : Colors.white,
          fg: primary ? Colors.white : selected ? AppColors.selectedInk : AppColors.ink,
          border: primary ? null : AppColors.inputBorder,
          radius: round ? 30 : 14,
        ),
        onPressed: onTap,
        child: Text(label),
      );
}

class PlainButton extends StatelessWidget {
  const PlainButton(this.label, {super.key, required this.onTap, this.color = AppColors.link});
  final String label;
  final VoidCallback? onTap;
  final Color color;

  @override
  Widget build(BuildContext context) => TextButton(
        style: _style(bg: Colors.transparent, fg: color, padding: const EdgeInsets.all(7)),
        onPressed: onTap,
        child: Text(label),
      );
}

class H1 extends StatelessWidget {
  const H1(this.text, {super.key, this.size = 26});
  final String text;
  final double size;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Text(text, style: TextStyle(fontSize: size, fontWeight: FontWeight.w700, letterSpacing: -1, height: 1.2)),
      );
}

class H3 extends StatelessWidget {
  const H3(this.text, {super.key});
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Text(text, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
      );
}

class Muted extends StatelessWidget {
  const Muted(this.text, {super.key, this.size = 13});
  final String text;
  final double size;

  @override
  Widget build(BuildContext context) => Text(text, style: TextStyle(fontSize: size, color: AppColors.muted));
}

/// `article` của bản mẫu.
class Box extends StatelessWidget {
  const Box({super.key, this.title, required this.children});
  final String? title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Container(
        width: double.infinity,
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(19), border: Border.all(color: AppColors.border)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [if (title != null) H3(title!), ...children]),
      );
}

class HeroBox extends StatelessWidget {
  const HeroBox({super.key, required this.title, required this.children});
  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Container(
        width: double.infinity,
        margin: const EdgeInsets.only(top: 4, bottom: 16),
        padding: const EdgeInsets.all(22),
        decoration: BoxDecoration(color: AppColors.hero, borderRadius: BorderRadius.circular(20)),
        child: DefaultTextStyle.merge(
          style: const TextStyle(color: AppColors.heroSoft),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(title, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700, color: Colors.white)),
            const SizedBox(height: 8),
            ...children,
          ]),
        ),
      );
}

class Tag extends StatelessWidget {
  const Tag(this.text, {super.key});
  final String text;

  @override
  Widget build(BuildContext context) => Container(
        margin: const EdgeInsets.only(top: 2),
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
        decoration: BoxDecoration(color: AppColors.tagBg, borderRadius: BorderRadius.circular(8)),
        child: Text(text, style: const TextStyle(fontSize: 11, color: AppColors.tagInk, fontWeight: FontWeight.w700)),
      );
}

class Menu extends StatelessWidget {
  const Menu(this.items, {super.key});
  final List<(String, VoidCallback)> items;

  @override
  Widget build(BuildContext context) => Column(children: [
        for (final (label, onTap) in items)
          Padding(
            padding: const EdgeInsets.only(bottom: 7),
            child: TextButton(
              style: _style(bg: Colors.white, fg: AppColors.ink, border: AppColors.inputBorder, padding: const EdgeInsets.all(14)),
              onPressed: onTap,
              child: Row(children: [Expanded(child: Text(label)), const Text('›')]),
            ),
          ),
      ]);
}

/// Nhãn + ô nhập.
class Field extends StatelessWidget {
  const Field(this.label, this.controller, {super.key, this.number = false, this.lines = 1, this.hint});
  final String label;
  final TextEditingController controller;
  final bool number;
  final int lines;
  final String? hint;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          if (label.isNotEmpty) Padding(padding: const EdgeInsets.only(bottom: 5), child: Text(label)),
          TextField(
            controller: controller,
            minLines: lines,
            maxLines: lines == 1 ? 1 : lines + 2,
            keyboardType: number ? TextInputType.number : null,
            decoration: InputDecoration(hintText: hint),
          ),
        ]),
      );
}

class Pick<T> extends StatelessWidget {
  const Pick({super.key, required this.value, required this.items, required this.onChanged, this.label = ''});
  final T value;
  final Map<T, String> items;
  final ValueChanged<T> onChanged;
  final String label;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          if (label.isNotEmpty) Padding(padding: const EdgeInsets.only(bottom: 5), child: Text(label)),
          DropdownButtonFormField<T>(
            key: ValueKey(value),
            initialValue: value,
            isExpanded: true,
            items: [for (final e in items.entries) DropdownMenuItem(value: e.key, child: Text(e.value, overflow: TextOverflow.ellipsis))],
            onChanged: (v) {
              if (v != null) onChanged(v);
            },
          ),
        ]),
      );
}

class Check extends StatelessWidget {
  const Check(this.label, {super.key, required this.value, required this.onChanged});
  final String label;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) => InkWell(
        onTap: () => onChanged(!value),
        child: Row(children: [
          Checkbox(value: value, onChanged: (v) => onChanged(v ?? false)),
          Expanded(child: Text(label)),
        ]),
      );
}

/// Hộp nhập một dòng ghi chú / lý do.
Future<String?> askText(String title, {String initial = ''}) async {
  final c = TextEditingController(text: initial);
  return Get.dialog<String>(Builder(
    builder: (context) => AlertDialog(
      title: Text(title, style: const TextStyle(fontSize: 17)),
      content: TextField(controller: c, autofocus: true, minLines: 2, maxLines: 4),
      actions: [
        PlainButton('cancel_action'.tr, onTap: () => Navigator.pop(context)),
        SmallButton('ok_action'.tr, primary: true, onTap: () => Navigator.pop(context, c.text)),
      ],
    ),
  ));
}

/// Màn gốc của vai demo: quay lại (nút ‹ hoặc Back hệ thống) thì trả vai cũ.
class DemoRoleScope extends StatelessWidget {
  const DemoRoleScope({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => PopScope(
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop) return;
          // Đợi hết hiệu ứng đóng màn rồi mới đổi vai.
          Future<void>.delayed(const Duration(milliseconds: 350), () async {
            Get.find<SessionController>().leaveDemoRole();
            await reloadAll();
          });
        },
        child: child,
      );
}

/// Chặn truy cập khi sai vai trò (không nạp dữ liệu quản trị).
class RoleGate extends StatelessWidget {
  const RoleGate({super.key, required this.role, required this.builder});
  final Role role;
  final WidgetBuilder builder;

  @override
  Widget build(BuildContext context) => Obx(() => Get.find<SessionController>().role.value == role
      ? builder(context)
      : AppPage(children: [Box(title: 'no_access_title'.tr, children: [Text('err_no_permission'.tr)])]));
}
