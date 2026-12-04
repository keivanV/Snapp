import 'dart:math';
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'theme.dart';
import '../core/utils.dart';
import 'visuals.dart';
import 'fx.dart';

Route<T> fadeRoute<T>(Widget page) => PageRouteBuilder<T>(
      transitionDuration: const Duration(milliseconds: 460),
      reverseTransitionDuration: const Duration(milliseconds: 300),
      pageBuilder: (_, __, ___) => LegacyThemed(child: page),
      transitionsBuilder: (_, anim, sec, child) {
        final curved = CurvedAnimation(
            parent: anim, curve: Curves.easeOutQuart, reverseCurve: Curves.easeInCubic);
        final under = CurvedAnimation(parent: sec, curve: Curves.easeOutCubic);
        return ScaleTransition(
          scale: Tween<double>(begin: 1, end: .96).animate(under),
          child: FadeTransition(
            opacity: curved,
            child: SlideTransition(
              position:
                  Tween<Offset>(begin: const Offset(0, .06), end: Offset.zero).animate(curved),
              child: ScaleTransition(
                scale: Tween<double>(begin: .975, end: 1).animate(curved),
                child: child,
              ),
            ),
          ),
        );
      },
    );

void toast(BuildContext context, String msg, {bool error = false}) {
  final m = ScaffoldMessenger.of(context);
  final c = error ? Brand.danger : Brand.accent;
  HapticFeedback.lightImpact();
  m.hideCurrentSnackBar();
  m.showSnackBar(SnackBar(
    margin: const EdgeInsets.fromLTRB(16, 0, 16, 14),
    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
    content: Row(children: [
      Container(
        width: 32,
        height: 32,
        decoration: BoxDecoration(color: alpha(c, .22), shape: BoxShape.circle),
        child: Icon(error ? Icons.error_rounded : Icons.check_circle_rounded, color: c, size: 20),
      ),
      const SizedBox(width: 12),
      Expanded(child: Text(msg, style: const TextStyle(height: 1.5))),
    ]),
    duration: const Duration(seconds: 3),
  ));
}

// ───────────────────────── Pressable ─────────────────────────
class Pressable extends StatefulWidget {
  final Widget child;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  const Pressable({super.key, required this.child, this.onTap, this.onLongPress});

  @override
  State<Pressable> createState() => _PressableState();
}

class _PressableState extends State<Pressable> {
  bool _down = false;

  void _set(bool v) {
    if (_down != v) setState(() => _down = v);
  }

  void _handleTap() {
    HapticFeedback.selectionClick();
    widget.onTap?.call();
  }

  @override
  Widget build(BuildContext context) {
    final tappable = widget.onTap != null || widget.onLongPress != null;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: tappable ? (_) => _set(true) : null,
      onTapUp: (_) => _set(false),
      onTapCancel: () => _set(false),
      onTap: widget.onTap == null ? null : _handleTap,
      onLongPress: widget.onLongPress,
      child: AnimatedScale(
        scale: _down ? .955 : 1,
        duration: Duration(milliseconds: _down ? 110 : 320),
        curve: _down ? Curves.easeOut : Curves.easeOutBack,
        child: AnimatedOpacity(
          opacity: _down ? .88 : 1,
          duration: const Duration(milliseconds: 110),
          child: widget.child,
        ),
      ),
    );
  }
}

