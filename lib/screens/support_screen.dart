import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';
import '../core/theme.dart';
import '../core/utils.dart';
import '../state/app_state.dart';
import '../widgets/common.dart';
import 'support_chat_screen.dart';

/// شماره سازنده اپ
const kCreatorPhone = '09120212280';

class SupportScreen extends StatelessWidget {
  final ValueChanged<int> onOpenTab;
  const SupportScreen({super.key, required this.onOpenTab});

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final p = context.p;
    final active = app.hasActiveTrip;

    final faqs = [
      (
        'پایش سفر چگونه کار می‌کند؟',
        'از لحظه تخصیص راننده تا رسیدن به مقصد، موقعیت GPS، سرعت و مسیر به‌صورت لحظه‌ای ثبت و توسط تیم ایمنی رصد می‌شود.',
      ),
      (
        'کد سفر برای چیست؟',
        'کد ۴ رقمی تضمین می‌کند سوار خودروی درست شده‌اید. فقط پس از رسیدن راننده اعلام کنید.',
      ),
      (
        'چطور کرایه برگشت می‌خورد؟',
        'اگر مشکلی در سفر بود، از جزئیات سفر «گزارش مشکل» را بزنید. پس از بررسی، مبلغ به کیف پول بازمی‌گردد.',
      ),
      (
        'چطور با پشتیبانی تماس بگیرم؟',
        'از چت آنلاین یا تماس مستقیم با سازنده اپ (${Fa.digits(kCreatorPhone)}) می‌توانید در ارتباط باشید.',
      ),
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
                      ? [const Color(0xFF111111), const Color(0xFF1F2937)]
                      : [const Color(0xFF374151), const Color(0xFF1F2937)],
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
                Expanded(
                  child: _actionCard(Icons.phone_outlined, 'تماس با سازنده', () async {
                    final uri = Uri(scheme: 'tel', path: kCreatorPhone);
                    if (await canLaunchUrl(uri)) {
                      await launchUrl(uri);
                    } else {
                      await Clipboard.setData(const ClipboardData(text: kCreatorPhone));
                      if (context.mounted) {
                        toast(context, 'شماره ${Fa.digits(kCreatorPhone)} کپی شد');
                      }
                    }
                  }),
                ),
              ],
            ),
            const SizedBox(height: 16),
            GlassCard(
              radius: 20,
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: Brand.primarySoft,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: const Icon(Icons.person_rounded, color: Brand.primary, size: 26),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('سازنده اپلیکیشن',
                            style: TextStyle(fontWeight: FontWeight.w900, fontSize: 15)),
                        const SizedBox(height: 4),
                        Text(
                          Fa.digits(kCreatorPhone),
                          style: TextStyle(
                            color: p.sub,
                            fontWeight: FontWeight.w700,
                            fontSize: 14.5,
                            letterSpacing: 0.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: () async {
                      await Clipboard.setData(const ClipboardData(text: kCreatorPhone));
                      if (context.mounted) toast(context, 'شماره کپی شد');
                    },
                    icon: const Icon(Icons.copy_rounded, size: 20),
                    color: Brand.primary,
                  ),
                ],
              ),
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
        child: Material(
          color: Colors.transparent,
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
      ),
    );
  }
}
