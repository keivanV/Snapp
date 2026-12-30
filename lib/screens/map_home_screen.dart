import 'dart:async';
import 'dart:math' show Random, atan2, cos, max, pi, pow;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import '../core/theme.dart';
import '../core/utils.dart';
import '../core/visuals.dart';
import '../models/models.dart';
import '../services/geo_service.dart';
import '../state/app_state.dart';
import '../widgets/common.dart';
import '../widgets/fx.dart';
import '../widgets/dialogs.dart';
import '../widgets/map_fx.dart';
import '../widgets/map_helpers.dart';
import '../widgets/mode_switcher.dart';
import '../widgets/route_layer.dart';
import 'club_screen.dart';
import 'extras_screens.dart';
import 'monitor_screen.dart';
import 'place_search_screen.dart';
import 'rating_screen.dart';
import 'schedule_screen.dart';

class MapHomeScreen extends StatefulWidget {
  const MapHomeScreen({super.key});

  @override
  State<MapHomeScreen> createState() => _MapHomeScreenState();
}

class _Nearby {
  LatLng pos;
  double dLat;
  double dLng;
  final VehicleType v;
  _Nearby(this.pos, this.dLat, this.dLng, this.v);
}

class _MapHomeScreenState extends State<MapHomeScreen> with SingleTickerProviderStateMixin {
  final List<_Nearby> _nearby = [];
  final Random _rng = Random();
  Timer? _nearTimer;
  LatLng? _nearCenter;

  void _seedNearby() {
    final c = AppState.myPlace.pos;
    _nearCenter = c;
    _nearby.clear();
    for (var i = 0; i < 10; i++) {
      final v = i % 3 == 0
          ? VehicleType.bike
          : (i % 3 == 1 ? VehicleType.economy : (i % 2 == 0 ? VehicleType.comfort : VehicleType.premium));
      _nearby.add(_Nearby(
        LatLng(c.latitude + (_rng.nextDouble() - .5) * .016, c.longitude + (_rng.nextDouble() - .5) * .02),
        (_rng.nextDouble() - .5) * .00018,
        (_rng.nextDouble() - .5) * .00022,
        v,
      ));
    }
  }

  void _tickNearby() {
    if (!mounted) return;
    final ph = _app.phase;
    if (ph != RidePhase.idle && ph != RidePhase.planning) return;
    final c = AppState.myPlace.pos;
    if (_nearCenter == null ||
        (c.latitude - _nearCenter!.latitude).abs() > .01 ||
        (c.longitude - _nearCenter!.longitude).abs() > .01) {
      _seedNearby();
    }
    for (final n in _nearby) {
      n.pos = LatLng(n.pos.latitude + n.dLat, n.pos.longitude + n.dLng);
      if ((n.pos.latitude - c.latitude).abs() > .009) n.dLat = -n.dLat;
      if ((n.pos.longitude - c.longitude).abs() > .011) n.dLng = -n.dLng;
      if (_rng.nextInt(10) == 0) {
        n.dLat += (_rng.nextDouble() - .5) * .00008;
        n.dLng += (_rng.nextDouble() - .5) * .0001;
      }
    }
    setState(() {});
  }