// ───────────────────────── Glass card ─────────────────────────
class GlassCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final double radius;
  final double blur;
  final double? opacity;
  final bool border;
  final VoidCallback? onTap;
  final Gradient? gradient;
  final bool shadow;

  /// Light sweep over tappable gradient cards. Defaults to on for them.
  final bool? shine;

  const GlassCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.radius = 24,
    this.blur = 18,
    this.opacity,
    this.border = true,
    this.onTap,
    this.gradient,
    this.shadow = true,
    this.shine,
  });

  @override
  Widget build(BuildContext context) {
    final p = context.p;
    if (!p.dark && gradient == null) {
      // Light mode: flat white card, hairline border, soft shadow.
      Widget flat = Container(
        padding: padding,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(radius),
          border: border ? Border.all(color: const Color(0xFFE9EEEB)) : null,
          boxShadow: shadow
              ? const [BoxShadow(color: Color(0x12101D17), blurRadius: 20, offset: Offset(0, 6))]
              : null,
        ),
        child: child,
      );
      if (onTap != null) flat = Pressable(onTap: onTap, child: flat);
      return flat;
    }
    final bg = alpha(p.dark ? const Color(0xFF0F1D17) : Colors.white, opacity ?? (p.dark ? .78 : .92));
    final hasGrad = gradient != null;
    final surface = hasGrad
        ? null
        : LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              bg,
              alpha(p.dark ? const Color(0xFF081634) : const Color(0xFFF6FAFF), opacity ?? (p.dark ? .72 : .88)),
            ],
          );
    Widget card = ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: blur, sigmaY: blur),
        child: CustomPaint(
          foregroundPainter: border ? GlassEdgePainter(radius, p.dark, tinted: hasGrad) : null,
          child: Container(
            padding: padding,
            decoration: BoxDecoration(
              gradient: gradient ?? surface,
              borderRadius: BorderRadius.circular(radius),
            ),
            foregroundDecoration: BoxDecoration(
              borderRadius: BorderRadius.circular(radius),
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.center,
                colors: [
                  Colors.white.withAlpha(hasGrad ? 40 : (p.dark ? 16 : 70)),
                  Colors.white.withAlpha(0),
                ],
              ),
            ),
            child: child,
          ),
        ),
      ),
    );
    if (shine ?? (hasGrad && onTap != null)) {
      card = ShineSweep(radius: radius, child: card);
    }
    if (shadow) {
      final tint = hasGrad ? gradientTint(gradient!) : Colors.black;
      card = Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(radius),
          boxShadow: [
            BoxShadow(
              color: hasGrad ? alpha(tint, .26) : Colors.black.withAlpha(p.dark ? 80 : 20),
              blurRadius: hasGrad ? 20 : 30,
              offset: const Offset(0, 12),
            ),
            if (!hasGrad && !p.dark)
              BoxShadow(
                color: alpha(Brand.primary, .06),
                blurRadius: 40,
                offset: const Offset(0, 18),
              ),
          ],
        ),
        child: card,
      );
    }
    if (onTap != null) card = Pressable(onTap: onTap, child: card);
    return card;
  }
}

/// Thin gradient edge that makes cards look like polished glass.
class GlassEdgePainter extends CustomPainter {
  final double radius;
  final bool dark;
  final bool tinted;
  GlassEdgePainter(this.radius, this.dark, {this.tinted = false});

  @override
  void paint(Canvas canvas, Size size) {
    final rect = (Offset.zero & size).deflate(.6);
    final rr = RRect.fromRectAndRadius(rect, Radius.circular(radius));
    final colors = tinted
        ? [Colors.white.withAlpha(120), Colors.white.withAlpha(10), Colors.white.withAlpha(50)]
        : dark
            ? [Colors.white.withAlpha(66), Colors.white.withAlpha(10), Colors.white.withAlpha(26)]
            : [Colors.white, const Color(0x142563EB), const Color(0x1E38BDF8)];
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: colors,
        stops: const [0, .5, 1],
      ).createShader(rect);
    canvas.drawRRect(rr, paint);
  }

  @override
  bool shouldRepaint(covariant GlassEdgePainter old) =>
      old.radius != radius || old.dark != dark || old.tinted != tinted;
}

