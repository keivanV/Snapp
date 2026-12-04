import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import '../core/theme.dart';

/// A poly-line with cumulative distances, so any fraction of it can be cut out
/// cheaply (used for the draw-in animation and the travelling light).
class RouteTrack {
  final List<LatLng> pts;
  final List<double> cum;
  RouteTrack(this.pts) : cum = _cumulative(pts);

  double get total => cum.isEmpty ? 0 : cum.last;

  static List<double> _cumulative(List<LatLng> p) {
    final out = List<double>.filled(p.length, 0);
    for (var i = 1; i < p.length; i++) {
      final dy = (p[i].latitude - p[i - 1].latitude) * 110540;
      final dx = (p[i].longitude - p[i - 1].longitude) *
          111320 *
          math.cos(p[i].latitude * math.pi / 180);
      out[i] = out[i - 1] + math.sqrt(dx * dx + dy * dy);
    }
    return out;
  }

  /// First index whose cumulative distance is greater than [d].
  int _upper(double d) {
    var lo = 0, hi = cum.length - 1;
    while (lo < hi) {
      final mid = (lo + hi) >> 1;
      if (cum[mid] > d) {
        hi = mid;
      } else {
        lo = mid + 1;
      }
    }
    return lo;
  }

  LatLng _at(double d) {
    final i = _upper(d);
    if (i == 0) return pts.first;
    final c0 = cum[i - 1], c1 = cum[i];
    final t = c1 > c0 ? ((d - c0) / (c1 - c0)).clamp(0.0, 1.0) : 0.0;
    final a = pts[i - 1], b = pts[i];
    return LatLng(
      a.latitude + (b.latitude - a.latitude) * t,
      a.longitude + (b.longitude - a.longitude) * t,
    );
  }

  /// The part of the line between fractions [a] and [b] (0..1).
  List<LatLng> slice(double a, double b) {
    if (pts.length < 2 || total <= 0) return const [];
    final fa = a.clamp(0.0, 1.0), fb = b.clamp(0.0, 1.0);
    if (fb - fa < 1e-4) return const [];
    final da = fa * total, db = fb * total;
    final out = <LatLng>[_at(da)];
    var i = _upper(da);
    while (i < pts.length && cum[i] < db) {
      if (cum[i] > da) out.add(pts[i]);
      i++;
    }
    out.add(_at(db));
    return out;
  }
}

/// A clean, glowing route for the map:
///  • soft glow + white casing + gradient core (reads well on any map tile),
///  • the line draws itself from start to end when it appears,
///  • a comet-like light keeps flowing along the part still to be travelled,
///  • other route options are shown as thin muted lines (not competing).
class RouteLayer extends StatefulWidget {
  final List<LatLng> points;
  final List<List<LatLng>> alternatives;
  final List<LatLng> traveled;

  /// Part of the route already driven (0..1); the light flows only after it.
  final double progress;
  final List<Color> colors;
  final bool flow;
  final bool drawIn;

  const RouteLayer({
    super.key,
    required this.points,
    this.alternatives = const [],
    this.traveled = const [],
    this.progress = 0,
    this.colors = const [Color(0xFF00D26A), Color(0xFF2EDB93), Color(0xFF00D26A)],
    this.flow = true,
    this.drawIn = true,
  });

  @override
  State<RouteLayer> createState() => _RouteLayerState();
}

class _RouteLayerState extends State<RouteLayer> with TickerProviderStateMixin {
  late final AnimationController _draw =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 1100));
  late final AnimationController _flowC =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 2600));

  late RouteTrack _track = RouteTrack(widget.points);
  late Widget _full = _fullLayer();

  @override
  void initState() {
    super.initState();
    if (widget.drawIn) {
      _draw.forward();
    } else {
      _draw.value = 1;
    }
    if (widget.flow) _flowC.repeat();
  }

  @override
  void didUpdateWidget(covariant RouteLayer old) {
    super.didUpdateWidget(old);
    final samePath = identical(old.points, widget.points) ||
        (old.points.length == widget.points.length &&
            widget.points.isNotEmpty &&
            old.points.first == widget.points.first &&
            old.points.last == widget.points.last);
    if (!samePath) {
      _track = RouteTrack(widget.points);
      if (widget.drawIn) {
        _draw.forward(from: 0);
      } else {
        _draw.value = 1;
      }
    }
    if (widget.flow && !_flowC.isAnimating) {
      _flowC.repeat();
    } else if (!widget.flow && _flowC.isAnimating) {
      _flowC.stop();
    }
    _full = _fullLayer();
  }

  @override
  void dispose() {
    _draw.dispose();
    _flowC.dispose();
    super.dispose();
  }

  // ───── polylines ─────
  List<Polyline> _alts() => [
        for (final a in widget.alternatives) ...[
          Polyline(points: a, strokeWidth: 8, color: const Color(0xE6FFFFFF)),
          Polyline(points: a, strokeWidth: 4.5, color: const Color(0xFFB8C0C8)),
        ],
      ];

  List<Polyline> _main(List<LatLng> pts) {
    if (pts.length < 2) return const [];
    final c = widget.colors;
    return [
      Polyline(points: pts, strokeWidth: 22, color: alpha(c[c.length ~/ 2], .13)),
      Polyline(points: pts, strokeWidth: 15, color: alpha(c[c.length ~/ 2], .20)),
      Polyline(points: pts, strokeWidth: 10.5, color: const Color(0xF2FFFFFF)),
      Polyline(points: pts, strokeWidth: 6.5, color: c.first, gradientColors: c),
      Polyline(points: pts, strokeWidth: 1.8, color: const Color(0x66FFFFFF)),
    ];
  }

  List<Polyline> _done() => widget.traveled.length > 1
      ? [Polyline(points: widget.traveled, strokeWidth: 7, color: const Color(0xEBB0B8C0))]
      : const [];

  Widget _fullLayer() => PolylineLayer(
        polylines: [..._alts(), ..._main(widget.points), ..._done()],
      );

  List<Polyline> _pulses() {
    if (_track.total <= 0) return const [];
    final from = widget.progress.clamp(0.0, .96);
    final span = 1 - from;
    final len = math.max(.07, .16 * span);
    final out = <Polyline>[];
    for (var k = 0; k < 2; k++) {
      final ph = (_flowC.value + k * .5) % 1.0;
      final head = from + ph * (span + len);
      final a = math.max(from, head - len);
      final b = math.min(1.0, head);
      final seg = _track.slice(a, b);
      if (seg.length < 2) continue;
      out.add(Polyline(points: seg, strokeWidth: 11, color: const Color(0x00FFFFFF),
          gradientColors: const [Color(0x00FFFFFF), Color(0x38FFFFFF)]));
      out.add(Polyline(points: seg, strokeWidth: 4, color: Colors.white,
          gradientColors: const [Color(0x00FFFFFF), Color(0xF2FFFFFF)]));
    }
    return out;
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        AnimatedBuilder(
          animation: _draw,
          child: _full,
          builder: (_, child) {
            if (_draw.isCompleted) return child!;
            final v = Curves.easeInOutCubic.transform(_draw.value);
            return PolylineLayer(
              polylines: [..._alts(), ..._main(_track.slice(0, v)), ..._done()],
            );
          },
        ),
        if (widget.flow)
          AnimatedBuilder(
            animation: _flowC,
            builder: (_, __) => _draw.isCompleted
                ? PolylineLayer(polylines: _pulses())
                : const SizedBox.shrink(),
          ),
      ],
    );
  }
}