  final MapController _map = MapController();
  late final AnimationController _camC =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 900));
  LatLng? _camFrom;
  LatLng? _camTo;
  bool _ready = false;
  bool _follow = true;
  bool _pin = false;
  RidePhase _lastPhase = RidePhase.idle;
  int _lastRoutesVersion = 0;
  late AppState _app;

  @override
  void initState() {
    super.initState();
    _app = AppScope.read(context);
    _app.addListener(_onApp);
    _camC.addListener(_camTick);
    _locate(silent: true);
    _seedNearby();
    _nearTimer = Timer.periodic(const Duration(milliseconds: 900), (_) => _tickNearby());
  }

  @override
  void dispose() {
    _nearTimer?.cancel();
    _app.removeListener(_onApp);
    _camC.dispose();
    _map.dispose();
    super.dispose();
  }

  // ───────────── camera logic ─────────────
  void _fit(List<LatLng> pts, {double bottomFrac = .5}) {
    if (!_ready || pts.length < 2) return;
    final h = MediaQuery.of(context).size.height;
    try {
      _map.fitCamera(CameraFit.bounds(
        bounds: LatLngBounds.fromPoints(pts),
        padding: EdgeInsets.fromLTRB(44, h * .2, 44, h * bottomFrac),
        maxZoom: 16.5,
      ));
    } catch (_) {}
  }

  /// Centre point that keeps the car in the upper-middle of the screen
  /// (the bottom panel covers the lower part).
  LatLng _followCenter(LatLng car, double zoom) {
    final h = MediaQuery.of(context).size.height;
    final degPerPx = 360 / (256 * (1 << zoom.floor())) * cos(car.latitude * pi / 180);
    return LatLng(car.latitude - h * .14 * degPerPx, car.longitude);
  }

  void _moveTo(LatLng p, {double? zoom}) {
    if (!_ready) return;
    try {
      _map.move(p, zoom ?? _map.camera.zoom);
    } catch (_) {}
  }

  void _onApp() {
    if (!mounted) return;
    final a = _app;
    if (a.phase != _lastPhase) {
      final prev = _lastPhase;
      _lastPhase = a.phase;
      switch (a.phase) {
        case RidePhase.planning:
          if (a.route != null) _fit(a.route!.points, bottomFrac: .56);
        case RidePhase.idle:
          _follow = true;
          _moveTo(AppState.myPlace.pos, zoom: 14.5);
        case RidePhase.arriving:
          _follow = true;
          if (a.driverPos != null && a.pickup != null) {
            _fit([a.driverPos!, a.pickup!.pos], bottomFrac: .5);
          }
        case RidePhase.onTrip:
          // show the whole route and let the car visibly travel along it
          _follow = false;
          if (a.route != null) _fit(a.route!.points, bottomFrac: .5);
        case RidePhase.completed:
          if (prev == RidePhase.onTrip) {
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (!mounted) return;
              Navigator.of(context).push(fadeRoute(const RatingScreen()));
            });
          }
        default:
          break;
      }
    }
    if (a.routesVersion != _lastRoutesVersion) {
      _lastRoutesVersion = a.routesVersion;
      if (a.phase == RidePhase.planning && a.route != null) {
        _fit(a.route!.points, bottomFrac: .56);
      }
    }
    if (_follow &&
        a.driverPos != null &&
        (a.phase == RidePhase.onTrip || a.phase == RidePhase.arriving) &&
        a.phase == _lastPhase) {
      _softFollow(a.driverPos!, a.phase == RidePhase.onTrip);
    }
  }

  /// Lets the vehicle travel across the screen and only glides the camera
  /// once it gets close to the edge (instead of pinning the car in place).
  void _softFollow(LatLng car, bool trip) {
    if (!_ready) return;
    try {
      final cam = _map.camera;
      final z = cam.zoom;
      final target = trip ? _followCenter(car, z) : car;
      final pxPerDeg = 256 * pow(2, z) / 360;
      final dx = (target.longitude - cam.center.longitude) * pxPerDeg;
      final dy = (target.latitude - cam.center.latitude) * pxPerDeg / cos(cam.center.latitude * pi / 180);
      if (_camC.isAnimating || (dx.abs() < 110 && dy.abs() < 110)) return;
      _camFrom = cam.center;
      _camTo = target;
      _camC.forward(from: 0);
    } catch (_) {}
  }

  void _camTick() {
    final f = _camFrom;
    final t = _camTo;
    if (f == null || t == null || !_ready || !_follow) return;
    final v = Curves.easeInOutCubic.transform(_camC.value);
    _moveTo(LatLng(
      f.latitude + (t.latitude - f.latitude) * v,
      f.longitude + (t.longitude - f.longitude) * v,
    ));
  }

  // ───────────── actions ─────────────
  Future<void> _locate({bool silent = false}) async {
    final err = await _app.locate();
    if (!mounted) return;
    if (err != null) {
      if (!silent) toast(context, err, error: true);
    } else {
      _moveTo(AppState.myPlace.pos, zoom: 15.5);
    }
  }

  Future<void> _chooseDest() async {
    final p = await Navigator.of(context)
        .push<Place>(fadeRoute(const PlaceSearchScreen(target: PlaceTarget.dest)));
    if (p != null && mounted) await AppScope.read(context).setDestination(p);
  }

  Future<void> _choosePickup() async {
    final p = await Navigator.of(context)
        .push<Place>(fadeRoute(const PlaceSearchScreen(target: PlaceTarget.pickup)));
    if (p != null && mounted) await AppScope.read(context).setPickup(p);
  }

  Future<void> _quickDest(Place? p, String label) async {
    if (p == null) {
      toast(context, '$label را از بخش «من» تنظیم کنید', error: true);
      return;
    }
    await AppScope.read(context).setDestination(p);
  }

  // ───────────── build ─────────────
  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final p = context.p;
    final phase = app.phase;

    final markers = <Marker>[];
    final routeLayers = <Widget>[];
    final rt = app.route;
    final routeVisible = phase == RidePhase.planning ||
        phase == RidePhase.searching ||
        phase == RidePhase.arriving ||
        phase == RidePhase.waiting ||
        phase == RidePhase.onTrip;
    // while the driver is still coming, the future trip is shown quietly
    final muted = phase == RidePhase.arriving || phase == RidePhase.waiting;

    if (rt != null && routeVisible) {
      final onTrip = phase == RidePhase.onTrip;
      final total = rt.distanceKm <= 0 ? 1.0 : rt.distanceKm;
      routeLayers.add(RouteLayer(
        key: const ValueKey('main-route'),
        points: rt.points,
        alternatives: phase == RidePhase.planning
            ? [
                for (var i = 0; i < app.routeOptions.length; i++)
                  if (i != app.routeIndex) app.routeOptions[i].points,
              ]
            : const [],
        traveled: onTrip ? app.traveledPath : const [],
        progress: onTrip ? (app.distanceDone / total).clamp(0.0, 1.0) : 0,
        colors: muted
            ? const [Color(0xFFB8C0C8), Color(0xFFB8C0C8)]
            : const [Color(0xFF4F46E5), Color(0xFF818CF8), Color(0xFF4F46E5)],
        flow: !muted && phase != RidePhase.searching,
      ));
    }

    // Driver's approach to the pickup: cooler colours, so it never gets mixed up
    // with the trip itself.
    if ((phase == RidePhase.arriving || phase == RidePhase.waiting) &&
        app.approachPath.length > 1) {
      routeLayers.add(RouteLayer(
        key: const ValueKey('approach-route'),
        points: app.approachPath,
        traveled: app.approachTraveled,
        colors: const [Color(0xFF3730A3), Color(0xFF6366F1), Color(0xFF3730A3)],
        progress: app.approachPath.length > 1 && app.approachTraveled.length > 1
            ? (app.approachTraveled.length / app.approachPath.length).clamp(0.0, 1.0)
            : 0,
      ));
    }

    // Dotted walking links between the exact chosen points and the road.
    final links = <Polyline>[];
    if (rt != null && phase != RidePhase.idle) {
      for (final acc in [rt.startAccess, rt.endAccess]) {
        if (acc.length > 1) {
          links.addAll(dashedLine(acc.first, acc.last, Brand.primary));
        }
      }
    }

    if (phase == RidePhase.idle || phase == RidePhase.planning) {
      // fewer, calmer vehicles: only a handful of the selected type while planning
      final limit = phase == RidePhase.planning ? 4 : 6;
      var shown = 0;
      for (final n in _nearby) {
        if (phase == RidePhase.planning && n.v != app.vehicle) continue;
        if (shown++ >= limit) break;
        markers.add(nearbyMarker(n.pos, n.v));
      }
      markers.add(userMarker(AppState.myPlace.pos));
    }
    if (_pin && (phase == RidePhase.idle || phase == RidePhase.planning)) {
      markers.add(youAreHereMarker(AppState.myPlace.pos));
    }
    if (phase != RidePhase.idle && app.pickup != null) {
      markers.add(pinMarker(app.pickup!.pos, Brand.primary, Icons.trip_origin_rounded));
    }
    if (phase != RidePhase.idle && app.dest != null) {
      markers.add(pinMarker(app.dest!.pos, Brand.danger, Icons.flag_rounded));
    }
    final showCar = app.driverPos != null &&
        (phase == RidePhase.arriving || phase == RidePhase.waiting || phase == RidePhase.onTrip);

    return Stack(
      children: [
        FlutterMap(
          mapController: _map,
          options: MapOptions(
            initialCenter: AppState.myPlace.pos,
            initialZoom: 14.5,
            minZoom: 8,
            maxZoom: 18.5,
            interactionOptions: const InteractionOptions(
              flags: InteractiveFlag.all & ~InteractiveFlag.rotate,
            ),
            onMapReady: () {
              _ready = true;
              if (_app.hasRealLocation) _moveTo(AppState.myPlace.pos, zoom: 15.5);
            },
            onPositionChanged: (cam, hasGesture) {
              if (hasGesture && _follow) setState(() => _follow = false);
            },
          ),
          children: [
            baseTiles(p.dark),
            PolylineLayer(polylines: links),
            ...routeLayers,
            MarkerLayer(markers: markers),
            if (showCar)
              _GlidingCar(
                pos: app.driverPos!,
                vehicle: app.vehicle,
                ms: phase == RidePhase.arriving ? 600 : 300,
              ),
          ],
        ),
        const MapAtmosphere(),
        // soft top gradient for legibility
        Positioned(
          top: 0,
          left: 0,
          right: 0,
          height: 140,
          child: IgnorePointer(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [alpha(p.bg, .85), alpha(p.bg, 0)],
                ),
              ),
            ),
          ),
        ),
        SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(14, 10, 14, 0),
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 300),
              child: KeyedSubtree(
                key: ValueKey(phase),
                child: _topBar(app),
              ),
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
                      icon: _follow && app.driverPos != null
                          ? Icons.navigation_rounded
                          : Icons.my_location_rounded,
                      color: Brand.primary,
                      onTap: () {
                        setState(() => _follow = true);
                        if (app.driverPos != null &&
                            (phase == RidePhase.onTrip || phase == RidePhase.arriving)) {
                          _moveTo(app.driverPos!, zoom: 16);
                        } else if (phase == RidePhase.planning && app.route != null) {
                          _fit(app.route!.points, bottomFrac: .56);
                        } else {
                          setState(() => _pin = true);
                          _moveTo(AppState.myPlace.pos, zoom: 15);
                          _locate();
                        }
                      },
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 10),
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 0, 12, 10),
                child: SafeArea(
                  top: false,
                  child: AnimatedSize(
                    duration: const Duration(milliseconds: 320),
                    curve: Curves.easeOutCubic,
                    alignment: Alignment.bottomCenter,
                    child: AnimatedSwitcher(
                      duration: const Duration(milliseconds: 320),
                      switchInCurve: Curves.easeOutCubic,
                      transitionBuilder: (c, a) => FadeTransition(
                        opacity: a,
                        child: SlideTransition(
                          position: Tween<Offset>(begin: const Offset(0, .12), end: Offset.zero)
                              .animate(a),
                          child: c,
                        ),
                      ),
                      child: KeyedSubtree(
                        key: ValueKey(
                            phase == RidePhase.arriving || phase == RidePhase.waiting
                                ? 'driver1'
                                : phase),
                        child: _panel(app),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  // ───────────── top bar ─────────────
  Widget _topBar(AppState app) {
    final p = context.p;
    switch (app.phase) {
      case RidePhase.idle:
        return Row(
          children: [
            const Expanded(child: ModeSwitcher()),
            const SizedBox(width: 8),
            Stack(
              clipBehavior: Clip.none,
              children: [
                RoundIconButton(
                  icon: Icons.notifications_rounded,
                  onTap: () => Navigator.of(context).push(fadeRoute(const NotificationsScreen())),
                ),
                if (app.unreadCount > 0)
                  Positioned(
                    top: -3,
                    right: -3,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: Brand.danger,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: p.bg, width: 1.5),
                      ),
                      child: Text(Fa.digits(app.unreadCount),
                          style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.w800)),
                    ),
                  ),
              ],
            ),
            const SizedBox(width: 8),
            RoundIconButton(
              icon: p.dark ? Icons.light_mode_rounded : Icons.dark_mode_rounded,
              onTap: () => app.setDark(!p.dark),
            ),
          ],
        );
      case RidePhase.planning:
        return Align(
          alignment: AlignmentDirectional.centerStart,
          child: RoundIconButton(icon: Icons.arrow_forward_rounded, onTap: app.cancelPlanning),
        );
      case RidePhase.searching:
        return const SizedBox.shrink();
      default:
        return _statusChip(app);
    }
  }

  Widget _statusChip(AppState app) {
    String t;
    Color c;
    IconData ic;
    switch (app.phase) {
      case RidePhase.arriving:
        t = 'راننده تا ${Fa.secs(app.etaSeconds)} دیگر می‌رسد';
        c = Brand.cyan;
        ic = Icons.directions_car_rounded;
      case RidePhase.waiting:
        t = 'راننده رسید • کد سفر را اعلام کنید';
        c = Brand.primary;
        ic = Icons.check_circle_rounded;
      default:
        final remain = max(0.0, (app.route?.distanceKm ?? 0) - app.distanceDone);
        t = app.sosActive
            ? 'هشدار SOS فعال است'
            : '${Fa.km(remain)} تا مقصد • ${Fa.mins(app.etaSeconds / 60)}';
        c = app.sosActive ? Brand.danger : Brand.ok;
        ic = app.sosActive ? Icons.sos_rounded : Icons.shield_rounded;
    }
    return Center(
      child: GlassCard(
        radius: 22,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(ic, color: c, size: 20),
            const SizedBox(width: 10),
            Flexible(child: Text(t, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14))),
          ],
        ),
      ),
    );
  }

  // ───────────── panels ─────────────
  Widget _panel(AppState app) {
    switch (app.phase) {
      case RidePhase.idle:
        return _IdlePanel(onDest: _chooseDest, onQuick: _quickDest);
      case RidePhase.planning:
        return _PlanningPanel(onPickup: _choosePickup, onDest: _chooseDest);
      case RidePhase.searching:
        return const _SearchingPanel();
      case RidePhase.arriving:
      case RidePhase.waiting:
      case RidePhase.onTrip:
        return const _DriverPanel();
      case RidePhase.completed:
        return GlassCard(
          radius: 32,
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 18),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const _Handle(),
              const SizedBox(height: 8),
              const Icon(Icons.check_circle_rounded, color: Brand.ok, size: 52),
              const SizedBox(height: 10),
              const Text('به مقصد رسیدید 🎉',
                  style: TextStyle(fontWeight: FontWeight.w900, fontSize: 18)),
              const SizedBox(height: 16),
              GradientButton(
                label: 'امتیاز به راننده',
                icon: Icons.star_rounded,
                onPressed: () =>
                    Navigator.of(context).push(fadeRoute(const RatingScreen())),
              ),
            ],
          ),
        );
    }
  }
}