// ───────────────────────── Buttons ─────────────────────────
class GradientButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final bool loading;
  final Gradient gradient;
  final double height;

  const GradientButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.loading = false,
    this.gradient = Brand.gradient,
    this.height = 56,
  });

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null && !loading;
    final r = height / 2 > 18 ? 18.0 : height / 2;
    final tint = gradientTint(gradient);
    return Pressable(
      onTap: enabled ? onPressed : null,
      child: AnimatedOpacity(
        duration: const Duration(milliseconds: 200),
        opacity: onPressed == null ? .5 : 1,
        child: DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(r),
            boxShadow: [
              BoxShadow(color: alpha(tint, .30), blurRadius: 16, offset: const Offset(0, 6)),
            ],
          ),
          child: ShineSweep(
            radius: r,
            enabled: enabled,
            child: Container(
              height: height,
              decoration: BoxDecoration(
                gradient: gradient,
                borderRadius: BorderRadius.circular(r),
                ),
              alignment: Alignment.center,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  // top glossy highlight
                  Positioned(
                    top: 0,
                    left: 0,
                    right: 0,
                    height: height / 2,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.vertical(top: Radius.circular(r)),
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [Colors.white.withAlpha(22), Colors.white.withAlpha(0)],
                        ),
                      ),
                    ),
                  ),
                  AnimatedSwitcher(
                    duration: const Duration(milliseconds: 220),
                    child: loading
                        ? const SizedBox(
                            key: ValueKey('l'),
                            width: 24,
                            height: 24,
                            child: CircularProgressIndicator(strokeWidth: 2.6, color: Colors.white),
                          )
                        : Row(
                            key: const ValueKey('t'),
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              if (icon != null) ...[
                                Icon(icon, color: Colors.white, size: 22),
                                const SizedBox(width: 8),
                              ],
                              Text(
                                label,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w800,
                                  fontSize: 16,
                                ),
                              ),
                            ],
                          ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class SoftButton extends StatelessWidget {
  final String label;
  final IconData? icon;
  final VoidCallback? onTap;
  final Color? color;
  const SoftButton({super.key, required this.label, this.icon, this.onTap, this.color});

  @override
  Widget build(BuildContext context) {
    final p = context.p;
    final c = color ?? p.text;
    return Pressable(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [alpha(c, .16), alpha(c, .06)],
          ),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: alpha(c, .24)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (icon != null) Icon(icon, size: 18, color: c),
            if (icon != null) const SizedBox(width: 6),
            Flexible(
              child: Text(label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(color: c, fontWeight: FontWeight.w800, fontSize: 13)),
            ),
          ],
        ),
      ),
    );
  }
}

class RoundIconButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback? onTap;
  final double size;
  final Color? color;
  const RoundIconButton({super.key, required this.icon, this.onTap, this.size = 46, this.color});

  @override
  Widget build(BuildContext context) {
    final p = context.p;
    return Pressable(
      onTap: onTap,
      child: GlassCard(
        padding: EdgeInsets.zero,
        radius: size / 2,
        blur: 14,
        child: SizedBox(
          width: size,
          height: size,
          child: Icon(icon, size: size * .48, color: color ?? p.text),
        ),
      ),
    );
  }
}

// ───────────────────────── Small pieces ─────────────────────────
class IconCircle extends StatelessWidget {
  final IconData icon;
  final Color color;
  final double size;
  const IconCircle({super.key, required this.icon, required this.color, this.size = 44});

  @override
  Widget build(BuildContext context) => Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [alpha(color, .26), alpha(color, .08)],
          ),
          border: Border.all(color: alpha(color, .28)),
          boxShadow: [BoxShadow(color: alpha(color, .18), blurRadius: size * .35, offset: const Offset(0, 4))],
        ),
        child: Icon(icon, color: color, size: size * .5),
      );
}

class AvatarCircle extends StatelessWidget {
  final String name;
  final double size;
  final int seed;
  const AvatarCircle({super.key, required this.name, this.size = 48, this.seed = 0});

  @override
  Widget build(BuildContext context) {
    final g = avatarGradients[seed.abs() % avatarGradients.length];
    final initial = name.trim().isEmpty ? '؟' : name.trim().characters.first;
    return Container(
      width: size,
      height: size,
      padding: EdgeInsets.all(size * .05),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(colors: [Colors.white.withAlpha(200), Colors.white.withAlpha(40)], begin: Alignment.topLeft, end: Alignment.bottomRight),
        boxShadow: [BoxShadow(color: alpha(g.first, .45), blurRadius: 18, offset: const Offset(0, 6))],
      ),
      child: Container(
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: LinearGradient(colors: g, begin: Alignment.topLeft, end: Alignment.bottomRight),
        ),
        alignment: Alignment.center,
        child: Text(initial,
            style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: size * .4)),
      ),
    );
  }
}

class SectionTitle extends StatelessWidget {
  final String title;
  final Widget? trailing;
  const SectionTitle(this.title, {super.key, this.trailing});

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(4, 10, 4, 12),
        child: Row(
          children: [
            Container(
              width: 4,
              height: 18,
              margin: const EdgeInsetsDirectional.only(end: 10),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                    colors: [Brand.primary, Brand.pink],
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter),
                borderRadius: BorderRadius.circular(4),
                boxShadow: glow(Brand.primary, o: .5, blur: 8, dy: 2),
              ),
            ),
            Expanded(
              child: Text(title,
                  style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
            ),
            if (trailing != null) trailing!,
          ],
        ),
      );
}

