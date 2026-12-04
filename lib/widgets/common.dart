import 'dart:math';
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../core/theme.dart';
import '../core/utils.dart';
import '../core/visuals.dart';
import 'fx.dart';

Route<T> fadeRoute<T>(Widget page) => PageRouteBuilder<T>(
      transitionDuration: const Duration(milliseconds: 460),
      reverseTransitionDuration: const Duration(milliseconds: 300),
      pageBuilder: (_, __, ___) => page,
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
        scale: _down ? .96 : 1,
        duration: Duration(milliseconds: _down ? 100 : 420),
        curve: _down ? Curves.easeOut : Curves.easeOutCubic,
        child: AnimatedOpacity(
          opacity: _down ? .94 : 1,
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

  /// Snapp-style card: flat white surface, hairline border, very soft shadow.
  /// Gradient cards stay nearly flat with a gentle tinted shadow (no neon glow).
  @override
  Widget build(BuildContext context) {
    final p = context.p;
    final hasGrad = gradient != null;
    final br = BorderRadius.circular(radius);
    Widget card = Container(
      padding: padding,
      decoration: BoxDecoration(
        color: hasGrad ? null : (opacity == null ? p.card : alpha(p.card, opacity!)),
        gradient: gradient,
        borderRadius: br,
        border: border
            ? Border.all(
                color: p.dark ? p.border : const Color(0xFFE8EEEA),
                width: p.dark ? 1 : 0.8,
              )
            : null,
        boxShadow: !shadow
            ? null
            : hasGrad
                ? [BoxShadow(color: alpha(gradientTint(gradient!), .28), blurRadius: 20, offset: const Offset(0, 8))]
                : p.dark
                    ? const [BoxShadow(color: Color(0x50000000), blurRadius: 18, offset: Offset(0, 8))]
                    : const [
                        BoxShadow(color: Color(0x12000000), blurRadius: 32, offset: Offset(0, 12)),
                        BoxShadow(color: Color(0x06000000), blurRadius: 8, offset: Offset(0, 3)),
                        BoxShadow(color: Color(0x0400D26A), blurRadius: 20, offset: Offset(0, 4)),
                      ],
      ),
      child: child,
    );
    if (shine ?? false) {
      card = ShineSweep(radius: radius, child: card);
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
            : [Colors.white, const Color(0x1400D26A), const Color(0x1E2EDB93)];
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
    this.height = 54,
  });

  /// Snapp-style primary button: solid green, rounded rectangle, soft shadow.
  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null && !loading;
    const r = 14.0;
    final tint = gradientTint(gradient);
    return Pressable(
      onTap: enabled ? onPressed : null,
      child: AnimatedOpacity(
        duration: const Duration(milliseconds: 200),
        opacity: onPressed == null ? .45 : 1,
        child: Container(
          height: height,
          padding: const EdgeInsets.symmetric(horizontal: 22),
          decoration: BoxDecoration(
            gradient: gradient,
            borderRadius: BorderRadius.circular(r),
            border: context.p.dark ? Border.all(color: const Color(0x26FFFFFF)) : null,
            boxShadow: enabled && !context.p.dark
                ? [BoxShadow(color: alpha(tint, .22), blurRadius: 14, offset: const Offset(0, 6))]
                : null,
          ),
          alignment: Alignment.center,
          child: AnimatedSwitcher(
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
                      Flexible(
                        child: Text(
                          label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w800,
                            fontSize: 15.5,
                          ),
                        ),
                      ),
                    ],
                  ),
          ),
        ),
      ),
    );
  }
}

/// Secondary button: neutral grey fill, no border. Pass [color] for a
/// tinted (e.g. destructive) variant.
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
        height: 48,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        decoration: BoxDecoration(
          color: color == null ? p.fill : alpha(c, .10),
          borderRadius: BorderRadius.circular(14),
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
                  style: TextStyle(color: c, fontWeight: FontWeight.w800, fontSize: 13.5)),
            ),
          ],
        ),
      ),
    );
  }
}

/// Selectable tile (vehicle, route, option, payment…): neutral fill when off,
/// card surface + ink outline when on. One look for every choice in the app.
class SelectCard extends StatelessWidget {
  final Widget child;
  final bool selected;
  final bool enabled;
  final VoidCallback? onTap;
  final EdgeInsetsGeometry padding;
  final double radius;
  final Color? accent;
  const SelectCard({
    super.key,
    required this.child,
    required this.selected,
    this.onTap,
    this.enabled = true,
    this.padding = const EdgeInsets.all(12),
    this.radius = 16,
    this.accent,
  });