// ═════════════════════ shared panel bits ═════════════════════
class _Handle extends StatelessWidget {
  const _Handle();
  @override
  Widget build(BuildContext context) => const SheetHandle();
}

// ═════════════════════ idle ═════════════════════
/// Same bottom-sheet language as the shops panel: one GlassCard (r=32),
/// handle, content, GradientButton.
class _IdlePanel extends StatelessWidget {
  final VoidCallback onDest;
  final void Function(Place?, String) onQuick;
  const _IdlePanel({required this.onDest, required this.onQuick});

  Widget _quickCard(
    BuildContext context, {
    required IconData icon,
    required String label,
    required Color color,
    required VoidCallback onTap,
  }) {
    final p = context.p;
    return Pressable(
      onTap: onTap,
      child: Container(
        width: 118,
        padding: const EdgeInsets.fromLTRB(12, 12, 12, 12),
        decoration: BoxDecoration(
          color: p.dark ? const Color(0x0FFFFFFF) : const Color(0xFFF1F5F9),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: Colors.transparent, width: 1.8),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: alpha(color, .14),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: color, size: 22),
            ),
            const SizedBox(height: 10),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: p.text,
                fontWeight: FontWeight.w800,
                fontSize: 13,
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final p = context.p;
    return GlassCard(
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
          const SizedBox(height: 12),
          // Search row (same role as store list header)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Pressable(
              onTap: onDest,
              child: Container(
                height: 52,
                padding: const EdgeInsets.symmetric(horizontal: 14),
                decoration: BoxDecoration(
                  color: p.dark ? const Color(0x14FFFFFF) : const Color(0xFFF1F5F9),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: p.border),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.search_rounded, color: Brand.primary, size: 24),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'کجا می‌خوای بری؟',
                        style: TextStyle(
                          color: p.sub,
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    Icon(Icons.arrow_back_ios_new_rounded, size: 16, color: p.sub),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 18),
            child: Row(
              children: [
                Icon(Icons.my_location_rounded, size: 15, color: Brand.primary),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    'موقعیت فعلی • بلوار صدرا، خیابان بهار',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: p.sub,
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          // Quick destinations — horizontal cards like store list
          SizedBox(
            height: 100,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 14),
              children: [
                _quickCard(
                  context,
                  icon: Icons.home_rounded,
                  label: 'خانه',
                  color: Brand.primary,
                  onTap: () => onQuick(app.profile.home, 'خانه'),
                ),
                const SizedBox(width: 10),
                _quickCard(
                  context,
                  icon: Icons.work_rounded,
                  label: 'محل کار',
                  color: Brand.cyan,
                  onTap: () => onQuick(app.profile.work, 'محل کار'),
                ),
                const SizedBox(width: 10),
                _quickCard(
                  context,
                  icon: Icons.shopping_bag_rounded,
                  label: 'فروشگاه‌ها',
                  color: Brand.ok,
                  onTap: () => app.setMode(ServiceMode.shop),
                ),
                const SizedBox(width: 10),
                _quickCard(
                  context,
                  icon: Icons.confirmation_number_rounded,
                  label: 'گردونه شانس',
                  color: Brand.gold,
                  onTap: () => Navigator.of(context).push(fadeRoute(const ClubScreen())),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
            child: GradientButton(
              label: 'درخواست سفر',
              icon: Icons.directions_car_rounded,
              onPressed: onDest,
            ),
          ),
        ],
      ),
    );
  }
}

// ═════════════════════ planning ═════════════════════
// Placeholder with the same layout as the final panel (shimmer instead of a
// progress bar + temporary text).
class _PlanningSkeleton extends StatefulWidget {
  const _PlanningSkeleton();
  @override
  State<_PlanningSkeleton> createState() => _PlanningSkeletonState();
}

class _PlanningSkeletonState extends State<_PlanningSkeleton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 1300))..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  Widget _box(Color base, Color hi, double t,
      {double? w, required double h, double r = 12}) {
    final x = -1.0 + 3.0 * t;
    return Container(
      width: w,
      height: h,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(r),
        gradient: LinearGradient(
          begin: Alignment(x - 1, 0),
          end: Alignment(x, 0),
          colors: [base, hi, base],
          stops: const [0.25, 0.5, 0.75],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = context.p;
    final base = p.dark ? const Color(0x14FFFFFF) : const Color(0xFFE8EEF6);
    final hi = p.dark ? const Color(0x29FFFFFF) : const Color(0xFFF5F7FB);
    return AnimatedBuilder(
      animation: _c,
      builder: (_, __) {
        final t = _c.value;
        Widget row() => Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Row(
                children: [
                  _box(base, hi, t, w: 48, h: 48, r: 24),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _box(base, hi, t, w: 90, h: 14),
                        const SizedBox(height: 8),
                        _box(base, hi, t, w: 150, h: 10),
                      ],
                    ),
                  ),
                  _box(base, hi, t, w: 56, h: 18),
                ],
              ),
            );
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              height: 112,
              child: Row(
                children: [
                  Expanded(child: _box(base, hi, t, h: 112, r: 20)),
                  const SizedBox(width: 10),
                  Expanded(child: _box(base, hi, t, h: 112, r: 20)),
                ],
              ),
            ),
            const SizedBox(height: 14),
            row(),
            row(),
            row(),
            const SizedBox(height: 4),
            Row(
              children: [
                Expanded(child: _box(base, hi, t, h: 44, r: 16)),
                const SizedBox(width: 10),
                Expanded(child: _box(base, hi, t, h: 44, r: 16)),
              ],
            ),
            const SizedBox(height: 12),
            _box(base, hi, t, h: 44, r: 16),
            const SizedBox(height: 8),
          ],
        );
      },
    );
  }
}

