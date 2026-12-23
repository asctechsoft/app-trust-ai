import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../configs/app_config.dart';
import '../../controller/explore_controller.dart';
import '../../controller/review_controller.dart';
import '../../controller/session_controller.dart';
import '../../models/data_models/models.dart';
import '../../repository/place_repository.dart';
import '../../services/application/map_launcher.dart';
import '../../services/application/rules.dart';
import '../../utils/format.dart';
import '../../values/app_colors.dart';
import '../../values/route_name.dart';
import '../common_components/art.dart';
import '../common_components/map_view.dart';
import '../common_components/place_card.dart';
import '../common_components/review_card.dart';
import '../common_components/ui.dart';

ExploreController get _c => Get.find<ExploreController>();
SessionController get _session => Get.find<SessionController>();

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _find = TextEditingController();

  @override
  void dispose() {
    _find.dispose();
    super.dispose();
  }

  void _search() {
    _c.explore(0);
    _c.search(_find.text);
    jump(RouteName.map);
  }

  void _explore(int cat) {
    _c.explore(cat);
    jump(RouteName.map);
  }

  @override
  Widget build(BuildContext context) {
    const icons = ['🍜', '🍊', '🚙', '✂️', '🏡', '🥬', '♡', '⊞'];
    return AppPage(current: RouteName.home, topBar: false, children: [
      Row(children: [
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Muted('current_location'.tr, size: 12),
            Obx(() => InkWell(
                  onTap: () => Get.toNamed(RouteName.location),
                  child: Text('⌖ ${_session.location.value.isEmpty ? 'default_location'.tr : _session.location.value}',
                      style: const TextStyle(fontWeight: FontWeight.w700)),
                )),
          ]),
        ),
        Semantics(label: 'scan_title'.tr, child: SmallButton('⌗', onTap: () => Get.toNamed(RouteName.scan))),
        const SizedBox(width: 7),
        Semantics(label: 'alerts_title'.tr, child: SmallButton('🔔', onTap: () => Get.toNamed(RouteName.alerts))),
      ]),
      const SizedBox(height: 14),
      Row(children: [
        Expanded(
          child: TextField(
            key: const Key('homeSearch'),
            controller: _find,
            textInputAction: TextInputAction.search,
            onSubmitted: (_) => _search(),
            decoration: InputDecoration(hintText: 'search_hint'.tr),
          ),
        ),
        const SizedBox(width: 7),
        SmallButton('search_action'.tr, primary: true, onTap: _search),
      ]),
      const SizedBox(height: 14),
      InkWell(
        key: const Key('aiBanner'),
        onTap: () => Get.toNamed(RouteName.ai),
        borderRadius: BorderRadius.circular(23),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(23),
          child: Container(
            color: AppColors.banner,
            child: Stack(children: [
              const Positioned(right: -20, bottom: -15, width: 165, child: Art(0)),
              Padding(
                padding: const EdgeInsets.all(17),
                child: FractionallySizedBox(
                  widthFactor: .57,
                  alignment: Alignment.centerLeft,
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    const Text('✦ TRUSTMAP AI', style: TextStyle(fontSize: 12, color: Color(0xFFC6EBE0))),
                    const SizedBox(height: 6),
                    Text('banner_title'.tr, style: const TextStyle(fontSize: 21, height: 1.2, fontWeight: FontWeight.w700, color: Colors.white)),
                    const SizedBox(height: 10),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14)),
                      child: Text('banner_button'.tr, style: const TextStyle(color: Color(0xFF084C40), fontWeight: FontWeight.w600)),
                    ),
                  ]),
                ),
              ),
            ]),
          ),
        ),
      ),
      const SizedBox(height: 15),
      GridView.count(
        crossAxisCount: 4,
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        childAspectRatio: .95,
        children: [
          for (var i = 0; i < 8; i++)
            InkWell(
              key: Key('tile$i'),
              borderRadius: BorderRadius.circular(18),
              onTap: () => i == 6 ? Get.toNamed(RouteName.saved) : _explore(i == 7 ? 0 : i + 1),
              child: Column(children: [
                Container(
                  width: 51, height: 51,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(color: i.isOdd ? AppColors.tileCool : AppColors.tileWarm, borderRadius: BorderRadius.circular(18)),
                  child: Text(icons[i], style: const TextStyle(fontSize: 26)),
                ),
                const SizedBox(height: 5),
                Text('tile_cat_$i'.tr, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600), maxLines: 1, overflow: TextOverflow.ellipsis),
              ]),
            ),
        ],
      ),
      const SizedBox(height: 8),
      Row(children: [
        Expanded(child: Text('nearest_title'.tr, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700))),
        PlainButton('open_map'.tr, onTap: () => _explore(0)),
      ]),
      Obx(() {
        final list = _c.places.toList()..sort((a, b) => a.distance.compareTo(b.distance));
        return Column(children: [for (final p in list.take(3)) PlaceCard(p)]);
      }),
      WideButton('view_feed'.tr, onTap: () => jump(RouteName.feed)),
    ]);
  }
}

