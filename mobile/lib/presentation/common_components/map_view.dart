import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../controller/explore_controller.dart';
import '../../models/data_models/models.dart';
import '../../values/app_colors.dart';
import 'place_card.dart';
import 'ui.dart';

/// Bản đồ minh họa (không phải bản đồ thật), vẽ lại từ SVG 600x620 của bản mẫu.
class MapView extends StatelessWidget {
  const MapView(this.places, {super.key, this.onMoved});
  final List<Place> places;
  final VoidCallback? onMoved;

  @override
  Widget build(BuildContext context) {
    final explore = Get.find<ExploreController>();
    return Obx(() {
      final selected = places.firstWhereOrNull((p) => p.id == explore.selectedId.value) ?? places.firstOrNull;
      final zoom = explore.zoom.value;
      return ClipRRect(
        borderRadius: BorderRadius.circular(22),
        child: SizedBox(
          height: 440,
          child: LayoutBuilder(builder: (context, c) {
            final w = c.maxWidth, h = c.maxHeight;
            final anchor = selected == null ? Alignment.center : Alignment(selected.mapX / 50 - 1, selected.mapY / 50 - 1);
            return Stack(children: [
              GestureDetector(
                onPanEnd: (_) => onMoved?.call(),
                child: AnimatedScale(
                  scale: zoom,
                  alignment: anchor,
                  duration: const Duration(milliseconds: 250),
                  child: Stack(children: [
                    CustomPaint(size: Size(w, h), painter: _MapPainter()),
                    for (final p in places)
                      Positioned(
                        left: w * p.mapX / 100,
                        top: h * p.mapY / 100,
                        child: FractionalTranslation(
                          translation: const Offset(-.5, -1),
                          child: _Pin(p, on: p.id == selected?.id, onTap: () => explore.selectedId.value = p.id),
                        ),
                      ),
                  ]),
                ),
              ),
              Positioned(left: 10, top: 10, child: Tag('map_illustration'.tr)),
              Positioned(
                right: 8, top: 10,
                child: Column(children: [
                  SmallButton('+', onTap: () => explore.zoom.value = 1.45),
                  const SizedBox(height: 4),
                  SmallButton('−', onTap: () => explore.zoom.value = 1),
                ]),
              ),
              if (selected != null) Positioned(left: 8, right: 8, bottom: 6, child: PlaceCard(selected, floating: true)),
            ]);
          }),
        ),
      );
    });
  }
}

class _Pin extends StatelessWidget {
  const _Pin(this.place, {required this.on, required this.onTap});
  final Place place;
  final bool on;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => GestureDetector(
        key: Key('pin${place.id}'),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 5),
          decoration: BoxDecoration(
            color: on ? AppColors.pinOn : Colors.white,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: Colors.white, width: 2),
            boxShadow: const [BoxShadow(color: Color(0x33243B37), blurRadius: 10, offset: Offset(0, 3))],
          ),
          child: Text('${place.icon} ${ratingText(place)}',
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: on ? Colors.white : AppColors.ink)),
        ),
      );
}

class _MapPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.clipRect(Offset.zero & size);
    canvas.scale(size.width / 600, size.height / 620);
    canvas.drawRect(const Rect.fromLTWH(0, 0, 600, 620), Paint()..color = const Color(0xFFFBFBF6));
    canvas.save();
    canvas.rotate(-18 * math.pi / 180);
    final grid = Paint()
      ..color = const Color(0xFFE4E4DF)
      ..strokeWidth = 30;
    for (var y = -100.0; y < 900; y += 47) {
      for (var x = -300.0; x < 800; x += 60) {
        canvas.drawLine(Offset(x, y), Offset(x + 46, y), grid);
      }
    }
    canvas.restore();

    void fill(Path p, int color) => canvas.drawPath(p, Paint()..color = Color(color));
    fill(Path()..addPolygon(const [Offset(0, 30), Offset(125, 0), Offset(180, 120), Offset(0, 200)], true), 0xFFBADFBD);
    fill(Path()..addPolygon(const [Offset(600, 330), Offset(550, 260), Offset(375, 417), Offset(420, 530), Offset(600, 500)], true), 0xFFBADFBD);
    fill(Path()..addPolygon(const [Offset(10, 500), Offset(180, 460), Offset(250, 620), Offset(0, 620)], true), 0xFFBADFBD);
    fill(
        Path()
          ..moveTo(600, 315)
          ..quadraticBezierTo(368, 401, 464, 472)
          ..quadraticBezierTo(560, 543, 600, 416)
          ..close(),
        0xFF94D2EB);

    final road = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = 19;
    for (final l in const [
      [0.0, 308.0, 600.0, 104.0], [90.0, 0.0, 345.0, 620.0], [0.0, 430.0, 600.0, 238.0], [315.0, 0.0, 600.0, 520.0], [0.0, 560.0, 600.0, 515.0]
    ]) {
      canvas.drawLine(Offset(l[0], l[1]), Offset(l[2], l[3]), road);
    }
    final avenue = Path()
      ..moveTo(-20, 80)
      ..quadraticBezierTo(302, 495, 640, 590);
    canvas.drawPath(avenue, road..strokeWidth = 28);
    canvas.drawPath(
        avenue,
        Paint()
          ..color = const Color(0xFFF9D991)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 17);

    void label(String text, double x, double y, {double angle = 0, double spacing = 0}) {
      final tp = TextPainter(
        text: TextSpan(text: text, style: TextStyle(fontSize: 15, color: const Color(0xFF637979), letterSpacing: spacing)),
        textDirection: TextDirection.ltr,
      )..layout();
      canvas.save();
      canvas.translate(x, y);
      canvas.rotate(angle * math.pi / 180);
      tp.paint(canvas, Offset(-tp.width / 2, -tp.height));
      canvas.restore();
    }

    label('Công viên', 85, 88);
    label('Hồ điều hòa', 523, 421);
    label('Đường Tây Mỗ', 370, 180, angle: -19);
    label('Đại lộ Thăng Long', 130, 264, angle: 47);
    label('TÂY MỖ', 315, 375, spacing: 4);
    canvas.drawCircle(const Offset(287, 277), 26, Paint()..color = const Color(0x33408CFF));
    canvas.drawCircle(const Offset(287, 277), 12, Paint()..color = Colors.white);
    canvas.drawCircle(const Offset(287, 277), 8, Paint()..color = const Color(0xFF287AFF));
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