class _PlanningPanel extends StatelessWidget {
  final VoidCallback onPickup;
  final VoidCallback onDest;
  const _PlanningPanel({required this.onPickup, required this.onDest});

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final p = context.p;
    final h = MediaQuery.of(context).size.height;
    final q = app.quote(app.vehicle);
    final ready = !app.loadingRoutes && app.route != null;

    return GlassCard(
      radius: 32,
      padding: const EdgeInsets.fromLTRB(0, 10, 0, 14),
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: h * .62),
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
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // traffic banner
                    _trafficBanner(app),
                    _routeEndsNote(app),
                    const SizedBox(height: 12),
                    if (app.loadingRoutes)
                      const _PlanningSkeleton()
                    else ...[
                      SizedBox(
                        height: 112,
                        child: ListView.separated(
                          scrollDirection: Axis.horizontal,
                          itemCount: app.routeOptions.length,
                          separatorBuilder: (_, __) => const SizedBox(width: 10),
                          itemBuilder: (_, i) => _routeCard(context, app, i),
                        ),
                      ),
                      const SizedBox(height: 14),
                      _vehicleStrip(context, app),
                      const SizedBox(height: 12),
                      _optionsRow(context, app),
                      const SizedBox(height: 12),
                      _payRow(context, app),
                    ],
                  ],
                ),
              ),
            ),
            if (ready)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    TextButton.icon(
                      onPressed: () => _fareSheet(context, app),
                      icon: const Icon(Icons.receipt_long_rounded, size: 18),
                      label: const Text('جزئیات و تقسیم هزینه',
                          style: TextStyle(fontWeight: FontWeight.w700)),
                    ),
                    TextButton.icon(
                      onPressed: () => showScheduleSheet(context),
                      icon: const Icon(Icons.event_available_rounded, size: 18),
                      label: const Text('رزرو برای بعد', style: TextStyle(fontWeight: FontWeight.w700)),
                    ),
                  ],
                ),
              ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
              child: GradientButton(
                label: ready
                    ? 'درخواست ${app.vehicle.title} • ${Fa.toman(q.total)}'
                    : 'درخواست سفر',
                icon: app.vehicle.icon,
                onPressed: ready
                    ? () {
                        final err = app.requestRide();
                        if (err != null) toast(context, err, error: true);
                      }
                    : null,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _trafficBanner(AppState app) {
    final i = Traffic.intensity(DateTime.now());
    final lvl = i > .75 ? 2 : (i > .45 ? 1 : 0);
    return Builder(builder: (context) {
      final c = trafficColor(lvl);
      return Row(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              color: alpha(c, .14),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.traffic_rounded, color: c, size: 16),
                const SizedBox(width: 6),
                Text(
                  Traffic.label(i),
                  style: TextStyle(color: c, fontWeight: FontWeight.w800, fontSize: 12),
                ),
              ],
            ),
          ),
          if (app.surge > 1.15) ...[
            const SizedBox(width: 8),
            Text(
              'تقاضا ×${Fa.digits(app.surge.toStringAsFixed(1).replaceAll('.', '٫'))}',
              style: TextStyle(color: Brand.warn, fontWeight: FontWeight.w800, fontSize: 12),
            ),
          ],
        ],
      );
    });
  }

  /// Shows the exact roads the route starts/ends on, or warns when the line
  /// is only an estimate because the routing server could not be reached.
  Widget _routeEndsNote(AppState app) {
    final r = app.route;
    if (r == null || app.loadingRoutes) return const SizedBox.shrink();
    return Builder(builder: (context) {
      final p = context.p;
      if (r.approximate) {
        return Container(
          margin: const EdgeInsets.only(top: 10),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            color: alpha(Brand.warn, .14),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Row(
            children: [
              const Icon(Icons.warning_amber_rounded, color: Brand.warn, size: 20),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'سرور مسیریابی در دسترس نیست؛ این مسیر فقط تقریبی است و روی خیابان‌ها منطبق نیست.',
                  style: TextStyle(color: p.text, fontWeight: FontWeight.w700, fontSize: 12),
                ),
              ),
            ],
          ),
        );
      }
      if (r.startRoad == null && r.endRoad == null) return const SizedBox.shrink();
      return Padding(
        padding: const EdgeInsets.only(top: 10),
        child: Row(
          children: [
            Icon(Icons.alt_route_rounded, size: 16, color: p.sub),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                'از ${r.startRoad ?? app.pickup?.name ?? '—'}  به  ${r.endRoad ?? app.dest?.name ?? '—'}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(color: p.sub, fontSize: 12),
              ),
            ),
          ],
        ),
      );
    });
  }

  Widget _routeCard(BuildContext context, AppState app, int i) {
    final p = context.p;
    final r = app.routeOptions[i];
    final on = i == app.routeIndex;
    return SizedBox(
      width: 190,
      child: SelectCard(
        selected: on,
        onTap: () => app.selectRoute(i),
        padding: const EdgeInsets.all(12),
        radius: 18,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(r.title,
                      style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 14.5)),
                ),
                if (r.tags.contains('fastest'))
                  const Icon(Icons.bolt_rounded, color: Brand.warn, size: 18),
              ],
            ),
            const Spacer(),
            Text(Fa.mins(r.durationMin * app.vehicle.timeFactor),
                style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 18)),
            const SizedBox(height: 2),
            Row(
              children: [
                Text(Fa.km(r.distanceKm), style: TextStyle(color: p.sub, fontSize: 12)),
                const Spacer(),
                TrafficBadge(r.overallLevel),
              ],
            ),
          ],
        ),
      ),
    );
  }

  /// All four vehicle types in one compact row (instead of four tall rows).
  Widget _vehicleStrip(BuildContext context, AppState app) {
    final p = context.p;
    final sel = app.vehicle;
    return Column(
      children: [
        Row(
          children: [
            for (final v in VehicleType.values) ...[
              Expanded(child: _vehicleCard(context, app, v)),
              if (v != VehicleType.values.last) const SizedBox(width: 8),
            ],
          ],
        ),
        const SizedBox(height: 8),
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 220),
          child: Row(
            key: ValueKey(sel),
            children: [
              Icon(Icons.schedule_rounded, size: 14, color: sel.color),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  '${sel.subtitle} • ${Fa.digits(app.nearbyEta(sel))} دقیقه تا رسیدن',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(color: p.sub, fontSize: 12, fontWeight: FontWeight.w600),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _vehicleCard(BuildContext context, AppState app, VehicleType v) {
    final p = context.p;
    final on = app.vehicle == v;
    final q = app.quote(v);
    return SelectCard(
        selected: on,
        onTap: () => app.selectVehicle(v),
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 10),
        radius: 18,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AnimatedScale(
              scale: on ? 1.08 : 1,
              duration: const Duration(milliseconds: 260),
              curve: Curves.easeOutCubic,
              child: IconCircle(icon: v.icon, color: v.color, size: 38),
            ),
            const SizedBox(height: 6),
            Text(v.title,
                maxLines: 1,
                style: TextStyle(
                    fontWeight: FontWeight.w900, fontSize: 12.5, color: p.text)),
            const SizedBox(height: 2),
            Text(Fa.money(q.total),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontWeight: FontWeight.w800, fontSize: 11.5, color: p.sub)),
          ],
        ),
    );
  }

  Widget _optionsRow(BuildContext context, AppState app) {
    return Row(
      children: [
        Expanded(
          child: _optChip(context, 'راننده خانم', Icons.female_rounded, Brand.danger, app.womenDriver,
              app.vehicle != VehicleType.bike, (v) => app.toggleWomen(v)),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _optChip(context, 'سفر آرام', Icons.volume_off_rounded, Brand.primary, app.quiet, true,
              (v) => app.toggleQuiet(v)),
        ),
      ],
    );
  }

  Widget _optChip(BuildContext context, String label, IconData icon, Color c, bool on, bool enabled,
      ValueChanged<bool> onChanged) {
    final p = context.p;
    return SelectCard(
      selected: on,
      enabled: enabled,
      onTap: () => onChanged(!on),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, size: 18, color: on ? p.text : p.sub),
          const SizedBox(width: 6),
          Text(label,
              style: TextStyle(
                  fontWeight: FontWeight.w700, fontSize: 13, color: on ? p.text : p.sub)),
        ],
      ),
    );
  }

  Widget _payRow(BuildContext context, AppState app) {
    final p = context.p;
    return Row(
      children: [
        Expanded(
          child: Pressable(
            onTap: () => _payPicker(context, app),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              decoration: BoxDecoration(
                color: p.fill,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Row(
                children: [
                  Icon(app.pay.icon, size: 20, color: p.text),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      app.pay == PayMethod.wallet
                          ? 'کیف پول (${Fa.money(app.wallet)})'
                          : 'پرداخت نقدی',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
                    ),
                  ),
                  Icon(Icons.keyboard_arrow_down_rounded, color: p.sub),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(width: 10),
        Pressable(
          onTap: () => _promoDialog(context, app),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              color: app.promo != null ? alpha(Brand.ok, .12) : p.fill,
              borderRadius: BorderRadius.circular(16),
              border: app.promo != null ? Border.all(color: Brand.ok, width: 1.4) : null,
            ),
            child: Row(
              children: [
                Icon(Icons.local_offer_rounded, size: 18, color: app.promo != null ? Brand.ok : Brand.warn),
                const SizedBox(width: 6),
                Text(app.promo?.code ?? 'کد تخفیف',
                    style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 13,
                        color: app.promo != null ? Brand.ok : p.text)),
              ],
            ),
          ),
        ),
      ],
    );
  }

  void _fareSheet(BuildContext context, AppState app) {
    final r = app.route;
    if (r == null) return;
    final v = app.vehicle;
    final km = r.distanceKm;
    final min = app.durationFor(v);
    final q = app.quote(v);
    final sub = v.base + v.perKm * km + v.perMin * min;
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        final p = ctx.p;
        Widget row(String a, String b, {Color? c, bool bold = false}) => Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Row(
                children: [
                  Expanded(
                      child: Text(a,
                          style: TextStyle(
                              color: bold ? null : p.sub,
                              fontWeight: bold ? FontWeight.w900 : FontWeight.w500))),
                  Text(b,
                      style: TextStyle(
                          color: c,
                          fontWeight: bold ? FontWeight.w900 : FontWeight.w700,
                          fontSize: bold ? 17 : 14)),
                ],
              ),
            );
        return Container(
          margin: const EdgeInsets.all(12),
          padding: const EdgeInsets.all(20),
          decoration: sheetDecoration(ctx),
          child: SafeArea(
            top: false,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const SheetHandle(),
                Row(
                  children: [
                    IconCircle(icon: v.icon, color: v.color),
                    const SizedBox(width: 12),
                    Text('جزئیات قیمت ${v.title}',
                        style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 17)),
                  ],
                ),
                const SizedBox(height: 12),
                row('کرایه پایه', Fa.toman(v.base)),
                row('مسافت (${Fa.km(km)})', Fa.toman(v.perKm * km)),
                row('زمان (${Fa.mins(min)})', Fa.toman(v.perMin * min)),
                if (app.surge > 1.05)
                  row('ضریب تقاضا ×${Fa.digits(app.surge.toStringAsFixed(2).replaceAll('.', '٫'))}',
                      '+ ${Fa.toman(sub * (app.surge - 1))}',
                      c: Brand.warn),
                if (q.discount > 0) row('تخفیف', '- ${Fa.toman(q.discount)}', c: Brand.ok),
                Divider(color: p.border),
                row('مبلغ نهایی', Fa.toman(q.total), bold: true),
                const SizedBox(height: 10),
                _SplitFare(total: q.total, seats: v.seats),
                const SizedBox(height: 10),
                Text('قیمت نهایی قبل از شروع سفر ثابت می‌شود و با ترافیک تغییر نمی‌کند.',
                    style: TextStyle(color: p.sub, fontSize: 12, height: 1.7)),
              ],
            ),
          ),
        );
      },
    );
  }

  void _payPicker(BuildContext context, AppState app) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        final p = ctx.p;
        return Container(
          margin: const EdgeInsets.all(12),
          padding: const EdgeInsets.all(20),
          decoration: sheetDecoration(ctx),
          child: SafeArea(
            top: false,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const SheetHandle(),
                const Text('روش پرداخت', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 17)),
                const SizedBox(height: 14),
                for (final m in PayMethod.values)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: SelectCard(
                      selected: app.pay == m,
                      radius: 16,
                      padding: const EdgeInsets.all(14),
                      onTap: () {
                        app.setPay(m);
                        Navigator.of(ctx).pop();
                      },
                      child: Row(
                        children: [
                          IconCircle(icon: m.icon, color: p.text),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(m.title, style: const TextStyle(fontWeight: FontWeight.w800)),
                                Text(
                                  m == PayMethod.wallet
                                      ? 'موجودی: ${Fa.toman(app.wallet)}'
                                      : 'پرداخت به راننده در پایان سفر',
                                  style: TextStyle(color: p.sub, fontSize: 12),
                                ),
                              ],
                            ),
                          ),
                          if (app.pay == m) Icon(Icons.check_circle_rounded, color: p.text),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _promoDialog(BuildContext context, AppState app) {
    final ctrl = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) {
        String? err;
        return StatefulBuilder(builder: (ctx, setS) {
          return Dialog(
            child: Padding(
              padding: const EdgeInsets.all(22),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const IconCircle(icon: Icons.local_offer_rounded, color: Brand.warn, size: 56),
                  const SizedBox(height: 14),
                  const Text('کد تخفیف', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 18)),
                  const SizedBox(height: 6),
                  Text('نمونه: SAFARO20 ، WELCOME ، FRIDAY',
                      style: TextStyle(color: ctx.p.sub, fontSize: 12.5)),
                  const SizedBox(height: 14),
                  TextField(
                    controller: ctrl,
                    textDirection: TextDirection.ltr,
                    textCapitalization: TextCapitalization.characters,
                    decoration: InputDecoration(hintText: 'CODE', errorText: err),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      if (app.promo != null)
                        Expanded(
                          child: SoftButton(
                            label: 'حذف کد',
                            color: Brand.danger,
                            onTap: () {
                              app.clearPromo();
                              Navigator.of(ctx).pop();
                            },
                          ),
                        ),
                      if (app.promo != null) const SizedBox(width: 10),
                      Expanded(
                        flex: 2,
                        child: GradientButton(
                          label: 'اعمال',
                          height: 48,
                          onPressed: () {
                            final e = app.applyPromo(ctrl.text);
                            if (e != null) {
                              setS(() => err = e);
                            } else {
                              Navigator.of(ctx).pop();
                              toast(context, app.promo!.title);
                            }
                          },
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          );
        });
      },
    );
  }
}

// ═════════════════════ searching ═════════════════════
class _SearchingPanel extends StatelessWidget {
  const _SearchingPanel();

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final p = context.p;
    return GlassCard(
      radius: 32,
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const _Handle(),
          RadarView(size: 170, icon: app.vehicle.icon),
          const SizedBox(height: 14),
          const Text('در حال یافتن نزدیک‌ترین راننده…',
              style: TextStyle(fontWeight: FontWeight.w900, fontSize: 17)),
          const SizedBox(height: 6),
          Text('${app.vehicle.title} • ${app.pickup?.name ?? ''} ← ${app.dest?.name ?? ''}',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(color: p.sub, fontSize: 13)),
          const SizedBox(height: 18),
          SoftButton(
            label: 'لغو درخواست',
            icon: Icons.close_rounded,
            color: Brand.danger,
            onTap: app.cancelRide,
          ),
        ],
      ),
    );
  }
}