class MapScreen extends StatefulWidget {
  const MapScreen({super.key});

  @override
  State<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends State<MapScreen> {
  late final _find = TextEditingController(text: _c.filter.value.query);
  bool _moved = false;

  @override
  void dispose() {
    _find.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AppPage(current: RouteName.map, topBar: false, children: [
        Row(children: [
          Expanded(
            child: TextField(
              key: const Key('mapSearch'),
              controller: _find,
              textInputAction: TextInputAction.search,
              onSubmitted: _c.search,
              decoration: InputDecoration(hintText: 'map_search_hint'.tr),
            ),
          ),
          const SizedBox(width: 7),
          SmallButton('search_action'.tr, onTap: () => _c.search(_find.text)),
        ]),
        const SizedBox(height: 10),
        Obx(() {
          final f = _c.filter.value;
          final results = _c.results;
          return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            SizedBox(
              width: double.infinity,
              child: Wrap(alignment: WrapAlignment.spaceBetween, crossAxisAlignment: WrapCrossAlignment.center, spacing: 8, runSpacing: 6, children: [
                H1('around_you'.tr),
                Wrap(spacing: 6, children: [
                  SmallButton('☷ ${'filter_title'.tr}${f.hasConditions ? ' •' : ''}', onTap: () => Get.toNamed(RouteName.filter)),
                  SmallButton('✧ ${'ask_ai'.tr}', primary: true, onTap: () => Get.toNamed(RouteName.ai)),
                ]),
              ]),
            ),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(children: [
                for (final (id, name) in [(0, 'tile_cat_7'.tr), for (final c in _c.categories) (c.id, c.name)])
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: SmallButton(name, round: true, primary: f.categoryId == id, onTap: () {
                      _c.filter.value = _c.filter.value.copyWith(categoryId: id);
                      _c.zoom.value = 1;
                    }),
                  ),
              ]),
            ),
            const SizedBox(height: 10),
            MapView(results, onMoved: () => setState(() => _moved = true)),
            if (_moved)
              Center(
                child: Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: SmallButton('search_this_area'.tr, onTap: () {
                    setState(() => _moved = false);
                    _c.search(_find.text);
                  }),
                ),
              ),
            const SizedBox(height: 8),
            Row(children: [
              Expanded(child: Text('result_count'.trParams({'args1': '${results.length}'}), style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700))),
              SmallButton('reset_action'.tr, onTap: () {
                _find.clear();
                _c.reset();
              }),
            ]),
            const SizedBox(height: 8),
            Wrap(spacing: 6, runSpacing: 6, children: [
              for (final s in PlaceSort.values)
                SmallButton('sort_${s.name}'.tr, round: true, selected: f.sort == s, onTap: () => _c.filter.value = _c.filter.value.copyWith(sort: s)),
            ]),
            for (final p in results) PlaceCard(p, active: p.id == _c.selectedId.value),
            if (results.isEmpty) ...[
              Padding(padding: const EdgeInsets.symmetric(vertical: 8), child: Text('no_result'.tr)),
              Muted('active_conditions'.trParams({'args1': _conditions(f)})),
            ],
            ActionButton('＋ ${'add_place'.tr}', primary: false, onTap: () => Get.toNamed(RouteName.add)),
          ]);
        }),
      ]);

  String _conditions(PlaceFilter f) => [
        if (f.query.isNotEmpty) '“${f.query}”',
        if (f.categoryId != 0) _c.categoryName(f.categoryId),
        if (f.radius != null) '≤ ${f.radius} m',
        if (f.maxPrice != null) '≤ ${f.maxPrice}k',
        if (f.verifiedOnly) 'tag_verified_tx'.tr,
      ].join(', ');
}

class FilterScreen extends StatefulWidget {
  const FilterScreen({super.key});

  @override
  State<FilterScreen> createState() => _FilterScreenState();
}

