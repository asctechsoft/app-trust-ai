import 'dart:io';

import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../controller/review_controller.dart';
import '../../controller/session_controller.dart';
import '../../models/data_models/models.dart';
import '../../utils/format.dart';
import '../../values/app_colors.dart';
import '../../values/route_name.dart';
import 'place_card.dart';
import 'ui.dart';

String proofLabel(String proof) => 'proof_$proof'.tr;

/// Chạm hành động cần đăng nhập: khách được đưa tới hộp đăng nhập.
bool needLogin({String? returnTo, Object? args}) {
  final s = Get.find<SessionController>();
  if (s.actor.userId != 0) return false;
  s.rememberTarget(returnTo ?? Get.currentRoute, returnTo == null ? Get.arguments : args);
  Get.toNamed(RouteName.login);
  return true;
}

class ReviewCard extends StatelessWidget {
  const ReviewCard(this.review, {super.key});
  final Review review;

  @override
  Widget build(BuildContext context) {
    final r = review;
    final c = Get.find<ReviewController>();
    return Box(children: [
      Wrap(spacing: 6, crossAxisAlignment: WrapCrossAlignment.center, children: [
        Text(r.author, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
        if (r.identified) Tag('tag_identified'.tr),
        Text('★ ${Fmt.stars(r.stars)}', style: const TextStyle(color: AppColors.star, fontWeight: FontWeight.w700)),
        if (r.sponsored) Tag('tag_sponsored'.tr),
      ]),
      const SizedBox(height: 4),
      Muted('${r.placeName} · ${proofLabel(r.proof)} · ${Fmt.date(r.createdAt)}${r.version > 1 ? ' · ${'edited_label'.tr} v${r.version}' : ''}'),
      const SizedBox(height: 8),
      Text(r.body),
      Muted('returning_${r.returning}'.tr),
      if (r.photo != null && File(r.photo!).existsSync())
        Padding(
          padding: const EdgeInsets.only(top: 8),
          child: ClipRRect(borderRadius: BorderRadius.circular(14), child: Image.file(File(r.photo!), height: 180, width: double.infinity, fit: BoxFit.cover)),
        ),
      for (final cm in r.comments)
        Padding(
          padding: const EdgeInsets.only(top: 8),
          child: Wrap(spacing: 6, children: [
            Text('↳ ${cm.author} — ${cm.body}'),
            if (cm.official) Tag('tag_official'.tr),
          ]),
        ),
      const SizedBox(height: 10),
      Wrap(spacing: 7, runSpacing: 7, children: [
        SmallButton('${r.likedByMe ? '♥' : '♡'} ${r.likes}', selected: r.likedByMe, onTap: () {
          if (!needLogin()) guard(() => c.toggleHelpful(r.id));
        }),
        SmallButton('reply_action'.tr, onTap: () {
          if (!needLogin()) Get.toNamed(RouteName.comment, arguments: r);
        }),
        SmallButton('view_place'.tr, onTap: () => openPlace(r.placeId)),
        SmallButton('report_action'.tr, onTap: () {
          if (!needLogin(returnTo: RouteName.report, args: r)) Get.toNamed(RouteName.report, arguments: r);
        }),
      ]),
    ]);
  }
}