// ═════════════════════ driver / trip ═════════════════════
class _DriverPanel extends StatelessWidget {
  const _DriverPanel();

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final d = app.driver;
    if (d == null) return const SizedBox.shrink();
    final p = context.p;
    final phase = app.phase;
    final onTrip = phase == RidePhase.onTrip;
    final route = app.route;
    final level = route?.levelAt(app.progress) ?? 0;

    return GlassCard(
      radius: 32,
      padding: const EdgeInsets.fromLTRB(18, 12, 18, 16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const _Handle(),
          Row(
            children: [
              Expanded(
                child: Text(
                  switch (phase) {
                    RidePhase.arriving => 'راننده در مسیر مبدا است',
                    RidePhase.waiting => 'راننده منتظر شماست',
                    _ => 'در حال رفتن به ${app.dest?.name ?? 'مقصد'}',
                  },
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 16),
                ),
              ),
              if (phase != RidePhase.waiting)
                Text(
                  onTrip ? Fa.mins(app.etaSeconds / 60) : Fa.secs(app.etaSeconds),
                  style: const TextStyle(
                      fontWeight: FontWeight.w900, fontSize: 16, color: Brand.primary),
                ),
            ],
          ),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: phase == RidePhase.waiting ? null : app.progress,
              minHeight: 7,
              backgroundColor: alpha(p.sub, .18),
              valueColor: AlwaysStoppedAnimation(onTrip ? Brand.ok : Brand.cyan),
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              AvatarCircle(name: d.name, seed: d.name.length, size: 52),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(d.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 15.5)),
                        ),
                        const SizedBox(width: 6),
                        const Icon(Icons.star_rounded, color: Brand.warn, size: 16),
                        Text(Fa.digits(d.rating.toStringAsFixed(1).replaceAll('.', '٫')),
                            style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text('${d.car} • ${d.color}',
                        style: TextStyle(color: p.sub, fontSize: 12.5)),
                    Text('${Fa.digits(d.trips)} سفر • ${Fa.digits(d.years)} سال سابقه',
                        style: TextStyle(color: p.sub, fontSize: 11.5)),
                  ],
                ),
              ),
              PlateView(d.plate, scale: .9),
            ],
          ),
          const SizedBox(height: 14),
          if (!onTrip)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              decoration: BoxDecoration(
                gradient: LinearGradient(colors: [alpha(Brand.primary, .2), alpha(Brand.primary, .14)]),
                borderRadius: BorderRadius.circular(18),
              ),
              child: Row(
                children: [
                  const Icon(Icons.lock_rounded, color: Brand.primary, size: 22),
                  const SizedBox(width: 10),
                  const Expanded(
                    child: Text('کد سفر (فقط هنگام سوار شدن به راننده بگویید)',
                        style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600)),
                  ),
                  Text(Fa.digits(app.tripPin),
                      style: const TextStyle(
                          fontWeight: FontWeight.w900, fontSize: 24, letterSpacing: 4)),
                ],
              ),
            )
          else
            Row(
              children: [
                Expanded(
                    child: InfoTile(
                        icon: Icons.speed_rounded,
                        label: 'کیلومتر بر ساعت',
                        value: Fa.digits(app.speedKmh.round()),
                        color: Brand.cyan)),
                const SizedBox(width: 8),
                Expanded(
                    child: InfoTile(
                        icon: Icons.route_rounded,
                        label: 'طی‌شده',
                        value: Fa.km(app.distanceDone),
                        color: Brand.primary)),
                const SizedBox(width: 8),
                Expanded(
                    child: InfoTile(
                        icon: Icons.traffic_rounded,
                        label: 'ترافیک مسیر',
                        value: trafficLabel(level),
                        color: trafficColor(level))),
              ],
            ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: SoftButton(
                  label: 'تماس',
                  icon: Icons.call_rounded,
                  color: Brand.ok,
                  onTap: () => toast(context, 'تماس امن با ${d.name} (شماره مخفی) برقرار می‌شود'),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: SoftButton(
                  label: 'چت',
                  icon: Icons.chat_bubble_rounded,
                  color: Brand.warn,
                  onTap: () => Navigator.of(context).push(fadeRoute(const DriverChatScreen())),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: SoftButton(
                  label: app.tripShared ? 'فعال' : 'اشتراک',
                  icon: Icons.share_location_rounded,
                  color: Brand.cyan,
                  onTap: () {
                    if (!app.tripShared) {
                      Clipboard.setData(ClipboardData(text: 'https://safaro.app/t/${app.tripPin}${d.plate.hashCode.abs()}'));
                      toast(context, 'لینک زنده سفر کپی شد');
                    }
                    app.toggleShare();
                  },
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: SoftButton(
                  label: 'پایش',
                  icon: Icons.shield_rounded,
                  color: Brand.primary,
                  onTap: () => Navigator.of(context).push(fadeRoute(const LiveMonitorScreen())),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          if (phase == RidePhase.waiting)
            GradientButton(
              label: 'سوار شدم',
              icon: Icons.directions_car_filled_rounded,
              gradient: Brand.gradient,
              onPressed: app.boardNow,
            ),
          if (onTrip)
            GradientButton(
              label: app.sosActive ? 'SOS فعال — مدیریت' : 'کمک اضطراری SOS',
              icon: Icons.sos_rounded,
              gradient: Brand.gradientDanger,
              height: 50,
              onPressed: () => sosFlow(context),
            )
          else
            Center(
              child: TextButton.icon(
                onPressed: () async {
                  final ok = await confirmDialog(
                    context,
                    title: 'لغو سفر؟',
                    message: 'راننده در مسیر است. آیا مطمئن هستید که می‌خواهید سفر را لغو کنید؟',
                    confirm: 'بله، لغو شود',
                    danger: true,
                  );
                  if (ok) app.cancelRide();
                },
                icon: const Icon(Icons.close_rounded, color: Brand.danger, size: 18),
                label: const Text('لغو سفر', style: TextStyle(color: Brand.danger)),
              ),
            ),
        ],
      ),
    );
  }
}