class _FilterScreenState extends State<FilterScreen> {
  late final _radius = TextEditingController(text: _c.filter.value.radius?.toString() ?? '');
  late final _price = TextEditingController(text: _c.filter.value.maxPrice?.toString() ?? '');
  late bool _verified = _c.filter.value.verifiedOnly;

  @override
  void dispose() {
    _radius.dispose();
    _price.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AppPage(children: [
        Box(title: 'filter_title'.tr, children: [
          Field('filter_radius'.tr, _radius, number: true, hint: '99999'),
          Field('filter_price'.tr, _price, number: true, hint: '99999'),
          Check('filter_verified'.tr, value: _verified, onChanged: (v) => setState(() => _verified = v)),
          Wrap(spacing: 8, children: [
ActionButton('apply_action'.tr, onTap: () {
            _c.filter.value = _c.filter.value.copyWith(
              radius: () => int.tryParse(_radius.text.trim()),
              maxPrice: () => int.tryParse(_price.text.trim()),
              verifiedOnly: _verified,
            );
            jump(RouteName.map);
          }),
          ActionButton('clear_filter'.tr, primary: false, onTap: () {
            _c.reset();
            jump(RouteName.map);
          }),
]),
        ]),
      ]);
}

class AddPlaceScreen extends StatefulWidget {
  const AddPlaceScreen({super.key});

  @override
  State<AddPlaceScreen> createState() => _AddPlaceScreenState();
}

class _AddPlaceScreenState extends State<AddPlaceScreen> {
  final _name = TextEditingController();
  final _address = TextEditingController();
  final _item = TextEditingController();
  final _cost = TextEditingController(text: '50');
  int _category = 1;
  bool _online = false, _confirmedDifferent = false;
  Offset _pin = const Offset(50, 50);

  @override
  void dispose() {
    for (final c in [_name, _address, _item, _cost]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _submit() async {
    var id = 0;
    final ok = await guard(() async {
      id = await _c.repo.add(
        _session.actor,
        NewPlace(
          name: _name.text, categoryId: _category, item: _item.text, price: int.tryParse(_cost.text) ?? 0,
          mapX: _pin.dx, mapY: _pin.dy, address: _address.text, onlineOnly: _online,
        ),
      );
      await _c.load();
    });
    if (!ok) return;
    _c.selectedId.value = id;
    Get.offNamed(RouteName.detail, arguments: id);
  }

  @override
  Widget build(BuildContext context) {
    final similar = similarPlaces(_c.places, _name.text, _address.text);
    return AppPage(children: [
      Box(title: 'add_title'.tr, children: [
        Padding(padding: const EdgeInsets.only(bottom: 5), child: Text('place_name'.tr)),
        TextField(
          key: const Key('newName'),
          controller: _name,
          onChanged: (_) => setState(() => _confirmedDifferent = false),
        ),
        const SizedBox(height: 12),
        Obx(() => Pick<int>(value: _category, items: {for (final c in _c.categories) c.id: c.name}, onChanged: (v) => setState(() => _category = v))),
        Field('address_label'.tr, _address),
        Check('online_only'.tr, value: _online, onChanged: (v) => setState(() => _online = v)),
        Field('item_label'.tr, _item),
        Field('cost_label'.tr, _cost, number: true),
        Muted('unit_hint'.trParams({'args1': _c.category(_category)?.unit ?? ''})),
        const SizedBox(height: 8),
        Text('tap_to_move_pin'.tr),
        const SizedBox(height: 6),
        LayoutBuilder(
          builder: (context, c) => GestureDetector(
            onTapDown: (d) => setState(() => _pin = Offset(
                  10 + 80 * d.localPosition.dx / c.maxWidth,
                  15 + 60 * d.localPosition.dy / 190,
                )),
            child: Container(
              height: 190,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
                gradient: const LinearGradient(
                  begin: Alignment.bottomLeft,
                  end: Alignment(-.83, .59),
                  tileMode: TileMode.repeated,
                  colors: [Color(0xFFE1EDDF), Color(0xFFE1EDDF), Colors.white, Colors.white],
                  stops: [0, .83, .83, 1],
                ),
              ),
              child: Stack(children: [
                Positioned(left: c.maxWidth * _pin.dx / 100 - 10, top: 190 * _pin.dy / 100 - 20, child: const Text('📍', style: TextStyle(fontSize: 22))),
              ]),
            ),
          ),
        ),
        if (similar.isNotEmpty) ...[
          const SizedBox(height: 12),
          H3('similar_title'.tr),
          for (final p in similar.take(3)) PlaceCard(p),
          Check('different_branch'.tr, value: _confirmedDifferent, onChanged: (v) => setState(() => _confirmedDifferent = v)),
        ],
        ActionButton('add_place'.tr, onTap: similar.isNotEmpty && !_confirmedDifferent ? () => toast('similar_confirm'.tr) : _submit),
      ]),
    ]);
  }
}

class DetailScreen extends StatefulWidget {
  const DetailScreen({super.key});

