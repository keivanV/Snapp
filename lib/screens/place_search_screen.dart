import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import '../core/theme.dart';
import '../models/models.dart';
import '../services/geo_service.dart';
import '../state/app_state.dart';
import '../widgets/common.dart';
import '../widgets/map_helpers.dart';

enum PlaceTarget { pickup, dest, home, work }

class PlaceSearchScreen extends StatefulWidget {
  final PlaceTarget target;
  const PlaceSearchScreen({super.key, required this.target});

  @override
  State<PlaceSearchScreen> createState() => _PlaceSearchScreenState();
}

class _PlaceSearchScreenState extends State<PlaceSearchScreen> {
  final _ctrl = TextEditingController();
  Timer? _debounce;
  List<Place> _results = [];
  bool _loading = false;
  String _query = '';
  int _token = 0;

  String get _title => switch (widget.target) {
        PlaceTarget.pickup => 'مبدا را انتخاب کنید',
        PlaceTarget.dest => 'مقصد کجاست؟',
        PlaceTarget.home => 'آدرس خانه',
        PlaceTarget.work => 'آدرس محل کار',
      };

  @override
  void dispose() {
    _debounce?.cancel();
    _ctrl.dispose();
    super.dispose();
  }

  void _onChanged(String v) {
    _query = v;
    _debounce?.cancel();
    if (v.trim().isEmpty) {
      setState(() {
        _results = [];
        _loading = false;
      });
      return;
    }
    setState(() => _loading = true);
    _debounce = Timer(const Duration(milliseconds: 450), () async {
      final t = ++_token;
      final app = AppScope.read(context);
      final res = await GeoService.search(v, near: app.pickup?.pos ?? AppState.myPlace.pos);
      if (!mounted || t != _token) return;
      setState(() {
        _results = res;
        _loading = false;
      });
    });
  }

  void _pick(Place p) => Navigator.of(context).pop(p);

  Future<void> _pickOnMap() async {
    final app = AppScope.read(context);
    final start = widget.target == PlaceTarget.pickup
        ? (app.pickup?.pos ?? AppState.myPlace.pos)
        : (app.dest?.pos ?? app.pickup?.pos ?? AppState.myPlace.pos);
    final res = await Navigator.of(context).push<Place>(
      fadeRoute(PickOnMapScreen(initial: start, title: _title)),
    );
    if (res != null && mounted) _pick(res);
  }

