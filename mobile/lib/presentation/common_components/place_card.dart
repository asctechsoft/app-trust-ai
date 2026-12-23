import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../controller/explore_controller.dart';
import '../../models/data_models/models.dart';
import '../../utils/format.dart';
import '../../values/app_colors.dart';
import '../../values/route_name.dart';
import 'ui.dart';

String ratingText(Place p) => p.rating == null ? 'place_new'.tr : Fmt.stars(p.rating!);

void openPlace(int id) {
  Get.find<ExploreController>().selectedId.value = id;
  Get.toNamed(RouteName.detail, arguments: id, preventDuplicates: false);
}

class PlaceCard extends StatelessWidget {
  const PlaceCard(this.place, {super.key, this.floating = false, this.active = false});
  final Place place;
  final bool floating, active;

  @override
  Widget build(BuildContext context) {
    final p = place;
    final explore = Get.find<ExploreController>();
    return Padding(
      padding: EdgeInsets.symmetric(vertical: floating ? 0 : 6),
      child: Material(
        color: Colors.white,
        elevation: floating ? 6 : 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(19),
          side: BorderSide(color: active ? AppColors.primary : AppColors.border),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(19),
          onTap: () => openPlace(p.id),
          child: Padding(
            padding: const EdgeInsets.all(13),
            child: Row(children: [
              if (!floating) ...[
                Container(
                  width: 65, height: 71,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(color: Color(p.color), borderRadius: BorderRadius.circular(14)),
                  child: Text(p.icon, style: const TextStyle(fontSize: 30)),
                ),
                const SizedBox(width: 13),
              ],
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(p.name, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
                  Text.rich(
                    TextSpan(style: const TextStyle(fontSize: 12, color: AppColors.muted), children: [
                      TextSpan(text: '★ ${ratingText(p)}', style: const TextStyle(color: AppColors.star, fontWeight: FontWeight.w700)),
                      TextSpan(text: ' · ${Fmt.number(p.distance)} m · ${Fmt.number(p.price)}k/${p.unit}'),
                    ]),
                  ),
                  if (p.verifiedTx) Tag('tag_verified_tx'.tr) else Muted(explore.categoryName(p.categoryId), size: 12),
                ]),
              ),
              const Text('›', style: TextStyle(fontWeight: FontWeight.w700)),
            ]),
          ),
        ),
      ),
    );
  }
}
