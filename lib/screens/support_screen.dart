import 'package:flutter/material.dart';
import '../core/theme.dart';
import '../state/app_state.dart';
import '../widgets/common.dart';
import 'support_chat_screen.dart';

class SupportScreen extends StatelessWidget {
  final ValueChanged<int> onOpenTab;
  const SupportScreen({super.key, required this.onOpenTab});

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final p = context.p;
    final active = app.hasActiveTrip;

    const faqs = [
      ('پایش سفر چگونه کار می‌کند؟',
          'از لحظه تخصیص راننده تا رسیدن به مقصد، موقعیت GPS، سرعت و مسیر به‌صورت لحظه‌ای ثبت و توسط تیم ایمنی رصد می‌شود.'),
      ('کد سفر برای چیست؟',
          'کد ۴ رقمی تضمین می‌کند سوار خودروی درست شده‌اید. فقط پس از رسیدن راننده اعلام کنید.'),
      ('چطور کرایه برگشت می‌خورد؟',
          'اگر مشکلی در سفر بود، از جزئیات سفر «گزارش مشکل» را بزنید. پس از بررسی، مبلغ به کیف پول بازمی‌گردد.'),
      ('چطور با پشتیبانی تماس بگیرم؟',
          'از چت آنلاین یا تماس مستقیم می‌توانید با تیم پشتیبانی در ارتباط باشید.'),
    ];

    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FA),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 100),
          children: [
            const Text('پشتیبانی', style: TextStyle(fontSize: 26, fontWeight: FontWeight.w900)),
            const SizedBox(height: 6),
            Text('ما همیشه اینجاییم تا کمک کنیم', style: TextStyle(color: p.sub, fontSize: 14)),
            const SizedBox(height: 20),

            // Hero status card
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: active
                      ? [const Color(0xFF00D26A), const Color(0xFF00B35A)]
                      : [const Color(0xFF00C46A), const Color(0xFF00A854)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(24),
                boxShadow: [
                  BoxShadow(color: Brand.primary.withOpacity(0.35), blurRadius: 24, offset: const Offset(0, 10)),
                ],
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(active ? 'سفر شما تحت پایش است' : 'ایمنی شما اولویت ماست',
                            style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 18)),
                        const SizedBox(height: 6),
                        Text(active ? 'تیم ایمنی لحظه‌ای مسیر شما را دنبال می‌کند' : 'پشتیبانی ۲۴ ساعته در دسترس است',
                            style: TextStyle(color: Colors.white.withOpacity(0.9), fontSize: 13.5)),
                      ],
                    ),
                  ),
                  const Icon(Icons.shield_rounded, color: Colors.white, size: 48),
                ],
              ),
            ),
            const SizedBox(height: 20),

            // Quick actions
            Row(
              children: [
                Expanded(child: _actionCard(Icons.chat_bubble_outline_rounded, 'چت پشتیبانی', () {
                  Navigator.of(context).push(fadeRoute(const SupportChatScreen()));
                })),
                const SizedBox(width: 12),
                Expanded(child: _actionCard(Icons.phone_outlined, 'تماس', () {})),
              ],
            ),
            const SizedBox(height: 24),

            const Text('سوالات متداول', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
            const SizedBox(height: 12),
            ...faqs.map((f) => _faqTile(f.$1, f.$2)),
          ],
        ),
      ),
    );
  }

  Widget _actionCard(IconData icon, String title, VoidCallback onTap) {
    return Pressable(
      onTap: onTap,
      child: GlassCard(
        radius: 20,
        padding: const EdgeInsets.symmetric(vertical: 20),
        child: Column(
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(color: Brand.primarySoft, shape: BoxShape.circle),
              child: Icon(icon, color: Brand.primary, size: 26),
            ),
            const SizedBox(height: 10),
            Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
          ],
        ),
      ),
    );
  }

  Widget _faqTile(String q, String a) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: GlassCard(
        radius: 18,
        padding: EdgeInsets.zero,
        child: ExpansionTile(
          title: Text(q, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              child: Text(a, style: const TextStyle(height: 1.6, fontSize: 13.5)),
            ),
          ],
        ),
      ),
    );
  }
}
