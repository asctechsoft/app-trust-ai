import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../values/app_assets.dart';

const _bg = ['#d8f0e6', '#ffebd5', '#deecfc'];

String _scene(int n) {
  final awning = [
    for (var x = 0; x < 8; x++)
      '<path fill="${x.isOdd ? '#fff3df' : '#ff6841'}" d="M${78 + x * 25} 103h25l${x - 3} 35q-13 22-26 0Z"/>'
  ].join();
  return switch (n) {
    0 => '<path fill="#175e50" d="M74 121h212v114H74z"/><path fill="#fff3da" d="M83 114h194v116H83z"/>'
        '<path fill="#60ab9d" d="M99 158h83v56H99zM204 158h55v72h-55z"/><path stroke="#c2f2df" stroke-width="5" d="M109 196l26-27m-9 30 21-22"/>'
        '$awning<circle cx="62" cy="190" r="26" fill="#339879"/><path fill="#d57a42" d="M43 205h38l-6 29H49z"/>',
    1 => '<path fill="#005b4d" stroke="#fff" stroke-width="9" d="M180 35q52 35 92 34v62q0 67-92 111-92-44-92-111V69q40 1 92-34Z"/>'
        '<circle cx="180" cy="130" r="54" fill="#168775"/><path d="M148 130l22 22 42-46" stroke="white" fill="none" stroke-width="14" stroke-linecap="round" stroke-linejoin="round"/>',
    _ => '<g transform="rotate(-8 180 140)"><rect x="85" y="49" width="193" height="175" rx="25" fill="#00634f"/>'
        '<rect x="78" y="41" width="193" height="175" rx="25" fill="white"/><circle cx="118" cy="87" r="20" fill="#ff7147"/>'
        '<path stroke="#adcac1" stroke-linecap="round" stroke-width="10" d="M157 83h73M109 159h126M109 181h75"/>'
        '<text x="98" y="136" fill="#ffad27" font-size="30">★★★★★</text></g>',
  };
}

String artSvg(int n) => '<svg viewBox="0 0 360 302"><rect width="360" height="302" rx="31" fill="${_bg[n]}"/>'
    '<circle cx="266" cy="67" r="34" fill="#ffc35d"/><path fill="#fff" d="M31 75q0-13 18-13 14-33 37 0 24 0 21 13M236 103q7-19 23-10 15-25 31 0 22-2 22 10"/>'
    '<path fill="#aedbc1" d="M0 186Q60 83 172 187Q275 101 360 156V302H0Z"/><path fill="#faf5db" d="M0 217l360-42v127H0Z"/>'
    '<path stroke="white" stroke-width="21" d="M0 290l360-91M114 202l99 110"/><ellipse cx="179" cy="238" rx="110" ry="16" fill="#134c42" fill-opacity=".15"/>'
    '${_scene(n)}</svg>';

/// Hình minh họa của bản mẫu, thay ghim `mark` bằng logo được cung cấp.
class Art extends StatelessWidget {
  const Art(this.index, {super.key});
  final int index;

  @override
  Widget build(BuildContext context) => AspectRatio(
        aspectRatio: 360 / 302,
        child: LayoutBuilder(builder: (context, c) {
          final k = c.maxWidth / 360;
          final logo = index == 0 ? const Offset(144, 15) : index == 2 ? const Offset(217, 145) : null;
          return Stack(children: [
            SvgPicture.string(artSvg(index), width: c.maxWidth),
            if (logo != null)
              Positioned(left: logo.dx * k, top: logo.dy * k, child: Image.asset(AppAssets.logo, width: 76 * k)),
          ]);
        }),
      );
}
