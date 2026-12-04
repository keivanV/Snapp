import 'package:flutter/material.dart';
import '../core/theme.dart';

/// Soft "atmosphere" painted over the map tiles (never blocks touches):
/// a soft green colour wash, a vignette, fades under the top bar and the bottom
/// panel, and a slow light sweep. It turns the plain OSM tiles into a calm,
/// branded map.
class MapAtmosphere extends StatelessWidget {
  /// Kept for compatibility; both maps now share the same clean look.
  final bool shop;
  const MapAtmosphere({super.key, this.shop = false});

  @override
  Widget build(BuildContext context) {
    final p = context.p;
    final fade = p.dark ? p.bg : Colors.white;
    return IgnorePointer(
      child: Stack(children: [
        // soft fade under the top bar
        Positioned(
          top: 0,
          left: 0,
          right: 0,
          height: 110,
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [alpha(fade, p.dark ? .55 : .70), alpha(fade, 0)],
              ),
            ),
          ),
        ),
        // soft fade above the bottom panel
        Positioned(
          bottom: 0,
          left: 0,
          right: 0,
          height: 140,
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.bottomCenter,
                end: Alignment.topCenter,
                colors: [alpha(fade, p.dark ? .75 : .85), alpha(fade, 0)],
              ),
            ),
          ),
        ),
      ]),
    );
  }
}

/// "You are here" marker: two expanding radar rings around a glossy dot.
class RadarPulse extends StatefulWidget {
  final Color color;
  const RadarPulse({super.key, required this.color});

  @override
  State<RadarPulse> createState() => _RadarPulseState();
}

class _RadarPulseState extends State<RadarPulse> with SingleTickerProviderStateMixin {
  late final AnimationController _c =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 2400))..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.color;
    return AnimatedBuilder(
      animation: _c,
      builder: (_, __) => Stack(
        alignment: Alignment.center,
        children: [
          for (var k = 0; k < 2; k++)
            Builder(builder: (_) {
              final t = (_c.value + k * .5) % 1.0;
              final d = 22 + 86 * Curves.easeOut.transform(t);
              return Container(
                width: d,
                height: d,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: alpha(c, .12 * (1 - t)),
                  border: Border.all(color: alpha(c, .45 * (1 - t)), width: 1.6),
                ),
              );
            }),
          Container(
            width: 20,
            height: 20,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: c,
              border: Border.all(color: Colors.white, width: 3.5),
              boxShadow: [BoxShadow(color: alpha(c, .45), blurRadius: 10)],
            ),
          ),
        ],
      ),
    );
  }
}
