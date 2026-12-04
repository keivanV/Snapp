import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../legacy/theme.dart';
import '../models/shop_models.dart';

/// Each chain has its own visual identity.
enum ChainStyle { hyper, jumbo, local, fresh }

class ChainTheme {
  final ChainStyle style;
  final Color primary;
  final Color secondary;
  final Color accent;
  final String slogan;
  final double tileRadius;
  final double chipRadius;
  final double addRadius;
  const ChainTheme(this.style, this.primary, this.secondary, this.accent, this.slogan,
      this.tileRadius, this.chipRadius, this.addRadius);

  LinearGradient get gradient => LinearGradient(
        colors: [primary, secondary],
        begin: Alignment.topRight,
        end: Alignment.bottomLeft,
      );
}

ChainTheme chainTheme(Chain c) {
  switch (c.id) {
    case 'ofogh':
      return const ChainTheme(ChainStyle.hyper, Color(0xFFE53935), Color(0xFF8E0E1B),
          Color(0xFFFFC107), 'همه چیز، یک‌جا', 10, 8, 6);
    case 'jumbo':
      return const ChainTheme(ChainStyle.jumbo, Color(0xFFFF8F00), Color(0xFFFF5722),
          Color(0xFFFFEB3B), 'بزرگ بخر، ارزان بخر', 22, 22, 16);
    case 'haft':
      return const ChainTheme(ChainStyle.local, Color(0xFF2E9E5B), Color(0xFF0B6B3A),
          Color(0xFFF5E6C8), 'همسایهٔ مهربان شما', 14, 14, 12);
    default:
      return const ChainTheme(ChainStyle.fresh, Color(0xFF1E88E5), Color(0xFF00BCD4),
          Color(0xFFE3F2FD), 'تازه، هر روز', 18, 20, 16);
  }
}

/// Page background colour (light mode) — each store feels like another place.
Color chainPageBg(Chain c) {
  switch (chainTheme(c).style) {
    case ChainStyle.hyper:
      return const Color(0xFFE6E9F0);
    case ChainStyle.jumbo:
      return const Color(0xFFFFF1CC);
    case ChainStyle.local:
      return const Color(0xFFF2E2C6);
    case ChainStyle.fresh:
      return const Color(0xFFE6F8F4);
  }
}

/// Logo mark of a chain: every chain has its own shape and symbol.
class ChainLogo extends StatelessWidget {
  final Chain chain;
  final double size;
  final bool ring;
  const ChainLogo({super.key, required this.chain, this.size = 44, this.ring = false});

  @override
  Widget build(BuildContext context) {
    final t = chainTheme(chain);
    final side = ring ? const BorderSide(color: Colors.white, width: 2.5) : BorderSide.none;
    final ShapeBorder shape;
    final Widget mark;
    switch (t.style) {
      case ChainStyle.hyper:
        shape = RoundedRectangleBorder(side: side, borderRadius: BorderRadius.circular(size * .3));
        mark = Stack(
          alignment: Alignment.center,
          children: [
            Icon(Icons.wb_twilight_rounded, color: Colors.white, size: size * .58),
            Positioned(
              bottom: size * .13,
              child: Container(width: size * .46, height: 3, color: t.accent),
            ),
          ],
        );
      case ChainStyle.jumbo:
        shape = StarBorder(
          side: side,
          points: 12,
          innerRadiusRatio: .86,
          pointRounding: .5,
          valleyRounding: .3,
        );
        mark = Icon(Icons.shopping_basket_rounded, color: Colors.white, size: size * .5);
      case ChainStyle.local:
        shape = StarBorder.polygon(side: side, sides: 6, pointRounding: .22);
        mark = Text('۷',
            style: TextStyle(
                color: Colors.white, fontWeight: FontWeight.w900, fontSize: size * .52, height: 1));
      case ChainStyle.fresh:
        shape = CircleBorder(side: side);
        mark = Icon(Icons.eco_rounded, color: Colors.white, size: size * .5);
    }
    return SizedBox(
      width: size,
      height: size,
      child: DecoratedBox(
        decoration: ShapeDecoration(
          shape: shape,
          gradient: t.gradient,
          shadows: ring
              ? [BoxShadow(color: alpha(t.primary, .5), blurRadius: size * .3, offset: const Offset(0, 3))]
              : null,
        ),
        child: Center(child: mark),
      ),
    );
  }
}