/// Vehicle marker that glides smoothly between position updates, points in its
/// driving direction and pulses so movement is easy to see.
class _GlidingCar extends StatefulWidget {
  final LatLng pos;
  final VehicleType vehicle;
  final int ms;
  const _GlidingCar({required this.pos, required this.vehicle, required this.ms});

  @override
  State<_GlidingCar> createState() => _GlidingCarState();
}

class _GlidingCarState extends State<_GlidingCar> with TickerProviderStateMixin {
  late final AnimationController _c =
      AnimationController(vsync: this, duration: Duration(milliseconds: widget.ms));
  late final AnimationController _pulse =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 1500))..repeat();
  late LatLng _from = widget.pos;
  late LatLng _to = widget.pos;
  double _bearing = 0; // radians, 0 = north

  LatLng get _now => LatLng(
        _from.latitude + (_to.latitude - _from.latitude) * _c.value,
        _from.longitude + (_to.longitude - _from.longitude) * _c.value,
      );

  @override
  void didUpdateWidget(covariant _GlidingCar old) {
    super.didUpdateWidget(old);
    if (old.pos != widget.pos) {
      _from = _now;
      _to = widget.pos;
      final dLat = _to.latitude - _from.latitude;
      final dLng = (_to.longitude - _from.longitude) * cos(_to.latitude * pi / 180);
      if (dLat.abs() + dLng.abs() > 1e-9) _bearing = atan2(dLng, dLat);
      _c.duration = Duration(milliseconds: widget.ms);
      _c.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _c.dispose();
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final color = widget.vehicle.color;
    return AnimatedBuilder(
      animation: Listenable.merge([_c, _pulse]),
      builder: (_, __) {
        final base = vehicleMarker(_now, widget.vehicle);
        final t = _pulse.value;
        return MarkerLayer(markers: [
          Marker(
            point: _now,
            width: 86,
            height: 86,
            child: Stack(
              alignment: Alignment.center,
              children: [
                Container(
                  width: 54 + 30 * t,
                  height: 54 + 30 * t,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: alpha(color, .6 * (1 - t)), width: 2.5),
                  ),
                ),
                Transform.rotate(
                  angle: _bearing,
                  child: SizedBox(
                    width: 82,
                    height: 82,
                    child: Align(
                      alignment: Alignment.topCenter,
                      child: Icon(Icons.navigation_rounded, size: 20, color: color),
                    ),
                  ),
                ),
                SizedBox(width: 54, height: 54, child: base.child),
              ],
            ),
          ),
        ]);
      },
    );
  }
}


