import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../core/theme.dart';
import '../core/utils.dart';
import '../models/models.dart';
import '../state/app_state.dart';
import '../widgets/common.dart';

/// Safaro Club: points & levels, a once-a-day lucky wheel and rewards that can
/// be exchanged for wallet credit.
class ClubScreen extends StatefulWidget {
  const ClubScreen({super.key});

  @override
  State<ClubScreen> createState() => _ClubScreenState();
}

class _ClubScreenState extends State<ClubScreen> with SingleTickerProviderStateMixin {
  late final AnimationController _c =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 4800));
  double _from = 0;
  double _to = 0;
  bool _spinning = false;

  double get _angle => _from + (_to - _from) * Curves.easeOutCubic.transform(_c.value);

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  Future<void> _spin() async {
    final app = AppScope.read(context);
    if (_spinning) return;
    if (!app.canSpin) {
      toast(context, 'امروز گردونه را چرخانده‌اید؛ فردا دوباره بیایید 🌙', error: true);
      return;
    }
    HapticFeedback.mediumImpact();
    final idx = app.pickWheelIndex();
    final seg = 2 * math.pi / kWheelPrizes.length;
    final jitter = (math.Random().nextDouble() - .5) * seg * .6;
    var delta = (-idx * seg + jitter - _from) % (2 * math.pi);
    if (delta < 0) delta += 2 * math.pi;
    setState(() {
      _spinning = true;
      _to = _from + 2 * math.pi * 6 + delta;
    });
    await _c.forward(from: 0);
    if (!mounted) return;
    HapticFeedback.heavyImpact();
    app.applyWheelPrize(idx);
    setState(() {
      _from = _to % (2 * math.pi);
      _to = _from;
      _spinning = false;
    });
    _c.value = 0;
    _showPrize(kWheelPrizes[idx]);
  }

  void _showPrize(WheelPrize pz) {
    showDialog<void>(
      context: context,
      builder: (ctx) => Dialog(
        child: Padding(
          padding: const EdgeInsets.all(22),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('🎁', style: TextStyle(fontSize: 54)),
              const SizedBox(height: 8),
              const Text('تبریک! برنده شدید',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900)),
              const SizedBox(height: 8),
              Text(pz.label,
                  style: const TextStyle(
                      fontSize: 24, fontWeight: FontWeight.w900, color: Brand.accent)),
              const SizedBox(height: 6),
              Text(
                pz.credit > 0 ? 'به کیف پول شما اضافه شد.' : 'به امتیازهای باشگاه شما اضافه شد.',
                style: TextStyle(color: ctx.p.sub),
              ),
              const SizedBox(height: 18),
              GradientButton(label: 'عالیه!', onPressed: () => Navigator.of(ctx).pop()),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final p = context.p;
    final li = app.clubLevelIndex;
    final level = kClubLevels[li];
    final next = li + 1 < kClubLevels.length ? kClubLevels[li + 1] : null;
    final base = level.$2;
    final prog = next == null
        ? 1.0
        : ((app.lifetimePoints - base) / (next.$2 - base)).clamp(0.0, 1.0);

    return Scaffold(
      appBar: AppBar(title: const Text('باشگاه سفرو')),
      body: GlowBackground(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
          children: [
            // ── level card ──
            FadeSlide(
              child: Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  gradient: Brand.gradientNight,
                  borderRadius: BorderRadius.circular(28),
                  boxShadow: [
                    BoxShadow(color: alpha(Brand.primary, .35), blurRadius: 26, offset: const Offset(0, 10)),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 54,
                          height: 54,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: LinearGradient(colors: [level.$3, alpha(level.$3, .6)]),
                            boxShadow: glow(level.$3, o: .5, blur: 16, dy: 4),
                          ),
                          child: const Icon(Icons.workspace_premium_rounded, color: Colors.white, size: 30),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('سطح ${level.$1}',
                                  style: const TextStyle(
                                      color: Colors.white, fontWeight: FontWeight.w900, fontSize: 19)),
                              Text('${Fa.digits(app.clubPoints)} امتیاز قابل استفاده',
                                  style: const TextStyle(color: Colors.white70, fontSize: 13)),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: TweenAnimationBuilder<double>(
                        tween: Tween(begin: 0, end: prog),
                        duration: const Duration(milliseconds: 900),
                        curve: Curves.easeOutCubic,
                        builder: (_, v, __) => LinearProgressIndicator(
                          value: v,
                          minHeight: 9,
                          backgroundColor: Colors.white24,
                          valueColor: AlwaysStoppedAnimation(level.$3),
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      next == null
                          ? 'شما در بالاترین سطح باشگاه هستید 👑'
                          : '${Fa.digits(next.$2 - app.lifetimePoints)} امتیاز تا سطح ${next.$1}',
                      style: const TextStyle(color: Colors.white70, fontSize: 12.5),
                    ),
                  ],
                ),
              ),
            ),
            const SectionTitle('گردونه شانس روزانه'),
            FadeSlide(
              delayMs: 80,
              child: GlassCard(
                child: Column(
                  children: [
                    SizedBox(
                      width: 300,
                      height: 300,
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          AnimatedBuilder(
                            animation: _c,
                            builder: (_, __) => CustomPaint(
                              size: const Size(300, 300),
                              painter: _WheelPainter(_angle),
                            ),
                          ),
                          GestureDetector(
                            onTap: _spin,
                            child: Container(
                              width: 78,
                              height: 78,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                gradient: app.canSpin && !_spinning
                                    ? Brand.gradient
                                    : LinearGradient(colors: [p.sub, alpha(p.sub, .7)]),
                                border: Border.all(color: Colors.white, width: 4),
                                boxShadow: glow(Brand.primary, o: app.canSpin ? .5 : 0, blur: 16, dy: 5),
                              ),
                              alignment: Alignment.center,
                              child: Text(
                                _spinning ? '...' : (app.canSpin ? 'بچرخان' : 'فردا'),
                                style: const TextStyle(
                                    color: Colors.white, fontWeight: FontWeight.w900, fontSize: 14),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      app.canSpin
                          ? 'هر روز یک بار می‌توانید شانس خود را امتحان کنید'
                          : 'گردونه امروز چرخیده شد؛ فردا جایزه‌ی جدید منتظر شماست',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: p.sub, fontSize: 12.5),
                    ),
                  ],
                ),
              ),
            ),
            const SectionTitle('تبدیل امتیاز به اعتبار'),
            for (final r in const [(200, 10000), (550, 30000), (1300, 80000)])
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: GlassCard(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  child: Row(
                    children: [
                      const IconCircle(icon: Icons.card_giftcard_rounded, color: Brand.accent),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(Fa.toman(r.$2),
                                style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 15)),
                            Text('${Fa.digits(r.$1)} امتیاز',
                                style: TextStyle(color: p.sub, fontSize: 12.5)),
                          ],
                        ),
                      ),
                      FilledButton(
                        onPressed: app.clubPoints >= r.$1
                            ? () {
                                final err = app.redeemPoints(r.$1, r.$2);
                                toast(context, err ?? 'اعتبار به کیف پول اضافه شد ✅', error: err != null);
                              }
                            : null,
                        child: const Text('دریافت'),
                      ),
                    ],
                  ),
                ),
              ),
            const SectionTitle('چطور امتیاز بگیرم؟'),
            const Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                Tag('هر سفر ۱۰ امتیاز', color: Brand.primary, icon: Icons.local_taxi_rounded),
                Tag('هر سفارش فروشگاه ۵ امتیاز', color: Brand.accent, icon: Icons.storefront_rounded),
                Tag('گردونه شانس روزانه', color: Brand.cyan, icon: Icons.casino_rounded),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _WheelPainter extends CustomPainter {
  final double angle;
  _WheelPainter(this.angle);

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.width / 2 - 14;
    final n = kWheelPrizes.length;
    final seg = 2 * math.pi / n;

    // outer ring + bulbs
    canvas.drawCircle(
      c,
      r + 12,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF00B35A), Color(0xFF2EDB93)],
        ).createShader(Rect.fromCircle(center: c, radius: r + 12)),
    );
    for (var i = 0; i < 24; i++) {
      final a = i / 24 * 2 * math.pi;
      canvas.drawCircle(
        c + Offset(math.cos(a), math.sin(a)) * (r + 6),
        2.6,
        Paint()..color = const Color(0xFFFFF4C2),
      );
    }

    canvas.save();
    canvas.translate(c.dx, c.dy);
    canvas.rotate(angle);
    for (var i = 0; i < n; i++) {
      final isCredit = kWheelPrizes[i].credit > 0;
      final colA = isCredit ? const Color(0xFF00D26A) : const Color(0xFFF5B83D);
      final colB = isCredit ? const Color(0xFF00A859) : const Color(0xFFE9A21C);
      final start = -math.pi / 2 + i * seg - seg / 2;
      canvas.drawArc(
        Rect.fromCircle(center: Offset.zero, radius: r),
        start,
        seg,
        true,
        Paint()..color = i.isEven ? colA : colB,
      );
      canvas.drawArc(
        Rect.fromCircle(center: Offset.zero, radius: r),
        start,
        seg,
        true,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2
          ..color = Colors.white70,
      );
      canvas.save();
      canvas.rotate(-math.pi / 2 + i * seg);
      final tp = TextPainter(
        text: TextSpan(
          text: kWheelPrizes[i].label,
          style: const TextStyle(color: Colors.white, fontSize: 12.5, fontWeight: FontWeight.w800),
        ),
        textDirection: TextDirection.rtl,
        maxLines: 1,
      )..layout(maxWidth: r * .62);
      tp.paint(canvas, Offset(r * .34, -tp.height / 2));
      canvas.restore();
    }
    canvas.restore();

    // pointer
    final ptr = Path()
      ..moveTo(c.dx - 13, c.dy - r - 16)
      ..lineTo(c.dx + 13, c.dy - r - 16)
      ..lineTo(c.dx, c.dy - r + 12)
      ..close();
    canvas.drawPath(ptr, Paint()..color = const Color(0xFFFF4D6D));
    canvas.drawPath(
      ptr,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5
        ..color = Colors.white,
    );
  }

  @override
  bool shouldRepaint(covariant _WheelPainter old) => old.angle != angle;
}