  @override
  State<DetailScreen> createState() => _DetailScreenState();
}

class _DetailScreenState extends State<DetailScreen> {
  // Giữ cơ sở của màn này dù mục đang chọn thay đổi ở nơi khác.
  late final int _id = Get.arguments is int ? Get.arguments as int : _c.selectedId.value;

  @override
  Widget build(BuildContext context) => Obx(() {
        final p = _c.byId(_id);
        if (p == null) return AppPage(children: [Text('no_result'.tr)]);
        final reviews = Get.find<ReviewController>().feed.where((r) => r.placeId == p.id).toList();
        final saved = _c.saved.contains(p.id);
        return AppPage(children: [
          Container(
            height: 180,
            clipBehavior: Clip.antiAlias,
            alignment: Alignment.center,
            decoration: BoxDecoration(color: Color(p.color), borderRadius: BorderRadius.circular(20)),
            child: p.id == 1
                ? const SizedBox.expand(child: FittedBox(fit: BoxFit.cover, alignment: Alignment(0, .65), clipBehavior: Clip.hardEdge, child: SizedBox(width: 360, child: Art(0))))
                : Text(p.icon, style: const TextStyle(fontSize: 80)),
          ),
          const SizedBox(height: 10),
          HeroBox(title: '${p.icon} ${p.name}', children: [
            Text('${p.trustId} · ${AppConfig.region} · ${Fmt.number(p.distance)} m · ${_c.categoryName(p.categoryId)}'),
            if (p.hours.isNotEmpty) Text('open_hours'.trParams({'args1': p.hours})),
            if (p.onlineOnly) Text('online_only_note'.tr) else Text(p.address),
            const SizedBox(height: 10),
            Wrap(spacing: 8, runSpacing: 8, children: [
              SmallButton(saved ? '♥ ${'saved_label'.tr}' : '♡ ${'save_place'.tr}', onTap: () {
                if (!needLogin()) guard(() => _c.toggleSaved(p.id));
              }),
              SmallButton('write_review_detail'.tr, onTap: () {
                _c.selectedId.value = p.id;
                Get.toNamed(RouteName.post, arguments: p.id);
              }),
              if (!p.onlineOnly) SmallButton('directions'.tr, onTap: () => Get.toNamed(RouteName.route, arguments: p.id)),
            ]),
          ]),
          Box(
            title: '★ ${p.rating == null ? '${'place_new'.tr} · ${'review_count'.trParams({'args1': '${p.ratingCount}'})}' : '${Fmt.stars(p.rating!)} (${p.ratingCount})'} · '
                '${p.trust == null ? 'not_enough_data'.tr : 'trust_score_value'.trParams({'args1': '${p.trust}'})}',
            children: [
              Wrap(spacing: 8, runSpacing: 6, crossAxisAlignment: WrapCrossAlignment.center, children: [
                Tag(p.kybStatus == 'approved' ? 'tag_kyb_checked'.tr : p.ownerVerified ? 'tag_owner_verified'.tr : 'tag_owner_unverified'.tr),
                SmallButton('how_scored'.tr, onTap: () => Get.toNamed(RouteName.score, arguments: p.id)),
              ]),
              const Divider(),
              Text('${p.item} · ${Fmt.money(p.price * 1000)}/${p.unit}${p.negotiable ? ' · ${'negotiable'.tr}' : ''}',
                  style: const TextStyle(fontWeight: FontWeight.w700)),
              if (p.priceUpdatedAt.isNotEmpty) Muted('price_updated'.trParams({'args1': p.priceUpdatedAt})),
              if (p.summary.isNotEmpty) Padding(padding: const EdgeInsets.symmetric(vertical: 8), child: Text('✧ ${'sample_summary'.tr} • ${p.summary}')),
              Wrap(spacing: 8, runSpacing: 8, children: [
                SmallButton('report_service'.tr, onTap: () {
                  if (!needLogin()) Get.toNamed(RouteName.report, arguments: p.id);
                }),
                SmallButton('compare_action'.tr, onTap: () => Get.toNamed(RouteName.ai)),
              ]),
            ],
          ),
          for (final r in reviews) ReviewCard(r),
        ]);
      });
}

class RouteScreen extends StatelessWidget {
  const RouteScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final p = _c.byId(Get.arguments as int? ?? _c.selectedId.value) ?? _c.selected;
    return AppPage(children: [
      MapView([p]),
      const SizedBox(height: 12),
      Box(title: 'route_title'.tr, children: [
        Text('${AppConfig.region} → ${p.name} · ${Fmt.number(p.distance)} m'),
        const SizedBox(height: 6),
        Muted('route_note'.tr),
        ActionButton('open_maps_app'.tr, onTap: () async {
          if (!await MapLauncher.open(p.name)) toast('err_no_map_app'.tr);
        }),
      ]),
    ]);
  }
}

class ScoreScreen extends StatelessWidget {
  const ScoreScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final Place p = _c.byId(Get.arguments as int? ?? _c.selectedId.value) ?? _c.selected;
    return AppPage(children: [
      Box(title: 'score_title'.tr, children: [
        Text('score_desc'.tr),
        const SizedBox(height: 8),
        for (var i = 0; i < 5; i++) Text('score_part_$i'.tr),
        const Divider(),
        Text(p.name, style: const TextStyle(fontWeight: FontWeight.w700)),
        Text(p.trust == null ? 'not_enough_data'.tr : 'trust_score_value'.trParams({'args1': '${p.trust}'})),
        Muted('score_source'.trParams({'args1': '${p.ratingCount}', 'args2': Fmt.date(DateTime.now())})),
        const SizedBox(height: 6),
        Muted('score_independent'.tr),
      ]),
    ]);
  }
}

