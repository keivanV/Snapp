import 'dart:math' show min;
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import '../legacy/theme.dart';
import '../core/utils.dart';
import '../models/shop_models.dart';
import '../state/app_state.dart';
import '../widgets/chain_style.dart';
import '../legacy/common.dart';
import '../legacy/map_fx.dart';
import '../legacy/map_helpers.dart';
import '../legacy/mode_switcher.dart';
import 'store_live_screen.dart';

/// Step 1 of "shopping from stores": chain stores around the user on the map.
class ShopsMapScreen extends StatefulWidget {
  /// true when hosted inside the main shell (shows the ride/shop switcher
  /// instead of a back arrow).
  final bool embedded;
  const ShopsMapScreen({super.key, this.embedded = false});

  @override
  State<ShopsMapScreen> createState() => _ShopsMapScreenState();
}

class _ShopsMapScreenState extends State<ShopsMapScreen> {
  final MapController _map = MapController();
  final ScrollController _list = ScrollController();
  LatLng _center = AppState.myPlace.pos;
  late List<Store> _all = generateStores(_center);
  Chain? _chain;
  Store? _sel;
  bool _locating = false;

  static const _fitPadding = EdgeInsets.fromLTRB(36, 190, 36, 330);

  @override
  void initState() {
    super.initState();
    _sel = _all.first;
    WidgetsBinding.instance.addPostFrameCallback((_) => _locate(silent: true));
  }

  @override
  void dispose() {
    _list.dispose();
    super.dispose();
  }

  List<Store> get _shown =>
      _chain == null ? _all : _all.where((s) => s.chain.id == _chain!.id).toList();

  void _select(Store s) {
    setState(() => _sel = s);
    try {
      _map.move(LatLng(s.pos.latitude - .0016, s.pos.longitude), 15.2);
    } catch (_) {}
    final i = _shown.indexWhere((e) => e.id == s.id);
    if (i >= 0 && _list.hasClients) {
      _list.animateTo(
        min(i * 258.0, _list.position.maxScrollExtent),
        duration: const Duration(milliseconds: 320),
        curve: Curves.easeOutCubic,
      );
    }
  }

  void _setChain(Chain? c) {
    setState(() {
      _chain = c;
      final s = _shown;
      _sel = s.isEmpty ? null : s.first;
    });
    if (_list.hasClients) _list.jumpTo(0);
    _fit();
  }

  void _fit() {
    try {
      _map.fitCamera(CameraFit.coordinates(
        coordinates: [_center, ..._shown.map((s) => s.pos)],
        padding: _fitPadding,
        maxZoom: 15.5,
      ));
    } catch (_) {}
  }

  /// Reads the device GPS and rebuilds the store list around the new position.
  Future<void> _locate({bool silent = false}) async {
    if (_locating) return;
    setState(() => _locating = true);
    final err = await AppScope.read(context).locate();
    if (!mounted) return;
    setState(() => _locating = false);
    if (err != null) {
      if (!silent) toast(context, err, error: true);
      return;
    }
    final here = AppState.myPlace.pos;
    setState(() {
      _center = here;
      _all = generateStores(here);
      final s = _shown;
      _sel = s.isEmpty ? null : s.first;
    });
    if (_list.hasClients) _list.jumpTo(0);
    _fit();
    if (!silent) toast(context, 'فروشگاه‌ها بر اساس موقعیت فعلی شما به‌روز شد');
  }

  void _enter(Store s) {
    Navigator.of(context).push(fadeRoute(StoreLiveScreen(store: s)));
  }

