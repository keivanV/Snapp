import 'package:flutter/material.dart';
import '../core/theme.dart';
import '../state/app_state.dart';
import '../widgets/common.dart';
import '../widgets/fx.dart';
import 'home_shell.dart';

/// First screen after login: choose between requesting a ride and shopping.
class ServicePickerScreen extends StatelessWidget {
  const ServicePickerScreen({super.key});

  /// Both services live in the same shell; this only decides which one is
  /// shown first (the user can flip with the switcher at any time).
  void _open(BuildContext context, ServiceMode mode) {
    final app = AppScope.read(context);
    app.tabNotifier.value = 0;
    app.modeNotifier.value = mode;
    Navigator.of(context).push(fadeRoute(const HomeShell()));
  }

  @override
  Widget build(BuildContext context) {
    final p = context.p;
    final app = AppScope.of(context);
    final name = app.profile.name.trim();
    return Scaffold(
      body: AuroraBackground(
        strong: true,
        child: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                FadeSlide(
                  child: Row(
                    children: [
                      Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          gradient: Brand.gradient,
                          shape: BoxShape.circle,
                          boxShadow: glow(Brand.primary, o: .25, blur: 10, dy: 4),
                        ),
                        child: const Icon(Icons.navigation_rounded, color: Colors.white, size: 24),
                      ),
                      const SizedBox(width: 12),
                      Text('سفرو',
                          style: TextStyle(
                              fontSize: 22, fontWeight: FontWeight.w900, color: p.text)),
                    ],
                  ),
                ),
                const SizedBox(height: 26),
                FadeSlide(
                  delayMs: 80,
                  child: Text(name.isEmpty ? 'سلام 👋' : 'سلام $name 👋',
                      style: TextStyle(
                          fontSize: 26, fontWeight: FontWeight.w900, height: 1.4, color: p.text)),
                ),
                const SizedBox(height: 4),
                FadeSlide(
                  delayMs: 140,
                  child: Text('امروز چه کاری دارید؟',
                      style: TextStyle(fontSize: 15, color: p.sub, fontWeight: FontWeight.w600)),
                ),
                const SizedBox(height: 26),
                FadeSlide(
                  delayMs: 220,
                  child: _ServiceCard(
                    title: 'درخواست سفر',
                    subtitle: 'مبدا و مقصد را روی نقشه انتخاب کنید و راننده بخواهید',
                    icon: Icons.local_taxi_rounded,
                    gradient: Brand.gradient,
                    chips: const ['نقشه زنده', 'مسیر سبز', 'پایش سفر'],
                    onTap: () => _open(context, ServiceMode.ride),
                  ),
                ),
                const SizedBox(height: 18),
                FadeSlide(
                  delayMs: 320,
                  child: _ServiceCard(
                    title: 'خرید از فروشگاه‌ها',
                    subtitle: 'فروشگاه‌های اطراف را ببینید و قفسه‌ها را زنده مرور کنید',
                    icon: Icons.shopping_bag_rounded,
                    gradient: Brand.gradientWarm,
                    chips: const ['فروشگاه‌های اطراف', 'قفسه زنده', 'سفارش آسان'],
                    onTap: () => _open(context, ServiceMode.shop),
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

class _ServiceCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final IconData icon;
  final Gradient gradient;
  final List<String> chips;
  final VoidCallback onTap;
  const _ServiceCard({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.gradient,
    required this.chips,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      radius: 32,
      gradient: gradient,
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 18),
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Floating(
                amplitude: 4,
                child: Container(
                  width: 64,
                  height: 64,
                  decoration: BoxDecoration(
                    color: Colors.white.withAlpha(46),
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white.withAlpha(90)),
                  ),
                  child: Icon(icon, color: Colors.white, size: 34),
                ),
              ),
              const Spacer(),
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: Colors.white.withAlpha(36),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.arrow_back_rounded, color: Colors.white, size: 22),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Text(title,
              style: const TextStyle(
                  color: Colors.white, fontSize: 22, fontWeight: FontWeight.w900)),
          const SizedBox(height: 6),
          Text(subtitle,
              style: const TextStyle(color: Colors.white70, fontSize: 13.5, height: 1.7)),
          const SizedBox(height: 14),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final c in chips)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 5),
                  decoration: BoxDecoration(
                    color: Colors.white.withAlpha(34),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(c,
                      style: const TextStyle(
                          color: Colors.white, fontSize: 11.5, fontWeight: FontWeight.w700)),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
