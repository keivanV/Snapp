import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../core/theme.dart';
import '../state/app_state.dart';
import '../widgets/common.dart';
import 'activity_screen.dart';
import 'map_home_screen.dart';
import 'profile_screen.dart';
import 'shops_screen.dart';
import 'support_screen.dart';
import 'wallet_screen.dart';

class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  late final AppState _app;

  int get _tab => _app.tabNotifier.value;

  @override
  void initState() {
    super.initState();
    _app = AppScope.read(context);
    _app.tabNotifier.addListener(_onTab);
    _app.modeNotifier.addListener(_onTab);
    // Request location once the main Activity is resumed (avoids invalid permission request).
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      await Future<void>.delayed(const Duration(milliseconds: 400));
      if (!mounted) return;
      await _app.ensureLocationPermission(openSettingsIfBlocked: false);
    });
  }

  void _onTab() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _app.tabNotifier.removeListener(_onTab);
    _app.modeNotifier.removeListener(_onTab);
    super.dispose();
  }

  void goTo(int i) => _app.tabNotifier.value = i;

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final hideNav = _tab == 0 && app.phase != RidePhase.idle;
    final shop = app.mode == ServiceMode.shop;
    final pages = <Widget>[
      _ModeStage(mode: app.mode),
      const ActivityScreen(),
      const WalletScreen(),
      SupportScreen(onOpenTab: goTo),
      const ProfileScreen(),
    ];
    return Scaffold(
      extendBody: false,
      body: _FadeIndexedStack(index: _tab, children: pages),
      bottomNavigationBar:
          hideNav ? null : _NavBar(index: _tab, onTap: goTo, alert: app.hasActiveTrip, shop: shop),
    );
  }
}

class _NavBar extends StatelessWidget {
  final int index;
  final ValueChanged<int> onTap;
  final bool alert;
  final bool shop;
  const _NavBar(
      {required this.index, required this.onTap, required this.alert, required this.shop});

  @override
  Widget build(BuildContext context) {
    final p = context.p;
    final items = [
      shop
          ? (Icons.storefront_rounded, Icons.storefront_outlined, 'فروشگاه')
          : (Icons.explore_rounded, Icons.explore_outlined, 'سفر'),
      (Icons.history_rounded, Icons.history_rounded, 'سفرها'),
      (Icons.account_balance_wallet_rounded, Icons.account_balance_wallet_outlined, 'کیف پول'),
      (Icons.shield_rounded, Icons.shield_outlined, 'پشتیبانی'),
      (Icons.person_rounded, Icons.person_outline_rounded, 'من'),
    ];
    final n = items.length;
    return SafeArea(
      top: false,
      child: Container(
        height: 64,
        decoration: BoxDecoration(
          color: p.surface,
          border: Border(top: BorderSide(color: p.border)),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.zero,
          child: Container(
            color: Colors.transparent,
            child: Container(
              child: Stack(
                children: [
                  // sliding gradient pill behind the active item
                  AnimatedAlign(
                    duration: const Duration(milliseconds: 420),
                    curve: Curves.easeOutCubic,
                    alignment: AlignmentDirectional(-1 + 2 * index / (n - 1), 0),
                    child: FractionallySizedBox(
                      widthFactor: 1 / n,
                      heightFactor: 1,
                      child: Padding(
                        padding: const EdgeInsets.all(6),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 420),
                          decoration: BoxDecoration(
                            color: p.dark ? const Color(0x26000000) : Brand.primarySoft,
                            borderRadius: BorderRadius.circular(18),
                          ),
                        ),
                      ),
                    ),
                  ),
                  Row(
                    children: List.generate(n, (i) {
                      final on = i == index;
                      final it = items[i];
                      return Expanded(
                        child: GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: () {
                            if (!on) HapticFeedback.selectionClick();
                            onTap(i);
                          },
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Stack(
                                clipBehavior: Clip.none,
                                children: [
                                  AnimatedScale(
                                    scale: on ? 1.1 : 1,
                                    duration: const Duration(milliseconds: 380),
                                    curve: Curves.easeOutBack,
                                    child: AnimatedSwitcher(
                                      duration: const Duration(milliseconds: 220),
                                      child: Icon(
                                        on ? it.$1 : it.$2,
                                        key: ValueKey(on),
                                        size: 24,
                                        color: on ? Brand.primary : p.sub,
                                      ),
                                    ),
                                  ),
                                  if (i == 3 && alert)
                                    Positioned(
                                      top: -2,
                                      right: -4,
                                      child: Container(
                                        width: 9,
                                        height: 9,
                                        decoration: BoxDecoration(
                                          color: Brand.ok,
                                          shape: BoxShape.circle,
                                          border: Border.all(color: p.surface, width: 1.5),
                                          
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                              const SizedBox(height: 4),
                              AnimatedDefaultTextStyle(
                                duration: const Duration(milliseconds: 260),
                                style: TextStyle(
                                  fontFamily: Theme.of(context).textTheme.bodyMedium?.fontFamily,
                                  fontSize: 10.8,
                                  fontWeight: on ? FontWeight.w800 : FontWeight.w500,
                                  color: on ? Brand.primary : p.sub,
                                ),
                                child: Text(it.$3),
                              ),
                            ],
                          ),
                        ),
                      );
                    }),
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

/// IndexedStack that cross-fades when the tab changes (all tabs stay alive).
class _FadeIndexedStack extends StatefulWidget {
  final int index;
  final List<Widget> children;
  const _FadeIndexedStack({required this.index, required this.children});

  @override
  State<_FadeIndexedStack> createState() => _FadeIndexedStackState();
}

class _FadeIndexedStackState extends State<_FadeIndexedStack>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 340), value: 1);

  @override
  void didUpdateWidget(covariant _FadeIndexedStack old) {
    super.didUpdateWidget(old);
    if (old.index != widget.index) _c.forward(from: 0);
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final curve = CurvedAnimation(parent: _c, curve: Curves.easeOutCubic);
    return FadeTransition(
      opacity: curve,
      child: SlideTransition(
        position: Tween<Offset>(begin: const Offset(0, .02), end: Offset.zero).animate(curve),
        child: IndexedStack(index: widget.index, children: widget.children),
      ),
    );
  }
}

/// Hosts the first tab: the ride map or the shopping map. Switching plays a
/// soft slide + scale + fade so the two worlds feel like one app.
class _ModeStage extends StatelessWidget {
  final ServiceMode mode;
  const _ModeStage({required this.mode});

  @override
  Widget build(BuildContext context) {
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 520),
      switchInCurve: Curves.easeOutCubic,
      switchOutCurve: Curves.easeInCubic,
      layoutBuilder: (current, previous) => Stack(
        fit: StackFit.expand,
        children: [...previous, if (current != null) current],
      ),
      transitionBuilder: (child, anim) {
        final toShop = child.key == const ValueKey(ServiceMode.shop);
        return FadeTransition(
          opacity: anim,
          child: SlideTransition(
            position: Tween<Offset>(begin: Offset(toShop ? -.06 : .06, 0), end: Offset.zero)
                .animate(anim),
            child: ScaleTransition(
              scale: Tween<double>(begin: .96, end: 1).animate(anim),
              child: child,
            ),
          ),
        );
      },
      child: mode == ServiceMode.shop
          ? const ShopsMapScreen(key: ValueKey(ServiceMode.shop), embedded: true)
          : const MapHomeScreen(key: ValueKey(ServiceMode.ride)),
    );
  }
}