  @override
  Widget build(BuildContext context) {
    final p = context.p;
    final shown = _shown;
    final markers = <Marker>[userMarker(_center), for (final s in shown) _storeMarker(s)];
    final tone = _sel == null ? null : chainTheme(_sel!.chain);

    return Scaffold(
      body: Stack(
        children: [
          FlutterMap(
            mapController: _map,
            options: MapOptions(
              initialCenter: _center,
              initialZoom: 14,
              minZoom: 9,
              maxZoom: 18.5,
              interactionOptions: const InteractionOptions(
                flags: InteractiveFlag.all & ~InteractiveFlag.rotate,
              ),
              initialCameraFit: CameraFit.coordinates(
                coordinates: [_center, ..._all.map((s) => s.pos)],
                padding: _fitPadding,
                maxZoom: 15.5,
              ),
            ),
            children: [
              baseTiles(p.dark),
              MarkerLayer(markers: markers),
            ],
          ),
          const MapAtmosphere(shop: true),
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            height: 180,
            child: IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [alpha(p.bg, .9), alpha(p.bg, 0)],
                  ),
                ),
              ),
            ),
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(14, 10, 14, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      if (!widget.embedded) ...[
                        RoundIconButton(
                          icon: Icons.arrow_forward_rounded,
                          onTap: () => Navigator.of(context).pop(),
                        ),
                        const SizedBox(width: 10),
                      ],
                      Expanded(
                        child: ModeSwitcher(
                          shopColor: tone?.primary,
                          shopColorDeep: tone?.secondary,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  SizedBox(
                    height: 40,
                    child: ListView(
                      scrollDirection: Axis.horizontal,
                      children: [
                        _chip('همه', null, Brand.tintForMode(true)),
                        for (final c in kChains) _chip(c.name, c, c.color),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      const MapAttribution(),
                      const Spacer(),
                      RoundIconButton(
                        icon: _locating ? Icons.hourglass_top_rounded : Icons.my_location_rounded,
                        color: tone?.primary ?? Brand.tintForMode(true),
                        onTap: _locating ? null : () => _locate(),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
                SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 0, 12, 10),
                child: GlassCard(
                  radius: 32,
                  padding: const EdgeInsets.fromLTRB(0, 10, 0, 14),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 42,
                        height: 4,
                        decoration: BoxDecoration(
                          color: p.border,
                          borderRadius: BorderRadius.circular(4),
                        ),
                      ),
                      const SizedBox(height: 10),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 18),
                        child: Row(
                          children: [
                            Icon(Icons.near_me_rounded, size: 15, color: tone?.primary ?? Brand.coral),
                            const SizedBox(width: 6),
                            Text('${Fa.digits(shown.length)} فروشگاه نزدیک شما',
                                style: TextStyle(
                                    color: p.sub, fontSize: 12.5, fontWeight: FontWeight.w700)),
                          ],
                        ),
                      ),
                      const SizedBox(height: 10),
                      SizedBox(
                        height: 118,
                        child: ListView.separated(
                          controller: _list,
                          scrollDirection: Axis.horizontal,
                          padding: const EdgeInsets.symmetric(horizontal: 14),
                          itemCount: shown.length,
                          separatorBuilder: (_, __) => const SizedBox(width: 12),
                          itemBuilder: (_, i) => _storeCard(shown[i]),
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                        child: GradientButton(
                          label: _sel == null
                              ? 'یک فروشگاه را انتخاب کنید'
                              : 'ورود به فروشگاه و دیدن قفسه‌ها',
                          icon: Icons.sensors_rounded,
                          gradient: tone?.gradient ?? Brand.gradientWarm,
                          onPressed: _sel == null ? null : () => _enter(_sel!),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _chip(String label, Chain? c, Color color) {
    final p = context.p;
    final on = _chain?.id == c?.id;
    return Padding(
      padding: const EdgeInsetsDirectional.only(end: 8),
      child: Pressable(
        onTap: () => _setChain(c),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(horizontal: 14),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: on ? color : alpha(p.surface, .94),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: on ? color : p.border),
            boxShadow: on
                ? [BoxShadow(color: alpha(color, .4), blurRadius: 12, offset: const Offset(0, 4))]
                : null,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (c == null)
                Icon(Icons.apps_rounded, size: 17, color: on ? Colors.white : color)
              else
                ChainLogo(chain: c, size: 22, ring: on),
              const SizedBox(width: 6),
              Text(label,
                  style: TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 13,
                      color: on ? Colors.white : p.text)),
            ],
          ),
        ),
      ),
    );
  }

  Marker _storeMarker(Store s) {
    final on = _sel?.id == s.id;
    final t = chainTheme(s.chain);
    return Marker(
      point: s.pos,
      width: 96,
      height: 82,
      child: GestureDetector(
        onTap: () => _select(s),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AnimatedScale(
              scale: on ? 1.2 : 1.0,
              duration: const Duration(milliseconds: 200),
              child: ChainLogo(chain: s.chain, size: 44, ring: true),
            ),
            const SizedBox(height: 4),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
              decoration: BoxDecoration(
                color: on ? t.primary : Colors.white.withAlpha(235),
                borderRadius: BorderRadius.circular(9),
                boxShadow: const [BoxShadow(color: Color(0x33000000), blurRadius: 6)],
              ),
              child: Text(s.chain.name,
                  style: TextStyle(
                      color: on ? Colors.white : const Color(0xFF12172B),
                      fontSize: 10.5,
                      fontWeight: FontWeight.w800)),
            ),
          ],
        ),
      ),
    );
  }

  Widget _storeCard(Store s) {
    final p = context.p;
    final on = _sel?.id == s.id;
    final c = s.chain.color;
    return Pressable(
      onTap: () => on ? _enter(s) : _select(s),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        width: 246,
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: on
              ? alpha(c, .14)
              : (p.dark ? const Color(0x0FFFFFFF) : const Color(0xFFF1F6F3)),
          borderRadius: BorderRadius.circular(chainTheme(s.chain).tileRadius + 8),
          border: Border.all(color: on ? c : Colors.transparent, width: 1.8),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                ChainLogo(chain: s.chain, size: 46),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(s.chain.name,
                          style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 15)),
                      Text('${s.branch} • ${chainTheme(s.chain).slogan}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(color: p.sub, fontSize: 11)),
                    ],
                  ),
                ),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.star_rounded, size: 15, color: Brand.warn),
                    const SizedBox(width: 2),
                    Text(Fa.digits(s.rating.toStringAsFixed(1).replaceAll('.', '٫')),
                        style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 12)),
                  ],
                ),
              ],
            ),
            const Spacer(),
            Row(
              children: [
                const Tag('باز است', color: Brand.ok, icon: Icons.schedule_rounded),
                const SizedBox(width: 8),
                Flexible(
                  child: Text(
                    '${Fa.km(s.km)} • پیک ${Fa.mins(s.pickMin.toDouble())}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(color: p.sub, fontSize: 11),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
