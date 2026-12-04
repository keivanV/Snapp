import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../core/theme.dart';
import '../core/utils.dart';
import '../core/visuals.dart';
import '../models/models.dart';
import '../state/app_state.dart';
import '../widgets/common.dart';
import '../widgets/dialogs.dart';
import 'login_screen.dart';
import 'club_screen.dart';
import 'extras_screens.dart';
import 'schedule_screen.dart';
import 'place_search_screen.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  (String, Color, IconData) _level(int trips) {
    if (trips >= 10) return ('طلایی', const Color(0xFFFFB020), Icons.workspace_premium_rounded);
    if (trips >= 3) return ('نقره‌ای', const Color(0xFF9AA3C7), Icons.military_tech_rounded);
    return ('برنزی', const Color(0xFFCD7F32), Icons.emoji_events_rounded);
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final p = context.p;
    final pr = app.profile;
    final done = app.trips.where((t) => t.completed).toList();
    final rated = done.where((t) => t.rating > 0).toList();
    final avg = rated.isEmpty ? 0.0 : rated.fold<int>(0, (s, t) => s + t.rating) / rated.length;
    final lvl = _level(done.length);

    return GlowBackground(
      child: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
          children: [
            const Padding(
              padding: EdgeInsets.fromLTRB(4, 6, 4, 14),
              child: Text('پروفایل', style: TextStyle(fontSize: 26, fontWeight: FontWeight.w900)),
            ),
            FadeSlide(
              child: GlassCard(
                padding: const EdgeInsets.all(20),
                child: Column(
                  children: [
                    Row(
                      children: [
                        Pressable(
                          onTap: () {
                            pr.avatar = (pr.avatar + 1) % avatarGradients.length;
                            app.touch();
                          },
                          child: Stack(
                            children: [
                              AvatarCircle(name: pr.name, seed: pr.avatar, size: 72),
                              Positioned(
                                bottom: 0,
                                left: 0,
                                child: Container(
                                  padding: const EdgeInsets.all(4),
                                  decoration: BoxDecoration(
                                    color: p.surface,
                                    shape: BoxShape.circle,
                                    border: Border.all(color: p.border),
                                  ),
                                  child: const Icon(Icons.palette_rounded, size: 14, color: Brand.primary),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(pr.name,
                                  style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900)),
                              const SizedBox(height: 2),
                              Text(Fa.digits(pr.phone), style: TextStyle(color: p.sub)),
                              const SizedBox(height: 8),
                              Tag('سطح ${lvl.$1}', color: lvl.$2, icon: lvl.$3),
                            ],
                          ),
                        ),
                        IconButton(
                          onPressed: () => _editName(context, app),
                          icon: const Icon(Icons.edit_rounded),
                        ),
                      ],
                    ),
                    const SizedBox(height: 18),
                    Row(
                      children: [
                        Expanded(child: InfoTile(icon: Icons.local_taxi_rounded, label: 'سفر', value: Fa.digits(done.length), color: Brand.primary)),
                        const SizedBox(width: 8),
                        Expanded(
                            child: InfoTile(
                                icon: Icons.star_rounded,
                                label: 'میانگین امتیاز شما',
                                value: avg == 0 ? '—' : Fa.digits(avg.toStringAsFixed(1).replaceAll('.', '٫')),
                                color: Brand.warn)),
                        const SizedBox(width: 8),
                        Expanded(child: InfoTile(icon: Icons.account_balance_wallet_rounded, label: 'اعتبار (هزار ت)', value: Fa.money(app.wallet / 1000), color: Brand.accent)),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 14),
            FadeSlide(
              delayMs: 80,
              child: GlassCard(
                onTap: () => Navigator.of(context).push(fadeRoute(const ReferralScreen())),
                gradient: Brand.gradientWarm,
                child: const Row(
                  children: [
                    Icon(Icons.card_giftcard_rounded, color: Colors.white, size: 36),
                    SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('دعوت از دوستان', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 16)),
                          Text('هر دعوت ۲۰ هزار تومان هدیه', style: TextStyle(color: Colors.white70, fontSize: 12.5)),
                        ],
                      ),
                    ),
                    Icon(Icons.chevron_left_rounded, color: Colors.white),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 10),
            FadeSlide(
              delayMs: 120,
              child: Row(
                children: [
                  Expanded(
                    child: GlassCard(
                      onTap: () => Navigator.of(context).push(fadeRoute(const ClubScreen())),
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Icon(Icons.workspace_premium_rounded, color: Brand.warn, size: 30),
                          const SizedBox(height: 8),
                          const Text('باشگاه سفرو', style: TextStyle(fontWeight: FontWeight.w900)),
                          Text('${Fa.digits(app.clubPoints)} امتیاز',
                              style: TextStyle(color: context.p.sub, fontSize: 12.5)),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: GlassCard(
                      onTap: () => Navigator.of(context).push(fadeRoute(const ScheduleScreen())),
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Icon(Icons.event_available_rounded, color: Brand.primary, size: 30),
                          const SizedBox(height: 8),
                          const Text('سفرهای رزرو شده', style: TextStyle(fontWeight: FontWeight.w900)),
                          Text('${Fa.digits(app.scheduled.length)} رزرو',
                              style: TextStyle(color: context.p.sub, fontSize: 12.5)),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SectionTitle('دستاوردها'),
            _achievements(context, app),
            if (app.favDrivers.isNotEmpty) ...[
              const SectionTitle('رانندگان مورد علاقه'),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final n in app.favDrivers) Tag(n, color: Brand.danger, icon: Icons.favorite_rounded),
                ],
              ),
            ],
            const SectionTitle('مکان‌های من'),
            _tile(context, Icons.home_rounded, Brand.primary, 'خانه', pr.home?.name ?? 'افزودن آدرس خانه',
                () => _setPlace(context, app, PlaceTarget.home)),
            const SizedBox(height: 10),
            _tile(context, Icons.work_rounded, Brand.cyan, 'محل کار', pr.work?.name ?? 'افزودن آدرس محل کار',
                () => _setPlace(context, app, PlaceTarget.work)),
            const SectionTitle('ایمنی'),
            _tile(
              context,
              Icons.contact_phone_rounded,
              Brand.danger,
              'مخاطب اضطراری',
              pr.emergencyName.isEmpty ? 'افزودن مخاطب' : '${pr.emergencyName} • ${Fa.digits(pr.emergencyPhone)}',
              () => _editEmergency(context, app),
            ),
            const SizedBox(height: 10),
            GlassCard(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              child: _switch(context, Icons.share_location_rounded, 'اشتراک خودکار سفر با مخاطب اضطراری',
                  pr.shareAuto, (v) {
                pr.shareAuto = v;
                app.touch();
              }),
            ),
            const SectionTitle('تنظیمات'),
            GlassCard(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              child: Column(
                children: [
                  _switch(context, Icons.dark_mode_rounded, 'حالت تاریک', app.darkMode, app.setDark),
                  Divider(height: 1, color: p.border),
                  _switch(context, Icons.notifications_active_rounded, 'اعلان‌ها', pr.notifications, (v) {
                    pr.notifications = v;
                    app.touch();
                  }),
                  Divider(height: 1, color: p.border),
                  _switch(context, Icons.volume_up_rounded, 'صدای برنامه', pr.sound, (v) {
                    pr.sound = v;
                    app.touch();
                  }),
                ],
              ),
            ),
            const SectionTitle('درباره ما'),
            GlassCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          gradient: Brand.gradient,
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: const Icon(Icons.near_me_rounded, color: Colors.white),
                      ),
                      const SizedBox(width: 12),
                      const Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('سفرو — نسخه دمو ۱.۰.۰',
                                style: TextStyle(fontWeight: FontWeight.w900)),
                            Text('اپلیکیشن درخواست خودرو و موتور', style: TextStyle(fontSize: 12)),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Text(
                    'برای ارتباط با توسعه‌دهنده، همکاری یا ارسال پیشنهاد و گزارش مشکل از راه‌های زیر پیام بدهید.',
                    style: TextStyle(color: p.sub, fontSize: 12.5, height: 1.8),
                  ),
                  const SizedBox(height: 14),
                  _contact(context, Icons.language_rounded, Brand.primary, 'وب‌سایت',
                      'keivanvafaee.ir', 'https://keivanvafaee.ir'),
                  const SizedBox(height: 10),
                  _contact(context, Icons.send_rounded, const Color(0xFF229ED9), 'تلگرام',
                      '@keyvan767', 'https://t.me/keyvan767'),
                  const SizedBox(height: 10),
                  _contact(context, Icons.call_rounded, Brand.ok, 'شماره تماس',
                      '09120212280', 'tel:09120212280'),
                  const SizedBox(height: 14),
                  Text(
                    'نقشه: © OpenStreetMap contributors\nمسیریابی: OSRM • جست‌وجو: Nominatim\nترافیک و راننده‌ها در این نسخه شبیه‌سازی شده‌اند.',
                    style: TextStyle(color: p.sub, fontSize: 11.5, height: 1.8),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            SoftButton(
              label: 'خروج از حساب',
              icon: Icons.logout_rounded,
              color: Brand.danger,
              onTap: () async {
                final ok = await confirmDialog(
                  context,
                  title: 'خروج از حساب؟',
                  message: 'اطلاعات شما روی این دستگاه باقی می‌ماند و با ورود دوباره در دسترس است.',
                  confirm: 'خروج',
                  danger: true,
                );
                if (ok && context.mounted) {
                  app.logout();
                  Navigator.of(context).pushAndRemoveUntil(fadeRoute(const LoginScreen()), (r) => false);
                }
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _achievements(BuildContext context, AppState app) {
    final p = context.p;
    final done = app.trips.where((t) => t.completed).toList();
    final km = done.fold<double>(0, (s, t) => s + t.distanceKm);
    final items = <(String, IconData, Color, bool)>[
      ('اولین سفر', Icons.flag_rounded, Brand.ok, done.isNotEmpty),
      ('۵ سفر', Icons.local_taxi_rounded, Brand.cyan, done.length >= 5),
      ('۱۰ سفر', Icons.workspace_premium_rounded, Brand.warn, done.length >= 10),
      ('سوار موتور', Icons.two_wheeler_rounded, const Color(0xFFFF8A3D), done.any((t) => t.vehicle == VehicleType.bike)),
      ('سفر ویژه', Icons.diamond_rounded, Brand.primary, done.any((t) => t.vehicle == VehicleType.premium)),
      ('منتقد خوب', Icons.rate_review_rounded, Brand.accent, done.where((t) => t.rating > 0).length >= 3),
      ('۳۰ کیلومتر', Icons.route_rounded, Brand.danger, km >= 30),
    ];
    final got = items.where((e) => e.$4).length;
    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('${Fa.digits(got)} از ${Fa.digits(items.length)} دستاورد', style: TextStyle(color: p.sub, fontSize: 12.5)),
          const SizedBox(height: 12),
          Wrap(
            spacing: 10,
            runSpacing: 14,
            children: [
              for (final it in items)
                SizedBox(
                  width: 74,
                  child: Column(
                    children: [
                      Opacity(opacity: it.$4 ? 1 : .3, child: IconCircle(icon: it.$2, color: it.$3, size: 52)),
                      const SizedBox(height: 6),
                      Text(it.$1,
                          textAlign: TextAlign.center,
                          style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: it.$4 ? p.text : p.sub)),
                    ],
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _tile(BuildContext context, IconData icon, Color c, String title, String sub, VoidCallback onTap) {
    final p = context.p;
    return GlassCard(
      onTap: onTap,
      padding: const EdgeInsets.all(14),
      child: Row(
        children: [
          IconCircle(icon: icon, color: c),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: const TextStyle(fontWeight: FontWeight.w800)),
                Text(sub, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color: p.sub, fontSize: 12.5)),
              ],
            ),
          ),
          Icon(Icons.chevron_left_rounded, color: p.sub),
        ],
      ),
    );
  }

  Widget _switch(BuildContext context, IconData icon, String label, bool v, ValueChanged<bool> onChanged) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Icon(icon, color: Brand.primary, size: 22),
          const SizedBox(width: 12),
          Expanded(child: Text(label, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14))),
          Switch(value: v, onChanged: onChanged),
        ],
      ),
    );
  }

  Widget _contact(BuildContext context, IconData icon, Color c, String label, String value, String url) {
    final p = context.p;
    return Pressable(
      onTap: () => _open(context, url),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
        decoration: BoxDecoration(
          color: context.p.fill,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: alpha(c, .14),
              ),
              child: Icon(icon, color: c, size: 20),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(label, style: TextStyle(color: p.sub, fontSize: 11.5, fontWeight: FontWeight.w600)),
                  const SizedBox(height: 2),
                  Directionality(
                    textDirection: TextDirection.ltr,
                    child: Text(value,
                        style: TextStyle(color: p.text, fontWeight: FontWeight.w900, fontSize: 15)),
                  ),
                ],
              ),
            ),
            Icon(Icons.arrow_back_ios_new_rounded, size: 15, color: c),
          ],
        ),
      ),
    );
  }

  Future<void> _open(BuildContext context, String url) async {
    try {
      final ok = await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
      if (!ok && context.mounted) toast(context, 'باز کردن لینک ممکن نشد', error: true);
    } catch (_) {
      if (context.mounted) toast(context, 'باز کردن لینک ممکن نشد', error: true);
    }
  }

  Future<void> _setPlace(BuildContext context, AppState app, PlaceTarget t) async {
    final res = await Navigator.of(context).push<Place>(fadeRoute(PlaceSearchScreen(target: t)));
    if (res == null) return;
    if (t == PlaceTarget.home) {
      app.profile.home = res;
    } else {
      app.profile.work = res;
    }
    app.touch();
  }

  void _editName(BuildContext context, AppState app) {
    final c = TextEditingController(text: app.profile.name);
    showDialog(
      context: context,
      builder: (ctx) => Dialog(
        child: Padding(
          padding: const EdgeInsets.all(22),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('ویرایش نام', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 18)),
              const SizedBox(height: 14),
              TextField(controller: c, autofocus: true),
              const SizedBox(height: 16),
              GradientButton(
                label: 'ذخیره',
                height: 48,
                onPressed: () {
                  if (c.text.trim().isNotEmpty) {
                    app.profile.name = c.text.trim();
                    app.touch();
                  }
                  Navigator.of(ctx).pop();
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _editEmergency(BuildContext context, AppState app) {
    final n = TextEditingController(text: app.profile.emergencyName);
    final ph = TextEditingController(text: app.profile.emergencyPhone);
    showDialog(
      context: context,
      builder: (ctx) => Dialog(
        child: Padding(
          padding: const EdgeInsets.all(22),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const IconCircle(icon: Icons.contact_phone_rounded, color: Brand.danger, size: 56),
              const SizedBox(height: 12),
              const Text('مخاطب اضطراری', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 18)),
              const SizedBox(height: 6),
              Text('در صورت فعال شدن SOS یا اشتراک سفر، به این شخص اطلاع داده می‌شود.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: ctx.p.sub, fontSize: 12.5, height: 1.7)),
              const SizedBox(height: 14),
              TextField(controller: n, decoration: const InputDecoration(hintText: 'نام مخاطب')),
              const SizedBox(height: 10),
              TextField(
                controller: ph,
                keyboardType: TextInputType.phone,
                textDirection: TextDirection.ltr,
                decoration: const InputDecoration(hintText: '09xxxxxxxxx'),
              ),
              const SizedBox(height: 16),
              GradientButton(
                label: 'ذخیره',
                height: 48,
                onPressed: () {
                  app.profile.emergencyName = n.text.trim();
                  app.profile.emergencyPhone = Fa.toEn(ph.text.trim());
                  app.touch();
                  Navigator.of(ctx).pop();
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}
