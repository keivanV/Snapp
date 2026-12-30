import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import '../core/theme.dart';
import '../core/visuals.dart';
import '../models/models.dart';
import 'common.dart';
import 'fx.dart';
import 'map_fx.dart';

/// Ride map: tiles forced to neutral white/grey — no green parks, no beige.
/// Full grayscale + brightness so every land colour collapses to light grey.
const _darkMatrix = <double>[
  -0.2126, -0.7152, -0.0722, 0, 255, //
  -0.2126, -0.7152, -0.0722, 0, 255,
  -0.2126, -0.7152, -0.0722, 0, 255,
  0, 0, 0, 1, 0,
];

// Pure white / light-grey map: full desaturation (kills green parks) + lift
const _lightMatrix = <double>[
  0.2126, 0.7152, 0.0722, 0, 70, // grayscale + white lift
  0.2126, 0.7152, 0.0722, 0, 70,
  0.2126, 0.7152, 0.0722, 0, 70,
  0, 0, 0, 1, 0,
];

/// Map tiles — free public servers, no API key.
/// Primary: Esri Light Gray (stable TLS, light base). Fallback: OSM.de mirror
/// (tile.openstreetmap.org often blocks / needs key-like UA and fails handshake).
TileLayer baseTiles(bool dark) => TileLayer(
      // ArcGIS uses {z}/{y}/{x} order
      urlTemplate:
          'https://server.arcgisonline.com/ArcGIS/rest/services/Canvas/World_Light_Gray_Base/MapServer/tile/{z}/{y}/{x}',
      fallbackUrl: 'https://tile.openstreetmap.de/{z}/{x}/{y}.png',
      userAgentPackageName: 'com.safaro.app',
      maxNativeZoom: 16,
      maxZoom: 19,
      evictErrorTileStrategy: EvictErrorTileStrategy.notVisibleRespectMargin,
      errorTileCallback: (tile, error, stackTrace) {},
      tileBuilder: (context, tileWidget, tile) => ColorFiltered(
        colorFilter: ColorFilter.matrix(dark ? _darkMatrix : _lightMatrix),
        child: tileWidget,
      ),
    );

/// Clean static route (white casing + indigo core). Used by the small maps; the
/// main map uses the animated [RouteLayer] instead.
List<Polyline> trafficLines(RouteOption r, {bool active = true}) {
  if (!active) {
    return [
      Polyline(points: r.points, strokeWidth: 7, color: const Color(0xCCFFFFFF)),
      Polyline(points: r.points, strokeWidth: 4, color: const Color(0xFFB8C0C8)),
    ];
  }
  return [
    Polyline(points: r.points, strokeWidth: 16, color: const Color(0x334F46E5)),
    Polyline(points: r.points, strokeWidth: 10, color: const Color(0xFFFFFFFF)),
    Polyline(points: r.points, strokeWidth: 6, color: const Color(0xFF4F46E5)),
  ];
}

/// Dashed line built from short solid pieces (works with any flutter_map
/// version, no pattern/isDotted API needed).
List<Polyline> dashedLine(LatLng a, LatLng b, Color color, {int dashes = 7}) {
  final out = <Polyline>[];
  final n = dashes * 2 - 1;
  for (var i = 0; i < n; i += 2) {
    final t0 = i / n, t1 = (i + 1) / n;
    out.add(Polyline(
      points: [
        LatLng(a.latitude + (b.latitude - a.latitude) * t0,
            a.longitude + (b.longitude - a.longitude) * t0),
        LatLng(a.latitude + (b.latitude - a.latitude) * t1,
            a.longitude + (b.longitude - a.longitude) * t1),
      ],
      strokeWidth: 3,
      color: alpha(color, .75),
    ));
  }
  return out;
}

/// Round, compact pin (no stem) that pops in with a spring and carries a soft
/// pulsing halo — much calmer than the old tall teardrop pins.
Marker pinMarker(LatLng p, Color c, IconData icon, {double size = 40}) => Marker(
      point: p,
      width: size + 24,
      height: size + 24,
      child: PopIn(
        child: Stack(
          alignment: Alignment.center,
          children: [
            GlowPulse(
              color: c,
              radius: size,
              child: SizedBox(width: size, height: size),
            ),
            Container(
              width: size,
              height: size,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [alpha(c, 1), Color.lerp(c, Colors.black, .22)!],
                ),
                border: Border.all(color: Colors.white, width: 3),
                boxShadow: [BoxShadow(color: alpha(c, .5), blurRadius: 12, offset: const Offset(0, 4))],
              ),
              child: Icon(icon, color: Colors.white, size: size * .46),
            ),
          ],
        ),
      ),
    );

/// Big "you are here" pin with a label, shown when the location button is pressed.
Marker youAreHereMarker(LatLng p) => Marker(
      point: p,
      width: 130,
      height: 96,
      alignment: Alignment.topCenter,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: Brand.cyan,
              borderRadius: BorderRadius.circular(12),
              boxShadow: [BoxShadow(color: alpha(Brand.cyan, .5), blurRadius: 10)],
            ),
            child: const Text('شما اینجایید',
                style: TextStyle(color: Colors.white, fontSize: 11.5, fontWeight: FontWeight.w800)),
          ),
          const SizedBox(height: 2),
          const Icon(Icons.location_on_rounded, color: Brand.cyan, size: 52,
              shadows: [Shadow(color: Color(0x66000000), blurRadius: 8, offset: Offset(0, 3))]),
        ],
      ),
    );

Marker nearbyMarker(LatLng p, VehicleType v) => Marker(
      point: p,
      width: 26,
      height: 26,
      child: Container(
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: Colors.white,
          border: Border.all(color: v.color, width: 2),
          boxShadow: const [BoxShadow(color: Color(0x33000000), blurRadius: 5, offset: Offset(0, 2))],
        ),
        child: Icon(v.icon, color: v.color, size: 14),
      ),
    );

Marker userMarker(LatLng p) => Marker(
      point: p,
      width: 110,
      height: 110,
      child: const Center(child: RadarPulse(color: Brand.cyan)),
    );

Marker vehicleMarker(LatLng p, VehicleType v) => Marker(
      point: p,
      width: 54,
      height: 54,
      child: Container(
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: const LinearGradient(
            colors: [Color(0xFF6366F1), Color(0xFF4F46E5)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          border: Border.all(color: v.color, width: 3),
          boxShadow: [BoxShadow(color: alpha(v.color, .6), blurRadius: 18)],
        ),
        child: Icon(v.icon, color: Colors.white, size: 26),
      ),
    );

Marker dotMarker(LatLng p, Color c, {double size = 14}) => Marker(
      point: p,
      width: size,
      height: size,
      child: Container(
        decoration: BoxDecoration(
          color: c,
          shape: BoxShape.circle,
          border: Border.all(color: Colors.white, width: 2),
          boxShadow: [BoxShadow(color: alpha(c, .6), blurRadius: 8)],
        ),
      ),
    );

class MapAttribution extends StatelessWidget {
  const MapAttribution({super.key});
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
        child: Text(
          '© OpenStreetMap contributors',
          style: TextStyle(fontSize: 9.5, color: context.p.sub),
          textDirection: TextDirection.ltr,
        ),
      );
}