class StarRow extends StatelessWidget {
  final double rating;
  final double size;
  const StarRow({super.key, required this.rating, this.size = 16});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: List.generate(5, (i) {
        final v = rating - i;
        final icon = v >= .75
            ? Icons.star_rounded
            : (v >= .25 ? Icons.star_half_rounded : Icons.star_outline_rounded);
        return Icon(icon, size: size, color: Brand.warn);
      }),
    );
  }
}

class StarPicker extends StatelessWidget {
  final int value;
  final ValueChanged<int> onChanged;
  const StarPicker({super.key, required this.value, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: List.generate(5, (i) {
        final on = i < value;
        return GestureDetector(
          onTap: () => onChanged(i + 1),
          child: AnimatedScale(
            scale: on ? 1.12 : 1,
            duration: const Duration(milliseconds: 220),
            curve: Curves.elasticOut,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: Icon(
                on ? Icons.star_rounded : Icons.star_outline_rounded,
                size: 48,
                color: on ? Brand.warn : context.p.sub,
              ),
            ),
          ),
        );
      }),
    );
  }
}

class TrafficBadge extends StatelessWidget {
  final int level;
  const TrafficBadge(this.level, {super.key});

  @override
  Widget build(BuildContext context) {
    final c = trafficColor(level);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(color: alpha(c, .15), borderRadius: BorderRadius.circular(20)),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Container(width: 7, height: 7, decoration: BoxDecoration(color: c, shape: BoxShape.circle)),
        const SizedBox(width: 5),
        Text(trafficLabel(level),
            style: TextStyle(color: c, fontSize: 11.5, fontWeight: FontWeight.w700)),
      ]),
    );
  }
}

class Tag extends StatelessWidget {
  final String text;
  final Color color;
  final IconData? icon;
  const Tag(this.text, {super.key, required this.color, this.icon});

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          gradient: LinearGradient(colors: [alpha(color, .2), alpha(color, .09)]),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: alpha(color, .26)),
        ),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          if (icon != null) Icon(icon, size: 13, color: color),
          if (icon != null) const SizedBox(width: 4),
          Text(text, style: TextStyle(color: color, fontSize: 11.5, fontWeight: FontWeight.w800)),
        ]),
      );
}

/// Iranian licence plate look-alike.
class PlateView extends StatelessWidget {
  final String plate;
  final double scale;
  const PlateView(this.plate, {super.key, this.scale = 1});

  @override
  Widget build(BuildContext context) {
    final parts = plate.split('|');
    if (parts.length < 4) return Text(plate);
    final tx = TextStyle(
      color: Colors.black,
      fontWeight: FontWeight.w900,
      fontSize: 15 * scale,
      height: 1.1,
    );
    return Directionality(
      textDirection: TextDirection.ltr,
      child: Container(
        height: 34 * scale,
        decoration: BoxDecoration(
          color: const Color(0xFFF5F5F0),
          borderRadius: BorderRadius.circular(7),
          border: Border.all(color: Colors.black87, width: 1.4),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 16 * scale,
              decoration: const BoxDecoration(
                color: Color(0xFF1B4DB3),
                borderRadius: BorderRadius.horizontal(left: Radius.circular(5)),
              ),
              alignment: Alignment.center,
              child: RotatedBox(
                quarterTurns: 3,
                child: Text('IR',
                    style: TextStyle(
                        color: Colors.white, fontSize: 8 * scale, fontWeight: FontWeight.w900)),
              ),
            ),
            Padding(
              padding: EdgeInsets.symmetric(horizontal: 6 * scale),
              child: Text(Fa.digits(parts[0]), style: tx),
            ),
            Text(parts[1], style: tx),
            Padding(
              padding: EdgeInsets.symmetric(horizontal: 6 * scale),
              child: Text(Fa.digits(parts[2]), style: tx),
            ),
            Container(width: 1.2, color: Colors.black54, margin: EdgeInsets.symmetric(vertical: 4 * scale)),
            Padding(
              padding: EdgeInsets.symmetric(horizontal: 6 * scale),
              child: Text(Fa.digits(parts[3]), style: tx),
            ),
          ],
        ),
      ),
    );
  }
}

