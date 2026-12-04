import 'dart:math';
import 'package:flutter/material.dart';
import 'theme.dart';

// ═══════════════════════ Aurora background ═══════════════════════
/// Slowly drifting colour blobs + a faint dot grid. Used as the page
/// background on every main screen.
class AuroraBackground extends StatefulWidget {
  final Widget? child;
  final bool strong;
  const AuroraBackground({super.key, this.child, this.strong = false});

  @override
  State<AuroraBackground> createState() => _AuroraBackgroundState();
}

class _AuroraBackgroundState extends State<AuroraBackground>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c =
      AnimationController(vsync: this, duration: const Duration(seconds: 22))..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = context.p;
    // Light mode: clean flat white, like Snapp. Animated aurora only in dark mode.
    if (!p.dark) {
      return Stack(
        children: [
          Positioned.fill(child: ColoredBox(color: p.bg)),
          if (widget.child != null) widget.child!,
        ],
      );
    }
    return Stack(
      children: [
        Positioned.fill(child: ColoredBox(color: p.bg)),
        Positioned.fill(
          child: RepaintBoundary(
            child: AnimatedBuilder(
              animation: _c,
              builder: (_, __) => CustomPaint(
                painter: _AuroraPainter(_c.value, p.dark, widget.strong),
              ),
            ),
          ),
        ),
        Positioned.fill(
          child: IgnorePointer(
            child: RepaintBoundary(
              child: AnimatedBuilder(
                animation: _c,
                builder: (_, __) => CustomPaint(painter: _BokehPainter(_c.value, p.dark)),
              ),
            ),
          ),
        ),
        if (widget.child != null) widget.child!,
      ],
    );
  }
}

class _AuroraPainter extends CustomPainter {
  final double t;
  final bool dark;
  final bool strong;
  _AuroraPainter(this.t, this.dark, this.strong);