/// Decorative pattern for a chain: each chain has a completely different motif.
///  • hyper  – warehouse: diagonal stripes, gold base line, price-tag corner
///  • jumbo  – festive: sunburst rays + confetti
///  • local  – cosy: brick wall + glowing string lights
///  • fresh  – airy: waves + floating bubbles
/// [onLight] paints it softly in the brand colour (for page backgrounds).
class ChainPattern extends StatelessWidget {
  final Chain chain;
  final bool onLight;
  const ChainPattern({super.key, required this.chain, this.onLight = false});

  @override
  Widget build(BuildContext context) {
    final t = chainTheme(chain);
    return CustomPaint(
      painter: _PatternPainter(t.style, t.accent, onLight ? t.primary : Colors.white, onLight),
      size: Size.infinite,
    );
  }
}

class _PatternPainter extends CustomPainter {
  final ChainStyle style;
  final Color accent;
  final Color ink;
  final bool soft;
  _PatternPainter(this.style, this.accent, this.ink, this.soft);

  int _al(int a) => soft ? (a * .5).round() : a;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    switch (style) {
      case ChainStyle.hyper:
        final p = Paint()
          ..color = ink.withAlpha(_al(18))
          ..strokeWidth = 7;
        for (var x = -h; x < w + h; x += 26) {
          canvas.drawLine(Offset(x, 0), Offset(x + h, h), p);
        }
        canvas.drawRect(
            Rect.fromLTWH(0, h - 5, w, 3), Paint()..color = accent.withAlpha(soft ? 70 : 210));
        final tag = Path()
          ..moveTo(0, 0)
          ..lineTo(54, 0)
          ..lineTo(0, 54)
          ..close();
        canvas.drawPath(tag, Paint()..color = accent.withAlpha(soft ? 50 : 150));
      case ChainStyle.jumbo:
        final c0 = Offset(w * .92, -h * .15);
        final ray = Paint()..color = ink.withAlpha(_al(20));
        const rays = 14;
        for (var k = 0; k < rays; k += 2) {
          final a0 = k * math.pi / rays, a1 = (k + 1) * math.pi / rays;
          final r = w * 1.3;
          canvas.drawPath(
            Path()
              ..moveTo(c0.dx, c0.dy)
              ..lineTo(c0.dx + r * math.cos(a0), c0.dy + r * math.sin(a0))
              ..lineTo(c0.dx + r * math.cos(a1), c0.dy + r * math.sin(a1))
              ..close(),
            ray,
          );
        }
        final cols = [accent, ink, const Color(0xFFFFF59D), const Color(0xFFFFCCBC)];
        for (var i = 0; i < 26; i++) {
          final x = ((i * 97) % 100) / 100 * w;
          final y = ((i * 53) % 100) / 100 * h;
          final paint = Paint()..color = cols[i % cols.length].withAlpha(soft ? 46 : 120);
          canvas.save();
          canvas.translate(x, y);
          canvas.rotate(i * .7);
          if (i % 3 == 0) {
            canvas.drawCircle(Offset.zero, 3.5 + (i % 3), paint);
          } else {
            canvas.drawRRect(
                RRect.fromRectAndRadius(
                    Rect.fromCenter(center: Offset.zero, width: 9, height: 4), const Radius.circular(2)),
                paint);
          }
          canvas.restore();
        }
      case ChainStyle.local:
        final line = Paint()
          ..color = ink.withAlpha(_al(26))
          ..strokeWidth = 1.4
          ..style = PaintingStyle.stroke;
        var row = 0;
        for (var y = 0.0; y < h; y += 14, row++) {
          canvas.drawLine(Offset(0, y), Offset(w, y), line);
          for (var x = row.isEven ? 0.0 : 17.0; x < w; x += 34) {
            canvas.drawLine(Offset(x, y), Offset(x, y + 14), line);
          }
        }
        // string lights
        final wire = Path()
          ..moveTo(0, h * .1)
          ..quadraticBezierTo(w / 2, h * .62, w, h * .1);
        canvas.drawPath(
            wire,
            Paint()
              ..color = ink.withAlpha(soft ? 60 : 110)
              ..style = PaintingStyle.stroke
              ..strokeWidth = 1.4);
        final m = wire.computeMetrics().first;
        for (var k = 1; k < 12; k++) {
          final pos = m.getTangentForOffset(m.length * k / 12)!.position;
          canvas.drawCircle(pos + const Offset(0, 5), 9, Paint()..color = accent.withAlpha(soft ? 28 : 60));
          canvas.drawCircle(pos + const Offset(0, 5), 3.4, Paint()..color = accent.withAlpha(soft ? 120 : 240));
        }
      case ChainStyle.fresh:
        final p = Paint()
          ..color = ink.withAlpha(_al(30))
          ..strokeWidth = 2.5
          ..style = PaintingStyle.stroke;
        for (var k = 0; k < 3; k++) {
          final base = h * (.5 + .14 * k);
          final path = Path()..moveTo(0, base);
          for (var x = 0.0; x <= w; x += 6) {
            path.lineTo(x, base + math.sin(x / w * 2 * math.pi * 1.5 + k) * 8);
          }
          canvas.drawPath(path, p);
        }
        final ring = Paint()
          ..color = ink.withAlpha(_al(44))
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.6;
        final fill = Paint()..color = ink.withAlpha(_al(20));
        for (var i = 0; i < 16; i++) {
          final x = ((i * 61) % 100) / 100 * w;
          final y = ((i * 37) % 100) / 100 * h * .8;
          final r = 4.0 + (i % 4) * 4.5;
          canvas.drawCircle(Offset(x, y), r, i.isEven ? ring : fill);
        }
    }
  }

  @override
  bool shouldRepaint(covariant _PatternPainter old) =>
      old.style != style || old.soft != soft || old.ink != ink;
}