// ───────────────────────── Animations ─────────────────────────
class FadeSlide extends StatelessWidget {
  final Widget child;
  final int delayMs;
  final double dy;
  const FadeSlide({super.key, required this.child, this.delayMs = 0, this.dy = 18});

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: Duration(milliseconds: 520 + delayMs),
      curve: Interval(delayMs / (520 + delayMs), 1, curve: Curves.easeOutCubic),
      builder: (_, v, c) => Opacity(
        opacity: v,
        child: Transform.translate(offset: Offset(0, (1 - v) * dy), child: c),
      ),
      child: child,
    );
  }
}

class PulseDot extends StatefulWidget {
  final Color color;
  final double size;
  const PulseDot({super.key, required this.color, this.size = 16});

  @override
  State<PulseDot> createState() => _PulseDotState();
}

class _PulseDotState extends State<PulseDot> with SingleTickerProviderStateMixin {
  late final AnimationController _c =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 1600))..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.size;
    return SizedBox(
      width: s * 3,
      height: s * 3,
      child: AnimatedBuilder(
        animation: _c,
        builder: (_, __) => Stack(
          alignment: Alignment.center,
          children: [
            Container(
              width: s + s * 2 * _c.value,
              height: s + s * 2 * _c.value,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: alpha(widget.color, .35 * (1 - _c.value)),
              ),
            ),
            Container(
              width: s,
              height: s,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: widget.color,
                border: Border.all(color: Colors.white, width: 2.5),
                boxShadow: [BoxShadow(color: alpha(widget.color, .5), blurRadius: 8)],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Radar animation while searching for a driver.
class RadarView extends StatefulWidget {
  final double size;
  final Color color;
  final IconData icon;
  const RadarView({super.key, this.size = 150, this.color = Brand.primary, this.icon = Icons.local_taxi_rounded});

  @override
  State<RadarView> createState() => _RadarViewState();
}

class _RadarViewState extends State<RadarView> with SingleTickerProviderStateMixin {
  late final AnimationController _c =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 2400))..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: widget.size,
      height: widget.size,
      child: AnimatedBuilder(
        animation: _c,
        builder: (_, __) => CustomPaint(
          painter: _RadarPainter(_c.value, widget.color),
          child: Center(
            child: Container(
              width: widget.size * .34,
              height: widget.size * .34,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: Brand.gradient,
                boxShadow: [BoxShadow(color: alpha(widget.color, .5), blurRadius: 20)],
              ),
              child: Icon(widget.icon, color: Colors.white, size: widget.size * .17),
            ),
          ),
        ),
      ),
    );
  }
}

class _RadarPainter extends CustomPainter {
  final double t;
  final Color color;
  _RadarPainter(this.t, this.color);

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.width / 2;
    for (var i = 0; i < 3; i++) {
      final v = (t + i / 3) % 1;
      final paint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..color = alpha(color, .5 * (1 - v));
      canvas.drawCircle(c, r * v, paint);
      canvas.drawCircle(
          c, r * v, Paint()..color = alpha(color, .07 * (1 - v)));
    }
    final sweep = Paint()
      ..shader = SweepGradient(
        colors: [alpha(color, 0), alpha(color, .35)],
        stops: const [0.0, 1.0],
        transform: GradientRotation(t * 2 * pi),
      ).createShader(Rect.fromCircle(center: c, radius: r));
    canvas.drawCircle(c, r, sweep);
  }

  @override
  bool shouldRepaint(covariant _RadarPainter old) => old.t != t;
}

/// Soft glowing blobs used as page backgrounds.
class GlowBackground extends StatelessWidget {
  final Widget child;
  final bool strong;
  const GlowBackground({super.key, required this.child, this.strong = false});

  @override
  Widget build(BuildContext context) => AuroraBackground(strong: strong, child: child);
}

class InfoTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Color color;
  const InfoTile({super.key, required this.icon, required this.label, required this.value, required this.color});

  @override
  Widget build(BuildContext context) {
    final p = context.p;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [alpha(color, .2), alpha(color, .05)],
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: alpha(color, .22)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(color: alpha(color, .18), borderRadius: BorderRadius.circular(10)),
            child: Icon(icon, size: 16, color: color),
          ),
          const SizedBox(height: 10),
          Text(value, style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 16)),
          const SizedBox(height: 2),
          Text(label, style: TextStyle(color: p.sub, fontSize: 11.5)),
        ],
      ),
    );
  }
}
