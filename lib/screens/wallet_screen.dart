import 'package:flutter/material.dart';
import '../core/theme.dart';
import '../core/utils.dart';
import '../state/app_state.dart';
import '../widgets/common.dart';
import '../widgets/fx.dart';

class WalletScreen extends StatelessWidget {
  const WalletScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final p = context.p;

    return GlowBackground(
      child: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
          children: [
            const Padding(
              padding: EdgeInsets.fromLTRB(4, 6, 4, 14),
              child: Text('کیف پول', style: TextStyle(fontSize: 26, fontWeight: FontWeight.w900)),
            ),
            FadeSlide(
              child: ShineSweep(radius: 30, opacity: .22, child: Container(
                padding: const EdgeInsets.all(22),
                decoration: BoxDecoration(
                  gradient: Brand.gradientNight,
                  borderRadius: BorderRadius.circular(30),
                  boxShadow: [
                    BoxShadow(color: alpha(Brand.primary, .4), blurRadius: 30, offset: const Offset(0, 12)),
                  ],
                ),
                child: Stack(
                  children: [
                    Positioned(
                      left: -30,
                      top: -40,
                      child: Container(
                        width: 160,
                        height: 160,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: RadialGradient(colors: [alpha(Brand.cyan, .4), alpha(Brand.cyan, 0)]),
                        ),
                      ),
                    ),
                    Positioned(
                      right: -40,
                      bottom: -60,
                      child: Container(
                        width: 190,
                        height: 190,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.white.withAlpha(22), width: 1.4),
                        ),
                      ),
                    ),
                    Positioned(
                      right: -10,
                      bottom: -30,
                      child: Container(
                        width: 130,
                        height: 130,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.white.withAlpha(16), width: 1.4),
                        ),
                      ),
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const Icon(Icons.account_balance_wallet_rounded, color: Colors.white70),
                            const SizedBox(width: 8),
                            const Text('موجودی', style: TextStyle(color: Colors.white70)),
                            const Spacer(),
                            Text(Fa.digits(app.profile.phone),
                                style: const TextStyle(color: Colors.white54, fontSize: 12)),
                          ],
                        ),
                        const SizedBox(height: 14),
                        TweenAnimationBuilder<double>(
                          tween: Tween(begin: 0, end: app.wallet),
                          duration: const Duration(milliseconds: 800),
                          curve: Curves.easeOutCubic,
                          builder: (_, v, __) => Row(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text(Fa.money(v),
                                  style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 38,
                                      fontWeight: FontWeight.w900)),
                              const SizedBox(width: 8),
                              const Padding(
                                padding: EdgeInsets.only(bottom: 8),
                                child: Text('تومان', style: TextStyle(color: Colors.white70)),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 10),
                        Text(app.profile.name,
                            style: const TextStyle(color: Colors.white70, fontWeight: FontWeight.w600)),
                      ],
                    ),
                  ],
                ),
              )),
            ),
            const SizedBox(height: 18),
            const SectionTitle('افزایش اعتبار'),
            Row(
              children: [
                for (final a in [50000, 100000, 200000, 500000])
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 3),
                      child: Pressable(
                        onTap: () {
                          app.topUp(a);
                          toast(context, '${Fa.toman(a)} به کیف پول اضافه شد');
                        },
                        child: Container(
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          decoration: BoxDecoration(
                            color: alpha(Brand.primary, .12),
                            borderRadius: BorderRadius.circular(18),
                            border: Border.all(color: alpha(Brand.primary, .3)),
                          ),
                          child: Column(
                            children: [
                              Text('+${Fa.money(a / 1000)}',
                                  style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 15)),
                              Text('هزار', style: TextStyle(color: p.sub, fontSize: 11)),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 6),
            Padding(
              padding: const EdgeInsets.all(4),
              child: Text('در نسخه دمو، افزایش اعتبار بدون درگاه پرداخت و به‌صورت آزمایشی انجام می‌شود.',
                  style: TextStyle(color: p.sub, fontSize: 11.5)),
            ),
            const SizedBox(height: 10),
            GlassCard(
              onTap: () => _promoSheet(context, app),
              child: Row(
                children: [
                  const IconCircle(icon: Icons.local_offer_rounded, color: Brand.warn),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('کد تخفیف', style: TextStyle(fontWeight: FontWeight.w800)),
                        Text('کد هدیه یا تخفیف خود را وارد کنید', style: TextStyle(fontSize: 12)),
                      ],
                    ),
                  ),
                  Icon(Icons.chevron_left_rounded, color: p.sub),
                ],
              ),
            ),
            const SizedBox(height: 10),
            SectionTitle('تراکنش‌ها'),
            if (app.txs.isEmpty)
              Padding(
                padding: const EdgeInsets.all(24),
                child: Center(child: Text('تراکنشی وجود ندارد', style: TextStyle(color: p.sub))),
              ),
            for (final t in app.txs.take(20))
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: GlassCard(
                  radius: 20,
                  padding: const EdgeInsets.all(14),
                  child: Row(
                    children: [
                      IconCircle(
                        icon: t.amount >= 0 ? Icons.south_west_rounded : Icons.north_east_rounded,
                        color: t.amount >= 0 ? Brand.ok : Brand.danger,
                        size: 42,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(t.title,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(fontWeight: FontWeight.w800)),
                            Text(Fa.dateTime(t.date), style: TextStyle(color: p.sub, fontSize: 12)),
                          ],
                        ),
                      ),
                      Text(
                        '${t.amount >= 0 ? '+' : '-'}${Fa.money(t.amount.abs())}',
                        style: TextStyle(
                            fontWeight: FontWeight.w900,
                            color: t.amount >= 0 ? Brand.ok : p.text),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  void _promoSheet(BuildContext context, AppState app) {
    final ctrl = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => Dialog(
        child: Padding(
          padding: const EdgeInsets.all(22),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const IconCircle(icon: Icons.local_offer_rounded, color: Brand.warn, size: 56),
              const SizedBox(height: 12),
              const Text('ثبت کد تخفیف', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 18)),
              const SizedBox(height: 6),
              Text('نمونه: SAFARO20 ، WELCOME ، FRIDAY',
                  style: TextStyle(color: ctx.p.sub, fontSize: 12.5)),
              const SizedBox(height: 14),
              TextField(
                controller: ctrl,
                textDirection: TextDirection.ltr,
                textCapitalization: TextCapitalization.characters,
                decoration: const InputDecoration(hintText: 'CODE'),
              ),
              const SizedBox(height: 16),
              GradientButton(
                label: 'ثبت',
                height: 48,
                onPressed: () {
                  final e = app.applyPromo(ctrl.text);
                  Navigator.of(ctx).pop();
                  if (e != null) {
                    toast(context, e, error: true);
                  } else {
                    toast(context, '${app.promo!.title} — روی سفر بعدی اعمال می‌شود');
                  }
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}
