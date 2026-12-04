import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import '../core/theme.dart';
import 'visuals.dart';
import '../models/models.dart';
import 'common.dart';
import 'fx.dart';
import 'map_fx.dart';

/// Map tiles (ride + store): the same OpenStreetMap tiles as before (they load reliably), but
/// recoloured by a matrix so the map reads white — parks lose their green and
/// become soft grey — instead of the default beige/green. Dark mode inverts the
/// tiles into a deep navy-violet map with light labels.
const _darkMatrix = <double>[
  -0.1743, -0.5865, -0.0592, 0, 205, //
  -0.1743, -0.5865, -0.0592, 0, 200,
  -0.1743, -0.5865, -0.0592, 0, 235,
  0, 0, 0, 1, 0,
];

// light: ~90 % desaturated + a small lift with a faint lavender tint => pearl-white map
const _lightMatrix = <double>[
  0.2913, 0.6437, 0.0650, 0, 8, //
  0.1913, 0.7437, 0.0650, 0, 7,
  0.1913, 0.6437, 0.1650, 0, 14,
  0, 0, 0, 1, 0,
];

/// Map tiles: OpenStreetMap first; if a tile fails (blocked network, TLS
/// handshake errors) a second server is tried. Errors are swallowed so they do
/// not flood the console, and failed tiles are retried when they come into view.
TileLayer baseTiles(bool dark) => TileLayer(
      urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
      fallbackUrl: 'https://a.basemaps.cartocdn.com/rastertiles/voyager/{z}/{x}/{y}.png',
      userAgentPackageName: 'com.example.safaro',
      maxNativeZoom: 19,
      evictErrorTileStrategy: EvictErrorTileStrategy.notVisibleRespectMargin,
      errorTileCallback: (tile, error, stackTrace) {},
      tileBuilder: dark
          ? (context, tileWidget, tile) => ColorFiltered(
              colorFilter: ColorFilter.matrix(_darkMatrix),
              child: tileWidget,
            )
          : null,
    );

/// Clean static route (white casing + green core). Used by the small maps; the
/// main map uses the animated [RouteLayer] instead.
List<Polyline> trafficLines(RouteOption r, {bool active = true}) {
  if (!active) {
    return [
      Polyline(points: r.points, strokeWidth: 7, color: const Color(0xCCFFFFFF)),
      Polyline(points: r.points, strokeWidth: 4, color: const Color(0xFFA9A4C7)),
    ];
  }
  return [
    Polyline(points: r.points, strokeWidth: 16, color: const Color(0x336A4DFF)),
    Polyline(points: r.points, strokeWidth: 10, color: const Color(0xF2FFFFFF)),
    Polyline(points: r.points, strokeWidth: 6, color: const Color(0xFF6A5CFF)),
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
            colors: [Color(0xFF0A1B3D), Color(0xFF1E3F85)],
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
