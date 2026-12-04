import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'theme.dart';
import '../state/app_state.dart';
import 'common.dart';

/// Glass pill with a sliding gradient thumb that flips the whole app between
/// ride mode (سفر) and shopping mode (فروشگاه). It is shown on both map
/// screens so the user can jump back and forth with a single tap.
class ModeSwitcher extends StatelessWidget {
  /// رنگ زنجیرهٔ انتخاب‌شده. اگر خالی باشد دکمهٔ «فروشگاه» سبز می‌ماند.
  final Color? shopColor;
  final Color? shopColorDeep;
  const ModeSwitcher({super.key, this.shopColor, this.shopColorDeep});

  static const _dur = Duration(milliseconds: 460);

  @override
  Widget build(BuildContext context) {
    final app = AppScope.read(context);
    return ValueListenableBuilder<ServiceMode>(
      valueListenable: app.modeNotifier,
      builder: (context, mode, _) {
        final shop = mode == ServiceMode.shop;
        return GlassCard(
          radius: 26,
          blur: 14,
          padding: const EdgeInsets.all(4),
          child: SizedBox(
            height: 42,
            child: Stack(
              children: [
                AnimatedAlign(
                  duration: _dur,
                  curve: Curves.easeOutBack,
                  alignment: AlignmentDirectional(shop ? 1 : -1, 0),
                  child: FractionallySizedBox(
                    widthFactor: .5,
                    heightFactor: 1,
                    child: AnimatedContainer(
                      duration: _dur,
                      curve: Curves.easeOutCubic,
                      decoration: BoxDecoration(
                        gradient: _thumbGradient(shop),
                        borderRadius: BorderRadius.circular(22),
                        boxShadow: glow(_thumbTint(shop), o: .5, blur: 16, dy: 5),
                      ),
                    ),
                  ),
                ),
                Row(
                  children: [
                    Expanded(
                      child: _Segment(
                        icon: Icons.local_taxi_rounded,
                        label: 'سفر',
                        on: !shop,
                        onTap: () => app.setMode(ServiceMode.ride),
                      ),
                    ),
                    Expanded(
                      child: _Segment(
                        icon: Icons.storefront_rounded,
                        label: 'فروشگاه',
                        on: shop,
                        onTap: () => app.setMode(ServiceMode.shop),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  LinearGradient _thumbGradient(bool shop) {
    if (shop && shopColor != null) {
      final deep = shopColorDeep ?? shopColor!;
      return LinearGradient(
        colors: [shopColor!, deep],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      );
    }
    return Brand.forMode(shop);
  }

  Color _thumbTint(bool shop) =>
      (shop && shopColor != null) ? shopColor! : Brand.tintForMode(shop);
}

class _Segment extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool on;
  final VoidCallback onTap;
  const _Segment({required this.icon, required this.label, required this.on, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final p = context.p;
    final color = on ? Colors.white : p.sub;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () {
        if (!on) HapticFeedback.selectionClick();
        onTap();
      },
      child: Center(
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            AnimatedScale(
              scale: on ? 1.15 : 1,
              duration: const Duration(milliseconds: 380),
              curve: Curves.easeOutBack,
              child: Icon(icon, size: 20, color: color),
            ),
            const SizedBox(width: 6),
            AnimatedDefaultTextStyle(
              duration: const Duration(milliseconds: 260),
              style: TextStyle(
                fontFamily: Theme.of(context).textTheme.bodyMedium?.fontFamily,
                fontSize: 13.5,
                fontWeight: on ? FontWeight.w900 : FontWeight.w600,
                color: color,
              ),
              child: Text(label),
            ),
          ],
        ),
      ),
    );
  }
}