class AiScreen extends StatefulWidget {
  const AiScreen({super.key});

  @override
  State<AiScreen> createState() => _AiScreenState();
}

class _AiScreenState extends State<AiScreen> {
  late int _sector = _c.filter.value.categoryId;
  final _budget = TextEditingController(text: '200');
  List<Place>? _results;

  @override
  void dispose() {
    _budget.dispose();
    super.dispose();
  }

  /// BR-11b: lọc ứng viên theo ngành và ngân sách trước, tối đa 3 kết quả có nguồn.
  void _suggest() {
    final f = PlaceFilter(categoryId: _sector, maxPrice: int.tryParse(_budget.text) ?? 0, sort: PlaceSort.rating);
    setState(() => _results = f.apply(_c.places, const {}).take(3).toList());
  }

  @override
  Widget build(BuildContext context) => AppPage(children: [
        HeroBox(title: '✧ ${'ai_title'.tr}', children: [Text('ai_desc'.tr)]),
        Box(title: 'ai_question'.tr, children: [
          Obx(() => Pick<int>(
              value: _sector,
              items: {0: 'tile_cat_7'.tr, for (final c in _c.categories) c.id: '${c.name} (${c.unit})'},
              onChanged: (v) => setState(() => _sector = v))),
          Field('budget_label'.tr, _budget, number: true),
          ActionButton('suggest_action'.tr, onTap: _suggest),
          if (_results != null && _results!.isEmpty) Padding(padding: const EdgeInsets.only(top: 10), child: Text('ai_none'.tr)),
          for (final p in _results ?? const <Place>[]) ...[
            PlaceCard(p),
            if (p.summary.isNotEmpty) Text(p.summary),
            Muted('ai_source'.trParams({'args1': '${p.ratingCount}', 'args2': p.trustId})),
          ],
        ]),
      ]);
}

class SavedScreen extends StatefulWidget {
  const SavedScreen({super.key});

  @override
  State<SavedScreen> createState() => _SavedScreenState();
}

class _SavedScreenState extends State<SavedScreen> {
  late final _name = TextEditingController(text: _c.collectionName);

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AppPage(children: [
        Box(title: 'collection_title'.tr, children: [
          Field('collection_name'.tr, _name),
          SmallButton('rename_action'.tr, onTap: () => guard(() async {
                await _c.renameCollection(_name.text);
                toast('saved_done'.tr);
              })),
        ]),
        Obx(() {
          final list = _c.places.where((p) => _c.saved.contains(p.id)).toList();
          if (list.isEmpty) return Text('saved_empty'.tr);
          return Column(children: [
            for (final p in list) ...[
              PlaceCard(p),
              Align(
                alignment: Alignment.centerRight,
                child: PlainButton('unsave_action'.tr, onTap: () => guard(() => _c.toggleSaved(p.id))),
              ),
            ],
          ]);
        }),
      ]);
}