/// Header silhouette per chain: angled cut (hyper) or scalloped edge (jumbo).
class ChainHeaderClipper extends CustomClipper<Path> {
  final ChainStyle style;
  const ChainHeaderClipper(this.style);

  @override
  Path getClip(Size size) {
    final w = size.width, h = size.height;
    final path = Path()
      ..moveTo(0, 0)
      ..lineTo(w, 0);
    if (style == ChainStyle.hyper) {
      path
        ..lineTo(w, h)
        ..lineTo(0, h - 16);
    } else {
      const n = 9;
      const d = 12.0;
      final seg = w / n;
      path.lineTo(w, h - d);
      for (var i = n - 1; i >= 0; i--) {
        path.arcToPoint(Offset(seg * i, h - d),
            radius: Radius.elliptical(seg / 2, d), clockwise: true);
      }
    }
    path.close();
    return path;
  }

  @override
  bool shouldReclip(covariant ChainHeaderClipper old) => old.style != style;
}

/// Scalloped shop awning (used by the neighbourhood-style chain).
class ChainAwning extends StatelessWidget {
  final Color a;
  final Color b;
  const ChainAwning({super.key, required this.a, required this.b});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        for (var i = 0; i < 9; i++)
          Expanded(
            child: Container(
              height: 24,
              decoration: BoxDecoration(
                color: i.isEven ? a : b,
                borderRadius: const BorderRadius.vertical(bottom: Radius.circular(16)),
                boxShadow: const [BoxShadow(color: Color(0x33000000), blurRadius: 6, offset: Offset(0, 3))],
              ),
            ),
          ),
      ],
    );
  }
}
