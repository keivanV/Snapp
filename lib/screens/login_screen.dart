import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../core/theme.dart';
import '../core/utils.dart';
import '../state/app_state.dart';
import '../widgets/common.dart';
import '../widgets/fx.dart';
import 'home_shell.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  int _step = 0; // 0 phone, 1 otp, 2 name
  final _phone = TextEditingController();
  final _otp = TextEditingController();
  final _name = TextEditingController();
  final _otpFocus = FocusNode();
  bool _busy = false;

  @override
  void dispose() {
    _phone.dispose();
    _otp.dispose();
    _name.dispose();
    _otpFocus.dispose();
    super.dispose();
  }

  Future<void> _next() async {
    if (_step == 0) {
      final p = Fa.toEn(_phone.text.trim());
      if (!RegExp(r'^09\d{9}$').hasMatch(p)) {
        toast(context, 'شماره موبایل معتبر نیست (مثلاً ۰۹۱۲۱۲۳۴۵۶۷)', error: true);
        return;
      }
      setState(() => _busy = true);
      await Future.delayed(const Duration(milliseconds: 700));
      if (!mounted) return;
      setState(() {
        _busy = false;
        _step = 1;
      });
    } else if (_step == 1) {
      if (Fa.toEn(_otp.text.trim()).length < 4) {
        toast(context, 'کد ۴ رقمی را وارد کنید', error: true);
        return;
      }
      setState(() => _busy = true);
      await Future.delayed(const Duration(milliseconds: 600));
      if (!mounted) return;
      setState(() {
        _busy = false;
        _step = 2;
      });
    } else {
      final app = AppScope.read(context);
      app.login(Fa.toEn(_phone.text.trim()), _name.text);
      app.tabNotifier.value = 0;
      app.modeNotifier.value = ServiceMode.ride;
      // Permission is requested inside HomeShell after the Activity is ready.
      if (!mounted) return;
      Navigator.of(context).pushReplacement(fadeRoute(const HomeShell()));
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = context.p;
    final titles = ['ورود یا ثبت‌نام', 'کد تایید', 'خوش آمدید!'];
    final subs = [
      'شماره موبایل خود را وارد کنید تا کد تایید برایتان ارسال شود.',
      'کد ۴ رقمی ارسال‌شده به ${Fa.digits(_phone.text)} را وارد کنید.\n(نسخه دمو: هر کد ۴ رقمی پذیرفته می‌شود)',
      'برای شخصی‌سازی تجربه‌تان، نام خود را بنویسید.',
    ];
    return Scaffold(
      body: GlowBackground(
        strong: true,
        child: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(22, 22, 22, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // ── hero ──
                FadeSlide(
                  child: Column(
                    children: [
                      Floating(
                        amplitude: 5,
                        child: GlowPulse(
                          color: Brand.primary,
                          radius: 28,
                          child: ShineSweep(
                            radius: 28,
                            opacity: .5,
                            child: Container(
                              width: 84,
                              height: 84,
                              decoration: BoxDecoration(
                                gradient: Brand.gradient,
                                borderRadius: BorderRadius.circular(28),
                                border: Border.all(color: Colors.white.withAlpha(70)),
                              ),
                              child: const Icon(Icons.near_me_rounded, color: Colors.white, size: 46),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      ShaderMask(
                        shaderCallback: (r) => Brand.gradientAurora.createShader(r),
                        child: const Text('سفرو',
                            style: TextStyle(fontSize: 34, fontWeight: FontWeight.w900, color: Colors.white)),
                      ),
                      const SizedBox(height: 2),
                      Text('هر سفر، یک تجربه مطمئن', style: TextStyle(color: p.sub, fontSize: 13)),
                    ],
                  ),
                ),
                const SizedBox(height: 26),
                // ── step progress ──
                Row(
                  children: List.generate(3, (i) {
                    final done = i <= _step;
                    return Expanded(
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 450),
                        curve: Curves.easeOutCubic,
                        height: 5,
                        margin: const EdgeInsets.symmetric(horizontal: 3),
                        decoration: BoxDecoration(
                          gradient: done ? Brand.gradient : null,
                          color: done ? null : alpha(p.sub, .22),
                          borderRadius: BorderRadius.circular(5),
                          
                        ),
                      ),
                    );
                  }),
                ),
                const SizedBox(height: 18),
                // ── form card ──
                FadeSlide(
                  delayMs: 120,
                  child: GlassCard(
                    radius: 30,
                    padding: const EdgeInsets.fromLTRB(22, 24, 22, 22),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        AnimatedSwitcher(
                          duration: const Duration(milliseconds: 380),
                          transitionBuilder: (c, a) => FadeTransition(
                            opacity: a,
                            child: SlideTransition(
                              position: Tween<Offset>(begin: const Offset(.08, 0), end: Offset.zero).animate(a),
                              child: c,
                            ),
                          ),
                          child: Column(
                            key: ValueKey(_step),
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(titles[_step],
                                  style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w900)),
                              const SizedBox(height: 8),
                              Text(subs[_step],
                                  style: TextStyle(color: p.sub, fontSize: 14, height: 1.8)),
                            ],
                          ),
                        ),
                        const SizedBox(height: 24),
                        AnimatedSwitcher(
                          duration: const Duration(milliseconds: 380),
                          transitionBuilder: (c, a) => FadeTransition(
                            opacity: a,
                            child: ScaleTransition(scale: Tween<double>(begin: .96, end: 1).animate(a), child: c),
                          ),
                          child: KeyedSubtree(key: ValueKey('f$_step'), child: _field()),
                        ),
                        const SizedBox(height: 24),
                        GradientButton(
                          label: _step == 2 ? 'شروع سفر' : (_step == 1 ? 'تایید و ادامه' : 'دریافت کد'),
                          icon: _step == 2 ? Icons.rocket_launch_rounded : Icons.arrow_back_rounded,
                          loading: _busy,
                          onPressed: _next,
                        ),
                        if (_step == 1)
                          Center(
                            child: TextButton(
                              onPressed: () => setState(() => _step = 0),
                              child: const Text('ویرایش شماره'),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 26),
                Wrap(
                  alignment: WrapAlignment.center,
                  spacing: 10,
                  runSpacing: 10,
                  
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _field() {
    switch (_step) {
      case 0:
        return TextField(
          controller: _phone,
          keyboardType: TextInputType.phone,
          maxLength: 11,
          textDirection: TextDirection.ltr,
          style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700, letterSpacing: 2),
          inputFormatters: const [FaDigitsFormatter()],
          decoration: const InputDecoration(
            hintText: '۰۹۱۲۳۴۵۶۷۸۹۰',
            counterText: '',
            prefixIcon: Icon(Icons.phone_iphone_rounded),
          ),
        );
      case 1:
        return _otpBoxes();
      default:
        return TextField(
          controller: _name,
          textInputAction: TextInputAction.done,
          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
          decoration: const InputDecoration(
            hintText: 'نام و نام خانوادگی',
            prefixIcon: Icon(Icons.person_rounded),
          ),
        );
    }
  }

  /// Four animated digit boxes driven by an invisible text field.
  Widget _otpBoxes() {
    final p = context.p;
    final code = Fa.toEn(_otp.text.trim());
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => _otpFocus.requestFocus(),
      child: Stack(
        children: [
          Directionality(
            textDirection: TextDirection.ltr,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: List.generate(4, (i) {
                final filled = i < code.length;
                final active = i == code.length && code.length < 4;
                return AnimatedContainer(
                  duration: const Duration(milliseconds: 220),
                  curve: Curves.easeOutCubic,
                  width: 62,
                  height: 74,
                  decoration: BoxDecoration(
                    color: filled ? p.card : p.fill,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: active ? p.text : (filled ? alpha(p.text, .35) : Colors.transparent),
                      width: active ? 1.8 : 1.2,
                    ),
                    boxShadow: null,
                  ),
                  alignment: Alignment.center,
                  child: AnimatedScale(
                    scale: filled ? 1 : .4,
                    duration: const Duration(milliseconds: 260),
                    curve: Curves.easeOutBack,
                    child: Text(filled ? Fa.digits(code[i]) : '',
                        style: const TextStyle(fontSize: 30, fontWeight: FontWeight.w900)),
                  ),
                );
              }),
            ),
          ),
          Positioned.fill(
            child: Opacity(
              opacity: 0,
              child: TextField(
                controller: _otp,
                focusNode: _otpFocus,
                autofocus: true,
                keyboardType: TextInputType.number,
                maxLength: 4,
                showCursor: false,
                inputFormatters: const [FaDigitsFormatter()],
                onChanged: (v) {
                  setState(() {});
                  if (Fa.toEn(v.trim()).length == 4 && !_busy) {
                    _otpFocus.unfocus();
                    _next();
                  }
                },
                decoration: const InputDecoration(counterText: ''),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