  static const _blobs = <(Color, double, double, double)>[
    (Brand.primary, .85, .05, .66),
    (Brand.accent, .08, .92, .58),
    (Brand.cyan, .05, .30, .48),
    (Brand.violet, .95, .72, .40),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final base = strong ? (dark ? .46 : .30) : (dark ? .30 : .19);
    for (var i = 0; i < _blobs.length; i++) {
      final b = _blobs[i];
      final ph = t * 2 * pi + i * 1.6;
      final cx = size.width * b.$2 + cos(ph) * size.width * .10;
      final cy = size.height * b.$3 + sin(ph * 1.0 + i) * size.height * .06;
      final r = size.shortestSide * b.$4;
      final o = base * (i >= 2 ? .65 : 1.0);
      final paint = Paint()
        ..shader = RadialGradient(colors: [alpha(b.$1, o), alpha(b.$1, 0)])
            .createShader(Rect.fromCircle(center: Offset(cx, cy), radius: r));
      canvas.drawCircle(Offset(cx, cy), r, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _AuroraPainter old) => old.t != t || old.dark != dark;
}

/// Soft glowing orbs that float slowly upwards (loops seamlessly).
class _BokehPainter extends CustomPainter {
  final double t;
  final bool dark;
  _BokehPainter(this.t, this.dark);

  static final List<List<double>> _orbs = () {
    final r = Random(11);
    return List.generate(
        16, (_) => [r.nextDouble(), r.nextDouble(), 4 + r.nextDouble() * 12, 1 + r.nextInt(2).toDouble(), r.nextDouble() * 6.28, r.nextInt(3).toDouble()]);
  }();

  @override
  void paint(Canvas canvas, Size size) {
    const cols = [Brand.primary, Brand.pink, Brand.cyan];
    for (final o in _orbs) {
      final y = ((o[1] - t * o[3]) % 1.0 + 1.0) % 1.0;
      final x = o[0] + sin(t * 2 * pi + o[4]) * .02;
      final fade = sin(y * pi); // fade in/out at the edges
      final a = (dark ? .22 : .16) * fade * (.6 + .4 * sin(t * 4 * pi + o[4]));
      final c = cols[o[5].toInt()];
      final centre = Offset(x * size.width, y * size.height);
      canvas.drawCircle(
        centre,
        o[2] * 2.2,
        Paint()
          ..shader = RadialGradient(colors: [alpha(c, a), alpha(c, 0)])
              .createShader(Rect.fromCircle(center: centre, radius: o[2] * 2.2)),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _BokehPainter old) => old.t != t || old.dark != dark;
}

// ═══════════════════════ Shine sweep ═══════════════════════
/// A diagonal band of light that periodically glides across [child].
class ShineSweep extends StatefulWidget {
  final Widget child;
  final double radius;
  final Duration period;
  final double opacity;
  final bool enabled;
  const ShineSweep({
    super.key,
    required this.child,
    this.radius = 20,
    this.period = const Duration(milliseconds: 3800),
    this.opacity = .28,
    this.enabled = true,
  });

  @override
  State<ShineSweep> createState() => _ShineSweepState();
}

class _ShineSweepState extends State<ShineSweep> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: widget.period)
    ..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.enabled || !context.p.dark) return widget.child;
    return Stack(
      children: [
        widget.child,
        Positioned.fill(
          child: IgnorePointer(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(widget.radius),
              child: AnimatedBuilder(
                animation: _c,
                builder: (_, __) => CustomPaint(painter: _ShinePainter(_c.value, widget.opacity)),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _ShinePainter extends CustomPainter {
  final double t;
  final double opacity;
  _ShinePainter(this.t, this.opacity);

  @override
  void paint(Canvas canvas, Size size) {
    const active = .42;
    if (t > active) return;
    final v = Curves.easeInOut.transform(t / active);
    final bw = size.width * .32;
    final skew = size.height * .6;
    final x = -bw - skew + (size.width + bw * 2 + skew * 2) * v;
    final rect = Rect.fromLTWH(x, 0, bw, size.height);
    final path = Path()
      ..moveTo(x + skew, 0)
      ..lineTo(x + skew + bw, 0)
      ..lineTo(x + bw, size.height)
      ..lineTo(x, size.height)
      ..close();
    final paint = Paint()
      ..shader = LinearGradient(colors: [
        Colors.white.withAlpha(0),
        Colors.white.withAlpha((opacity * 255).round()),
        Colors.white.withAlpha(0),
      ]).createShader(rect.inflate(skew));
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant _ShinePainter old) => old.t != t;
}

// ═══════════════════════ Small motion helpers ═══════════════════════
/// Gentle endless up/down float.
class Floating extends StatefulWidget {
  final Widget child;
  final double amplitude;
  final Duration period;
  const Floating({
    super.key,
    required this.child,
    this.amplitude = 6,
    this.period = const Duration(milliseconds: 3200),
  });

  @override
  State<Floating> createState() => _FloatingState();
}

class _FloatingState extends State<Floating> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: widget.period)
    ..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
        animation: _c,
        child: widget.child,
        builder: (_, c) => Transform.translate(
          offset: Offset(0, sin(_c.value * 2 * pi) * widget.amplitude),
          child: c,
        ),
      );
}

/// Elastic "pop" entrance.
class PopIn extends StatelessWidget {
  final Widget child;
  final int delayMs;
  const PopIn({super.key, required this.child, this.delayMs = 0});

  @override
  Widget build(BuildContext context) {
    final total = 750 + delayMs;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: Duration(milliseconds: total),
      curve: Interval(delayMs / total, 1, curve: Curves.elasticOut),
      builder: (_, v, c) => Transform.scale(
        scale: v.clamp(0.0, 1.4),
        child: Opacity(opacity: v.clamp(0.0, 1.0), child: c),
      ),
      child: child,
    );
  }
}

/// Soft pulsing glow behind [child].
class GlowPulse extends StatefulWidget {
  final Widget child;
  final Color color;
  final double radius;
  const GlowPulse({super.key, required this.child, required this.color, this.radius = 30});

  @override
  State<GlowPulse> createState() => _GlowPulseState();
}

class _GlowPulseState extends State<GlowPulse> with SingleTickerProviderStateMixin {
  late final AnimationController _c =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 2200))
        ..repeat(reverse: true);

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
        animation: _c,
        child: widget.child,
        builder: (_, c) => DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(widget.radius),
            boxShadow: glow(widget.color,
                o: .22 + .22 * _c.value, blur: 18 + 16 * _c.value, dy: 6),
          ),
          child: c,
        ),
      );
}

// ═══════════════════════ Star field (splash) ═══════════════════════
class StarField extends StatefulWidget {
  final int count;
  const StarField({super.key, this.count = 48});

  @override
  State<StarField> createState() => _StarFieldState();
}

class _StarFieldState extends State<StarField> with SingleTickerProviderStateMixin {
  late final AnimationController _c =
      AnimationController(vsync: this, duration: const Duration(seconds: 24))..repeat();
  late final List<_Star> _stars = () {
    final r = Random(7);
    return List.generate(
      widget.count,
      (_) => _Star(r.nextDouble(), r.nextDouble(), .8 + r.nextDouble() * 1.8, 2 + r.nextInt(4),
          r.nextDouble() * 6.28, 1 + r.nextInt(2)),
    );
  }();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => IgnorePointer(
        child: AnimatedBuilder(
          animation: _c,
          builder: (_, __) => CustomPaint(
            size: Size.infinite,
            painter: _StarPainter(_stars, _c.value),
          ),
        ),
      );
}

class _Star {
  final double x, y, r;
  final int twinkle;
  final double phase;
  final int drift;
  _Star(this.x, this.y, this.r, this.twinkle, this.phase, this.drift);
}

class _StarPainter extends CustomPainter {
  final List<_Star> stars;
  final double t;
  _StarPainter(this.stars, this.t);

  @override
  void paint(Canvas canvas, Size size) {
    for (final s in stars) {
      final y = ((s.y - t * s.drift) % 1.0 + 1.0) % 1.0;
      final a = .15 + .6 * (.5 + .5 * sin(t * 2 * pi * s.twinkle + s.phase));
      canvas.drawCircle(
        Offset(s.x * size.width, y * size.height),
        s.r,
        Paint()..color = Colors.white.withAlpha((a * 255).round()),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _StarPainter old) => old.t != t;
}