  @override
  Widget build(BuildContext context) {
    final p = context.p;
    final line = accent ?? Brand.primary;
    return Opacity(
      opacity: enabled ? 1 : .4,
      child: Pressable(
        onTap: enabled ? onTap : null,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOutCubic,
          padding: padding,
          decoration: BoxDecoration(
            color: selected ? (p.dark ? p.card : Brand.primarySoft) : p.fill,
            borderRadius: BorderRadius.circular(radius),
            border: Border.all(color: selected ? line : Colors.transparent, width: 1.6),
            boxShadow: selected && !p.dark
                ? const [BoxShadow(color: Color(0x14101828), blurRadius: 12, offset: Offset(0, 4))]
                : null,
          ),
          child: child,
        ),
      ),
    );
  }
}

/// Small pill chip (recent places, filters).
class PillChip extends StatelessWidget {
  final String label;
  final IconData? icon;
  final bool selected;
  final VoidCallback? onTap;
  const PillChip({super.key, required this.label, this.icon, this.selected = false, this.onTap});

  @override
  Widget build(BuildContext context) {
    final p = context.p;
    final fg = selected ? Colors.white : p.text;
    return Pressable(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        height: 34,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        decoration: BoxDecoration(
          color: selected ? Brand.primary : p.fill,
          borderRadius: BorderRadius.circular(17),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) Icon(icon, size: 15, color: selected ? fg : p.sub),
            if (icon != null) const SizedBox(width: 6),
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 140),
              child: Text(label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontWeight: FontWeight.w600, fontSize: 12.5, color: fg)),
            ),
          ],
        ),
      ),
    );
  }
}

/// Grabber shown on top of every bottom sheet / panel.
class SheetHandle extends StatelessWidget {
  const SheetHandle({super.key});
  @override
  Widget build(BuildContext context) => Center(
        child: Container(
          width: 36,
          height: 4,
          margin: const EdgeInsets.only(bottom: 12),
          decoration: BoxDecoration(
            color: context.p.fillStrong,
            borderRadius: BorderRadius.circular(4),
          ),
        ),
      );
}

/// Decoration for floating bottom sheets (payment picker, fare details…).
BoxDecoration sheetDecoration(BuildContext context) {
  final p = context.p;
  return BoxDecoration(
    color: p.surface,
    borderRadius: BorderRadius.circular(24),
    border: p.dark ? Border.all(color: p.border) : null,
    boxShadow: const [BoxShadow(color: Color(0x26101828), blurRadius: 30, offset: Offset(0, 10))],
  );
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
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: p.card,
          shape: BoxShape.circle,
          boxShadow: [
            BoxShadow(
              color: p.dark ? const Color(0x59000000) : const Color(0x24101828),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Icon(icon, size: size * .46, color: color ?? p.text),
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

  /// Rounded-square tile with a tinted fill (no ring, no glow).
  @override
  Widget build(BuildContext context) => Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: alpha(color, .14),
          borderRadius: BorderRadius.circular(size * .3),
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
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(colors: g, begin: Alignment.topLeft, end: Alignment.bottomRight),
        border: Border.all(color: Colors.white, width: size * .045),
        boxShadow: const [BoxShadow(color: Color(0x1F101828), blurRadius: 8, offset: Offset(0, 3))],
      ),
      alignment: Alignment.center,
      child: Text(initial,
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: size * .4)),
    );
  }
}

class SectionTitle extends StatelessWidget {
  final String title;
  final Widget? trailing;
  const SectionTitle(this.title, {super.key, this.trailing});

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(4, 12, 4, 12),
        child: Row(
          children: [
            Container(
              width: 4,
              height: 18,
              margin: const EdgeInsetsDirectional.only(end: 10),
              decoration: BoxDecoration(
                color: context.p.text,
                borderRadius: BorderRadius.circular(4),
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
          color: alpha(color, .12),
          borderRadius: BorderRadius.circular(8),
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
                boxShadow: [BoxShadow(color: alpha(widget.color, .35), blurRadius: 6)],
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
                color: widget.color,
                border: Border.all(color: Colors.white, width: 3),
                boxShadow: [BoxShadow(color: alpha(widget.color, .35), blurRadius: 14)],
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
        ..color = alpha(color, .4 * (1 - v));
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
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: p.card,
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: p.dark ? const Color(0x40000000) : const Color(0x12101828),
            blurRadius: 14,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(color: alpha(color, .12), borderRadius: BorderRadius.circular(10)),
            child: Icon(icon, size: 18, color: color),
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
