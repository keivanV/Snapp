import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../core/theme.dart';
import '../state/app_state.dart';
import 'common.dart';

/// Glass pill with a sliding gradient thumb that flips the whole app between
/// ride mode (سفر) and shopping mode (فروشگاه). It is shown on both map
/// screens so the user can jump back and forth with a single tap.
class ModeSwitcher extends StatelessWidget {
  const ModeSwitcher({super.key});

  static const _dur = Duration(milliseconds: 460);

  @override
  Widget build(BuildContext context) {
    final app = AppScope.read(context);
    return ValueListenableBuilder<ServiceMode>(
      valueListenable: app.modeNotifier,
      builder: (context, mode, _) {
        final shop = mode == ServiceMode.shop;
        final tint = Brand.tintForMode(shop);
        return GlassCard(
          radius: 28,
          blur: 16,
          border: true,
          padding: const EdgeInsets.all(4),
          child: SizedBox(
            height: 44,
            child: Stack(
              children: [
                AnimatedAlign(
                  duration: _dur,
                  curve: Curves.easeOutCubic,
                  alignment: AlignmentDirectional(shop ? 1 : -1, 0),
                  child: FractionallySizedBox(
                    widthFactor: .5,
                    heightFactor: 1,
                    child: AnimatedContainer(
                      duration: _dur,
                      curve: Curves.easeOutCubic,
                      decoration: BoxDecoration(
                        gradient: Brand.forMode(shop),
                        borderRadius: BorderRadius.circular(24),
                        boxShadow: glow(tint, o: .30, blur: 12, dy: 4),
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
              scale: on ? 1.08 : 1,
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
