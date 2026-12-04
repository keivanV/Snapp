import 'package:flutter/material.dart';
import '../core/theme.dart';

/// Soft "atmosphere" painted over the map tiles (never blocks touches):
/// a soft green colour wash, a vignette, fades under the top bar and the bottom
/// panel, and a slow light sweep. It turns the plain OSM tiles into a calm,
/// branded map.
class MapAtmosphere extends StatefulWidget {
  /// true on the shopping map (deeper green), false on the ride map (green).
  final bool shop;
  const MapAtmosphere({super.key, this.shop = false});

  @override
  State<MapAtmosphere> createState() => _MapAtmosphereState();
}

class _MapAtmosphereState extends State<MapAtmosphere> with SingleTickerProviderStateMixin {
  late final AnimationController _c =
      AnimationController(vsync: this, duration: const Duration(seconds: 9))..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = context.p;
    final main = widget.shop ? Brand.accent : Brand.primary;
    final second = widget.shop ? Brand.primary : Brand.accent;
    if (!p.dark) {
      // Light mode: keep the map clean — only a soft white fade under the panel.
      return IgnorePointer(
        child: Stack(children: [
          Positioned(
            bottom: 0,
            left: 0,
            right: 0,
            height: 120,
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.bottomCenter,
                  end: Alignment.topCenter,
                  colors: [alpha(Colors.white, .85), alpha(Colors.white, 0)],
                ),
              ),
            ),
          ),
        ]),
      );
    }
    return IgnorePointer(
      child: Stack(
        fit: StackFit.expand,
        children: [
          // colour wash
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  alpha(main, p.dark ? .16 : .08),
                  const Color(0x00000000),
                  alpha(second, p.dark ? .14 : .08),
                ],
                stops: const [0, .5, 1],
              ),
            ),
          ),
          // vignette
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: RadialGradient(
                radius: 1.05,
                colors: [
                  const Color(0x00000000),
                  p.dark ? const Color(0x590B0620) : alpha(main, .16),
                ],
                stops: const [.62, 1],
              ),
            ),
          ),
          // fade above the bottom panel
          Positioned(
            bottom: 0,
            left: 0,
            right: 0,
            height: 150,
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.bottomCenter,
                  end: Alignment.topCenter,
                  colors: [alpha(p.bg, .8), alpha(p.bg, 0)],
                ),
              ),
            ),
          ),
          // slow light sweep
          AnimatedBuilder(
            animation: _c,
            builder: (_, __) {
              final t = _c.value;
              return DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment(-2.2 + 4 * t, -1),
                    end: Alignment(-1.2 + 4 * t, 1),
                    colors: [
                      const Color(0x00FFFFFF),
                      Color(p.dark ? 0x12FFFFFF : 0x30FFFFFF),
                      const Color(0x00FFFFFF),
                    ],
                  ),
                ),
              );
            },
          ),
        ],
      ),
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
                  color: alpha(c, .14 * (1 - t)),
                  border: Border.all(color: alpha(c, .6 * (1 - t)), width: 2),
                ),
              );
            }),
          Container(
            width: 20,
            height: 20,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [c, Color.lerp(c, Brand.primary, .6)!],
              ),
              border: Border.all(color: Colors.white, width: 3.5),
              boxShadow: [BoxShadow(color: alpha(c, .6), blurRadius: 14)],
            ),
          ),
        ],
      ),
    );
  }
}