/// "Split the fare": shows each passenger's share and copies a payment request.
class _SplitFare extends StatefulWidget {
  final int total;
  final int seats;
  const _SplitFare({required this.total, required this.seats});

  @override
  State<_SplitFare> createState() => _SplitFareState();
}

class _SplitFareState extends State<_SplitFare> {
  int _n = 1;

  @override
  Widget build(BuildContext context) {
    final p = context.p;
    final maxN = max(1, widget.seats);
    final share = (widget.total / _n).ceil();
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        gradient: LinearGradient(colors: [alpha(Brand.primary, .16), alpha(Brand.primary, .08)]),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.group_rounded, color: Brand.primary, size: 20),
              const SizedBox(width: 8),
              const Text('تقسیم هزینه بین همسفرها', style: TextStyle(fontWeight: FontWeight.w900)),
              const Spacer(),
              for (var i = 1; i <= maxN; i++)
                Padding(
                  padding: const EdgeInsetsDirectional.only(start: 6),
                  child: Pressable(
                    onTap: () => setState(() => _n = i),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      width: 30,
                      height: 30,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: _n == i ? Brand.gradient : null,
                        color: _n == i ? null : alpha(p.sub, .14),
                      ),
                      child: Text(Fa.digits(i),
                          style: TextStyle(
                              fontWeight: FontWeight.w900,
                              color: _n == i ? Colors.white : p.text)),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Text('سهم هر نفر', style: TextStyle(color: p.sub)),
              const Spacer(),
              Text(Fa.toman(share),
                  style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 17, color: Brand.primary)),
            ],
          ),
          if (_n > 1) ...[
            const SizedBox(height: 8),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: TextButton.icon(
                onPressed: () {
                  Clipboard.setData(ClipboardData(
                      text: 'سهم شما از کرایه سفر با سفرو: ${Fa.toman(share)} (تقسیم بین ${Fa.digits(_n)} نفر)'));
                  toast(context, 'پیام درخواست سهم کپی شد؛ برای دوستانتان بفرستید');
                },
                icon: const Icon(Icons.copy_rounded, size: 18),
                label: const Text('کپی پیام درخواست سهم'),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
