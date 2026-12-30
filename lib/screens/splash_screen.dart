import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import '../state/app_state.dart';
import '../widgets/common.dart';
import 'home_shell.dart';
import 'login_screen.dart';

/// First frame: a white page, a blue Safaro mark, and a car driving
/// around it on a blue ring.
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> with TickerProviderStateMixin {
  static const _blue = Color(0xFF1A73E8);
  static const _blueDeep = Color(0xFF0D5BD7);

  late final AnimationController _in =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 700))..forward();
  late final AnimationController _orbit =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 2800))..repeat();
  Timer? _t;

  @override
  void initState() {
    super.initState();
    _t = Timer(const Duration(milliseconds: 2600), _go);
  }

  void _go() {
    if (!mounted) return;
    final app = AppScope.read(context);
    if (!app.loggedIn) {
      Navigator.of(context).pushReplacement(fadeRoute(const LoginScreen()));
      return;
    }
    app.tabNotifier.value = 0;
    app.modeNotifier.value = ServiceMode.ride;
    // Permission is requested on HomeShell after the Activity is fully ready
    // (requesting during splash often causes "invalid location permission request" on Android).
    Navigator.of(context).pushReplacement(fadeRoute(const HomeShell()));
  }

  @override
  void dispose() {
    _t?.cancel();
    _in.dispose();
    _orbit.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final fade = CurvedAnimation(parent: _in, curve: Curves.easeOutCubic);
    return Scaffold(
      backgroundColor: Colors.white,
      body: Center(
        child: FadeTransition(
          opacity: fade,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(
                width: 280,
                height: 280,
                child: AnimatedBuilder(
                  animation: _orbit,
                  builder: (_, __) {
                    final a = _orbit.value * 2 * pi;
                    const ring = 112.0;
                    const box = 280.0;
                    final cx = box / 2 + cos(a) * ring;
                    final cy = box / 2 + sin(a) * ring;
                    return Stack(
                      alignment: Alignment.center,
                      children: [
                        Container(
                          width: ring * 2,
                          height: ring * 2,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(color: _blue.withAlpha(46), width: 10),
                          ),
                        ),
                        Container(
                          width: ring * 2,
                          height: ring * 2,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(color: _blue, width: 3.5),
                          ),
                        ),
                        _mark(),
                        Positioned(
                          left: cx - 20,
                          top: cy - 20,
                          child: Transform.rotate(
                            angle: a + pi / 2,
                            child: Container(
                              width: 40,
                              height: 40,
                              decoration: BoxDecoration(
                                color: Colors.white,
                                shape: BoxShape.circle,
                                boxShadow: [
                                  BoxShadow(
                                    color: _blue.withAlpha(70),
                                    blurRadius: 10,
                                    offset: const Offset(0, 3),
                                  ),
                                ],
                              ),
                              child: const Icon(Icons.directions_car_filled_rounded,
                                  color: _blue, size: 26),
                            ),
                          ),
                        ),
                      ],
                    );
                  },
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'سفرو',
                style: TextStyle(
                  color: _blue,
                  fontSize: 52,
                  fontWeight: FontWeight.w900,
                  height: 1,
                  letterSpacing: 0.5,
                ),
              ),
              const SizedBox(height: 10),
              const Text(
                'هر سفر، یک تجربه مطمئن',
                style: TextStyle(
                  color: Color(0xFF8AA0B8),
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 28),
              const SizedBox(
                width: 22,
                height: 22,
                child: CircularProgressIndicator(
                  strokeWidth: 2.4,
                  color: _blueDeep,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _mark() {
    return Container(
      width: 118,
      height: 118,
      decoration: BoxDecoration(
        color: _blue,
        borderRadius: BorderRadius.circular(36),
        boxShadow: [
          BoxShadow(color: _blue.withAlpha(56), blurRadius: 28, offset: const Offset(0, 12)),
        ],
      ),
      child: const Icon(Icons.near_me_rounded, size: 64, color: Colors.white),
    );
  }
}
