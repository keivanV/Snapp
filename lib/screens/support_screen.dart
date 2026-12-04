import 'package:flutter/material.dart';
import '../core/theme.dart';
import '../core/utils.dart';
import '../state/app_state.dart';
import '../widgets/common.dart';
import '../widgets/dialogs.dart';
import 'monitor_screen.dart';
import 'operator_console_screen.dart';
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
          'از لحظه تخصیص راننده تا رسیدن به مقصد، موقعیت GPS، سرعت، انطباق با مسیر و توقف‌های غیرعادی به‌صورت لحظه‌ای ثبت و توسط تیم ایمنی رصد می‌شود. در صورت انحراف یا توقف طولانی، اپراتور به‌صورت خودکار مطلع می‌شود.'),
      ('کد سفر برای چیست؟',
          'کد ۴ رقمی تضمین می‌کند سوار خودروی درست شده‌اید. فقط پس از رسیدن راننده و هنگام سوار شدن آن را اعلام کنید.'),
      ('مسیر پیشنهادی بر چه اساس انتخاب می‌شود؟',
          'سریع‌ترین مسیر با توجه به ترافیک لحظه‌ای و نزدیک‌ترین مسیر بر اساس کمترین مسافت محاسبه و کنار هم نمایش داده می‌شود.'),
      ('چطور کرایه برگشت می‌خورد؟',
          'اگر مسیر اشتباه یا مشکلی در سفر بود، از جزئیات سفر «گزارش مشکل» را بزنید؛ پس از بررسی گزارش پایش، مبلغ به کیف پول بازگردانده می‌شود.'),
    ];

    return GlowBackground(
      child: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
          children: [
            const Padding(
              padding: EdgeInsets.fromLTRB(4, 6, 4, 14),
              child: Text('ایمنی و پشتیبانی',
                  style: TextStyle(fontSize: 26, fontWeight: FontWeight.w900)),
            ),
            // monitoring hero
            FadeSlide(
              child: Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  gradient: active ? Brand.gradientGreen : Brand.gradientNight,
                  borderRadius: BorderRadius.circular(28),
                  boxShadow: [
                    BoxShadow(
                      color: alpha(active ? Brand.ok : Brand.primary, .4),
                      blurRadius: 26,
                      offset: const Offset(0, 10),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: Colors.white24,
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: const Icon(Icons.shield_rounded, color: Colors.white, size: 28),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(active ? 'سفر شما تحت پایش است' : 'پایش لحظه‌ای سفر',
                                  style: const TextStyle(
                                      color: Colors.white, fontWeight: FontWeight.w900, fontSize: 17)),
                              const SizedBox(height: 2),
                              Text(
                                active
                                    ? '${Fa.digits(app.events.length)} رویداد ثبت شد • ${switch (app.phase) {
                                        RidePhase.searching => 'در جست‌وجوی راننده',
                                        RidePhase.arriving => 'راننده در راه',
                                        RidePhase.waiting => 'منتظر سوار شدن',
                                        _ => 'در حال سفر',
                                      }}'
                                    : 'از لحظه سوار شدن تا رسیدن، همه چیز ثبت و رصد می‌شود.',
                                style: const TextStyle(color: Colors.white70, fontSize: 12.5, height: 1.6),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Expanded(
                          child: _glassBtn(
                            active ? 'مشاهده پایش زنده' : 'گزارش آخرین سفر',
                            Icons.sensors_rounded,
                            () {
                              if (!active && app.trips.isEmpty) {
                                toast(context, 'هنوز سفری برای نمایش وجود ندارد', error: true);
                                return;
                              }
                              Navigator.of(context).push(fadeRoute(const LiveMonitorScreen()));
                            },
                          ),
                        ),
                        if (!active) ...[
                          const SizedBox(width: 10),
                          Expanded(
                            child: _glassBtn('درخواست سفر', Icons.near_me_rounded, () => onOpenTab(0)),
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            // SOS
            FadeSlide(
              delayMs: 80,
              child: Pressable(
                onTap: () => sosFlow(context),
                child: Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: alpha(Brand.danger, .12),
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(color: alpha(Brand.danger, app.sosActive ? 1 : .4), width: app.sosActive ? 2 : 1),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 58,
                        height: 58,
                        decoration: BoxDecoration(
                          gradient: Brand.gradientDanger,
                          shape: BoxShape.circle,
                          boxShadow: [BoxShadow(color: alpha(Brand.danger, .5), blurRadius: 18)],
                        ),
                        child: const Icon(Icons.sos_rounded, color: Colors.white, size: 32),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(app.sosActive ? 'SOS فعال است' : 'دکمه کمک اضطراری',
                                style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 16)),
                            const SizedBox(height: 2),
                            Text('موقعیت شما فوری برای اپراتور و مخاطب اضطراری ارسال می‌شود.',
                                style: TextStyle(color: p.sub, fontSize: 12.5, height: 1.6)),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SectionTitle('راه‌های ارتباطی'),
            GridView.count(
              crossAxisCount: 2,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              mainAxisSpacing: 12,
              crossAxisSpacing: 12,
              childAspectRatio: 1.45,
              children: [
                _action(context, Icons.chat_bubble_rounded, Brand.primary, 'چت با پشتیبانی', 'پاسخ در چند دقیقه',
                    () => Navigator.of(context).push(fadeRoute(const SupportChatScreen()))),
                _action(context, Icons.call_rounded, Brand.ok, 'تماس تلفنی', '۰۲۱-۹۱۰۰۰۰۰۰',
                    () => toast(context, 'در نسخه دمو تماس واقعی برقرار نمی‌شود')),
                _action(context, Icons.flag_rounded, Brand.warn, 'گزارش مشکل سفر', 'کرایه، مسیر، رفتار',
                    () => Navigator.of(context).push(fadeRoute(const SupportChatScreen(initialTopic: 'می‌خواهم مشکل سفر اخیرم را گزارش کنم')))),
                _action(context, Icons.luggage_rounded, Brand.cyan, 'وسایل جاافتاده', 'پیگیری با راننده',
                    () => Navigator.of(context).push(fadeRoute(const SupportChatScreen(initialTopic: 'وسیله‌ام در خودرو جا مانده است')))),
              ],
            ),
            const SectionTitle('امکانات ایمنی'),
            GlassCard(
              child: Column(
                children: [
                  _feature(context, Icons.gps_fixed_rounded, Brand.cyan, 'ردیابی GPS لحظه‌ای',
                      'موقعیت و سرعت خودرو در تمام مدت سفر ثبت می‌شود'),
                  _feature(context, Icons.verified_user_rounded, Brand.ok, 'تایید ورود با کد',
                      'سوار شدن به خودروی درست با کد ۴ رقمی تایید می‌شود'),
                  _feature(context, Icons.alt_route_rounded, Brand.warn, 'تشخیص انحراف و توقف',
                      'خروج از مسیر یا توقف غیرعادی فوراً به اپراتور اعلام می‌شود'),
                  _feature(context, Icons.share_location_rounded, Brand.primary, 'اشتراک زنده سفر',
                      'لینک زنده را با خانواده یا دوستان به اشتراک بگذارید'),
                ],
              ),
            ),
            const SectionTitle('نمای اپراتور'),
            GlassCard(
              onTap: () => Navigator.of(context).push(fadeRoute(const OperatorConsoleScreen())),
              child: Row(
                children: [
                  const IconCircle(icon: Icons.monitor_heart_rounded, color: Brand.accent),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('کنسول رصد اپراتور (دمو)', style: TextStyle(fontWeight: FontWeight.w800)),
                        Text('ببینید تیم پشتیبانی چگونه سفرهای فعال را رصد می‌کند',
                            style: TextStyle(fontSize: 12, height: 1.6)),
                      ],
                    ),
                  ),
                  Icon(Icons.chevron_left_rounded, color: p.sub),
                ],
              ),
            ),
            const SectionTitle('سوالات متداول'),
            for (final f in faqs)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: GlassCard(
                  padding: EdgeInsets.zero,
                  radius: 20,
                  child: Theme(
                    data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
                    child: ExpansionTile(
                      tilePadding: const EdgeInsets.symmetric(horizontal: 16),
                      childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                      title: Text(f.$1, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14)),
                      children: [
                        Align(
                          alignment: Alignment.centerRight,
                          child: Text(f.$2, style: TextStyle(color: p.sub, height: 1.8, fontSize: 13)),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _glassBtn(String label, IconData icon, VoidCallback onTap) => Pressable(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 13, horizontal: 8),
          decoration: BoxDecoration(
            color: Colors.white24,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, color: Colors.white, size: 19),
              const SizedBox(width: 6),
              Flexible(
                child: Text(label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 13)),
              ),
            ],
          ),
        ),
      );

  Widget _action(BuildContext context, IconData icon, Color c, String t, String s, VoidCallback onTap) {
    final p = context.p;
    return GlassCard(
      onTap: onTap,
      padding: const EdgeInsets.all(14),
      radius: 22,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          IconCircle(icon: icon, color: c, size: 40),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(t, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14)),
              Text(s, style: TextStyle(color: p.sub, fontSize: 11.5)),
            ],
          ),
        ],
      ),
    );
  }

  Widget _feature(BuildContext context, IconData icon, Color c, String t, String s) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Row(
          children: [
            IconCircle(icon: icon, color: c, size: 42),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(t, style: const TextStyle(fontWeight: FontWeight.w800)),
                  Text(s, style: TextStyle(color: context.p.sub, fontSize: 12, height: 1.6)),
                ],
              ),
            ),
          ],
        ),
      );
}