  @override
  Widget build(BuildContext context) {
    final p = context.p;
    final app = AppScope.of(context);
    final showSuggestions = _query.trim().isEmpty;
    final saved = <(String, IconData, Place?)>[
      ('خانه', Icons.home_rounded, app.profile.home),
      ('محل کار', Icons.work_rounded, app.profile.work),
    ];
    final showSaved = widget.target == PlaceTarget.dest || widget.target == PlaceTarget.pickup;

    return Scaffold(
      backgroundColor: p.bg,
      appBar: AppBar(title: Text(_title)),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
              child: TextField(
                controller: _ctrl,
                autofocus: true,
                onChanged: _onChanged,
                textInputAction: TextInputAction.search,
                style: TextStyle(color: p.text),
                decoration: InputDecoration(
                  hintText: 'جست‌وجوی نام مکان یا آدرس…',
                  prefixIcon: const Icon(Icons.search_rounded),
                  suffixIcon: _loading
                      ? const Padding(
                          padding: EdgeInsets.all(14),
                          child: SizedBox(
                              width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2.4)),
                        )
                      : (_query.isNotEmpty
                          ? IconButton(
                              icon: const Icon(Icons.close_rounded),
                              onPressed: () {
                                _ctrl.clear();
                                _onChanged('');
                              },
                            )
                          : null),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                children: [
                  Expanded(
                    child: SoftButton(
                        label: 'انتخاب روی نقشه',
                        icon: Icons.pin_drop_rounded,
                        color: Brand.primary,
                        onTap: _pickOnMap),
                  ),
                  if (widget.target == PlaceTarget.pickup) ...[
                    const SizedBox(width: 10),
                    Expanded(
                      child: SoftButton(
                          label: 'موقعیت من',
                          icon: Icons.my_location_rounded,
                          color: Brand.accent,
                          onTap: () async {
                            await AppScope.read(context).locate();
                            if (mounted) _pick(AppState.myPlace);
                          }),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 6),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                children: [
                  if (showSuggestions) ...[
                    if (showSaved) ...[
                      _heading('مکان‌های ذخیره‌شده'),
                      Row(
                        children: [
                          for (final s in saved)
                            Expanded(
                              child: Padding(
                                padding: const EdgeInsets.only(left: 8),
                                child: Material(
                                  color: alpha(Brand.primary, .1),
                                  borderRadius: BorderRadius.circular(16),
                                  child: InkWell(
                                    borderRadius: BorderRadius.circular(16),
                                    onTap: s.$3 == null
                                        ? () => toast(context, 'ابتدا ${s.$1} را از پروفایل تنظیم کنید', error: true)
                                        : () => _pick(s.$3!),
                                    child: Padding(
                                      padding: const EdgeInsets.all(12),
                                      child: Row(
                                        children: [
                                          Icon(s.$2, color: Brand.primary),
                                          const SizedBox(width: 10),
                                          Expanded(
                                            child: Column(
                                              crossAxisAlignment: CrossAxisAlignment.start,
                                              children: [
                                                Text(s.$1,
                                                    style: TextStyle(
                                                        color: p.text, fontWeight: FontWeight.w800)),
                                                Text(s.$3?.name ?? 'تنظیم نشده',
                                                    maxLines: 1,
                                                    overflow: TextOverflow.ellipsis,
                                                    style: TextStyle(color: p.sub, fontSize: 11.5)),
                                              ],
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ],
                    if (app.recents.isNotEmpty) ...[
                      _heading('اخیر'),
                      for (final r in app.recents) _tile(r, Icons.history_rounded),
                    ],
                    _heading('مکان‌های محبوب'),
                    for (final g in Gazetteer.places.take(10)) _tile(g, Icons.place_rounded),
                  ] else ...[
                    if (_results.isEmpty && !_loading)
                      Padding(
                        padding: const EdgeInsets.only(top: 60),
                        child: Column(
                          children: [
                            Icon(Icons.search_off_rounded, size: 56, color: p.sub),
                            const SizedBox(height: 12),
                            Text('نتیجه‌ای پیدا نشد.\nمی‌توانید مکان را روی نقشه انتخاب کنید.',
                                textAlign: TextAlign.center,
                                style: TextStyle(color: p.sub, height: 1.8)),
                          ],
                        ),
                      ),
                    for (final r in _results) _tile(r, Icons.place_rounded),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _heading(String t) => Padding(
        padding: const EdgeInsets.fromLTRB(4, 14, 4, 6),
        child: Text(t,
            style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15, color: context.p.text)),
      );

  Widget _tile(Place place, IconData icon) {
    final p = context.p;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: () => _pick(place),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
          child: Row(
            children: [
              IconCircle(icon: icon, color: Brand.primary, size: 42),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(place.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15, color: p.text)),
                    const SizedBox(height: 2),
                    Text(place.address,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(color: p.sub, fontSize: 12.5)),
                  ],
                ),
              ),
              Icon(Icons.north_west_rounded, size: 18, color: p.sub),
            ],
          ),
        ),
      ),
    );
  }
}

// ═════════════════ Pick a point on the map ═════════════════
class PickOnMapScreen extends StatefulWidget {
  final LatLng initial;
  final String title;
  const PickOnMapScreen({super.key, required this.initial, required this.title});

  @override
  State<PickOnMapScreen> createState() => _PickOnMapScreenState();
}

class _PickOnMapScreenState extends State<PickOnMapScreen> {
  final MapController _map = MapController();
  late LatLng _center = widget.initial;
  Place? _place;
  bool _moving = false;
  bool _loading = true;
  Timer? _debounce;
  int _token = 0;

  @override
  void initState() {
    super.initState();
    _resolve();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _map.dispose();
    super.dispose();
  }

  void _schedule() {
    _debounce?.cancel();
    setState(() {
      _loading = true;
      _moving = true;
    });
    _debounce = Timer(const Duration(milliseconds: 550), _resolve);
  }

  Future<void> _resolve() async {
    final t = ++_token;
    final c = _center;
    final place = await GeoService.reverse(c, snapToRoad: true);
    if (!mounted || t != _token) return;
    setState(() {
      _place = place;
      _loading = false;
      _moving = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final p = context.p;
    return Scaffold(
      body: Stack(
        children: [
          FlutterMap(
            mapController: _map,
            options: MapOptions(
              initialCenter: widget.initial,
              initialZoom: 15.5,
              minZoom: 9,
              maxZoom: 18.5,
              onPositionChanged: (camera, hasGesture) {
                _center = camera.center;
                if (hasGesture) _schedule();
              },
            ),
            children: [baseTiles(p.dark)],
          ),
          // centre pin
          Center(
            child: Padding(
              padding: const EdgeInsets.only(bottom: 54),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                curve: Curves.easeOut,
                transform: Matrix4.translationValues(0, _moving ? -14 : 0, 0),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 52,
                      height: 52,
                      decoration: BoxDecoration(
                        gradient: Brand.gradient,
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.white, width: 3.5),
                        boxShadow: [BoxShadow(color: alpha(Brand.primary, .6), blurRadius: 18)],
                      ),
                      child: const Icon(Icons.place_rounded, color: Colors.white, size: 28),
                    ),
                    Container(width: 4, height: 14, color: Brand.primary),
                  ],
                ),
              ),
            ),
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Row(
                children: [
                  RoundIconButton(
                      icon: Icons.arrow_forward_rounded, onTap: () => Navigator.of(context).pop()),
                  const SizedBox(width: 12),
                  Expanded(
                    child: GlassCard(
                      radius: 20,
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                      child: Text(widget.title,
                          style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
                    ),
                  ),
                ],
              ),
            ),
          ),
          Align(
            alignment: Alignment.bottomCenter,
            child: SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: GlassCard(
                  radius: 28,
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Row(
                        children: [
                          const IconCircle(icon: Icons.place_rounded, color: Brand.primary),
                          const SizedBox(width: 12),
                          Expanded(
                            child: _loading
                                ? Text('در حال یافتن آدرس…', style: TextStyle(color: p.sub))
                                : Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(_place?.name ?? '',
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                              fontWeight: FontWeight.w800, fontSize: 16)),
                                      Text(_place?.address ?? '',
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(color: p.sub, fontSize: 12.5)),
                                    ],
                                  ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      GradientButton(
                        label: 'تایید این نقطه',
                        icon: Icons.check_rounded,
                        onPressed: (_loading || _place == null)
                            ? null
                            : () => Navigator.of(context).pop(_place),
                      ),
                      const MapAttribution(),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
