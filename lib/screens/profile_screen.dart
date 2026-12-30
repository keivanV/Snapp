import 'package:flutter/material.dart';
import '../core/theme.dart';
import '../core/utils.dart';
import '../state/app_state.dart';
import '../widgets/common.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  (String, Color, IconData) _level(int trips) {
    if (trips >= 10) return ('طلایی', const Color(0xFFF59E0B), Icons.workspace_premium_rounded);
    if (trips >= 3) return ('نقره‌ای', const Color(0xFF94A3B8), Icons.military_tech_rounded);
    return ('برنزی', const Color(0xFFD97706), Icons.emoji_events_rounded);
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final p = context.p;
    final pr = app.profile;
    final done = app.trips.where((t) => t.completed).toList();
    final rated = done.where((t) => t.rating > 0).toList();
    final avg = rated.isEmpty ? 4.7 : rated.fold<int>(0, (s, t) => s + t.rating) / rated.length;
    final lvl = _level(done.length);
    final tripCount = done.length;

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 110),
          children: [
            Row(
              children: [
                IconButton(
                  onPressed: () {},
                  icon: const Icon(Icons.settings_outlined, size: 22),
                  style: IconButton.styleFrom(
                    backgroundColor: Colors.white,
                    foregroundColor: p.text,
                    side: const BorderSide(color: Color(0xFFE2E8F0)),
                  ),
                ),
                const Expanded(
                  child: Text(
                    'حساب من',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900),
                  ),
                ),
                IconButton(
                  onPressed: () {},
                  icon: const Icon(Icons.notifications_outlined, size: 22),
                  style: IconButton.styleFrom(
                    backgroundColor: Colors.white,
                    foregroundColor: p.text,
                    side: const BorderSide(color: Color(0xFFE2E8F0)),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // Hero
            Container(
              padding: const EdgeInsets.fromLTRB(18, 20, 18, 18),
              decoration: BoxDecoration(
                gradient: Brand.gradient,
                borderRadius: BorderRadius.circular(24),
                boxShadow: [
                  BoxShadow(
                    color: alpha(Brand.primary, .35),
                    blurRadius: 24,
                    offset: const Offset(0, 12),
                  ),
                ],
              ),
              child: Column(
                children: [
                  Row(
                    children: [
                      Container(
                        width: 70,
                        height: 70,
                        decoration: BoxDecoration(
                          color: alpha(Colors.white, .2),
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.white, width: 2.5),
                        ),
                        child: const Icon(Icons.person_rounded, color: Colors.white, size: 36),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              pr.name,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 20,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              Fa.digits(pr.phone),
                              style: TextStyle(
                                color: alpha(Colors.white, .9),
                                fontSize: 13.5,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                              decoration: BoxDecoration(
                                color: alpha(Colors.white, .18),
                                borderRadius: BorderRadius.circular(20),
                                border: Border.all(color: alpha(Colors.white, .3)),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(Icons.workspace_premium_rounded, color: Colors.white, size: 15),
                                  const SizedBox(width: 5),
                                  Text(
                                    'سطح ${lvl.$1}',
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.w800,
                                      fontSize: 12.5,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 14),
                    decoration: BoxDecoration(
                      color: alpha(Colors.white, .15),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: alpha(Colors.white, .22)),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 42,
                          height: 42,
                          decoration: BoxDecoration(
                            color: alpha(Colors.white, .2),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Icon(Icons.route_rounded, color: Colors.white, size: 22),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'تعداد سفرهای شما',
                                style: TextStyle(
                                  color: alpha(Colors.white, .88),
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                '${Fa.digits(tripCount)} سفر تکمیل‌شده',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 17,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            Fa.digits(tripCount),
                            style: const TextStyle(
                              color: Brand.primaryDeep,
                              fontWeight: FontWeight.w900,
                              fontSize: 17,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),

            Row(
              children: [
                Expanded(child: _statCard(Icons.luggage_rounded, 'سفرها', Fa.digits(tripCount), Brand.primary)),
                const SizedBox(width: 10),
                Expanded(child: _statCard(Icons.star_rounded, 'امتیاز', avg.toStringAsFixed(1), Brand.gold)),
                const SizedBox(width: 10),
                Expanded(
                  child: _statCard(
                    Icons.account_balance_wallet_rounded,
                    'کیف پول',
                    '${Fa.digits((app.wallet / 1000).round())}ه',
                    Brand.violet,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),

            GlassCard(
              radius: 20,
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
              child: Column(
                children: [
                  Row(
                    children: [
                      _iconBox(Icons.bookmark_rounded, Brand.primary),
                      const SizedBox(width: 10),
                      const Expanded(
                        child: Text('مکان‌های ذخیره‌شده',
                            style: TextStyle(fontWeight: FontWeight.w900, fontSize: 15.5)),
                      ),
                      Icon(Icons.chevron_left_rounded, color: p.sub),
                    ],
                  ),
                  const SizedBox(height: 6),
                  _placeRow(Icons.home_rounded, 'خانه', Brand.primary),
                  Divider(height: 1, color: p.border),
                  _placeRow(Icons.work_rounded, 'محل کار', Brand.cyan),
                ],
              ),
            ),
            const SizedBox(height: 12),

            GlassCard(
              radius: 20,
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      _iconBox(Icons.card_giftcard_rounded, Brand.gold),
                      const SizedBox(width: 10),
                      const Text('دعوت از دوستان',
                          style: TextStyle(fontWeight: FontWeight.w900, fontSize: 15.5)),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'کد دعوت را با دوستان به اشتراک بگذارید و اعتبار هدیه بگیرید.',
                    style: TextStyle(color: p.sub, fontSize: 13, height: 1.4),
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
                          decoration: BoxDecoration(
                            color: p.fill,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: p.border),
                          ),
                          child: const Text(
                            'SAFARO-7K2M',
                            style: TextStyle(fontWeight: FontWeight.w800, letterSpacing: 1.2, fontSize: 14),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      FilledButton.icon(
                        onPressed: () {},
                        icon: const Icon(Icons.copy_rounded, size: 18, color: Colors.white),
                        label: const Text('کپی',
                            style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800)),
                        style: FilledButton.styleFrom(
                          backgroundColor: Brand.primary,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),

            GlassCard(
              radius: 20,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              child: Column(
                children: [
                  _toggleRow(Icons.notifications_outlined, 'اعلان‌ها', true, p),
                  Divider(height: 1, color: p.border),
                  _toggleRow(Icons.volume_up_outlined, 'صدای اعلان', true, p),
                ],
              ),
            ),
            const SizedBox(height: 12),
            GlassCard(
              radius: 20,
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: Brand.primarySoft,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(Icons.code_rounded, color: Brand.primary, size: 24),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('سازنده اپلیکیشن',
                            style: TextStyle(fontWeight: FontWeight.w900, fontSize: 14.5)),
                        const SizedBox(height: 4),
                        Text(
                          Fa.digits('09120212280'),
                          style: TextStyle(
                            color: p.sub,
                            fontWeight: FontWeight.w700,
                            fontSize: 14,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _iconBox(IconData icon, Color color) {
    return Container(
      width: 36,
      height: 36,
      decoration: BoxDecoration(
        color: alpha(color, .12),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Icon(icon, color: color, size: 20),
    );
  }

  Widget _statCard(IconData icon, String label, String value, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFE2E8F0)),
        boxShadow: const [
          BoxShadow(color: Color(0x08000000), blurRadius: 16, offset: Offset(0, 6)),
        ],
      ),
      child: Column(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: alpha(color, .12),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: color, size: 22),
          ),
          const SizedBox(height: 10),
          Text(value, style: TextStyle(fontWeight: FontWeight.w900, fontSize: 17, color: color)),
          const SizedBox(height: 2),
          Text(label,
              style: const TextStyle(fontSize: 12, color: Color(0xFF64748B), fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }

  Widget _placeRow(IconData icon, String title, Color color) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Row(
        children: [
          _iconBox(icon, color),
          const SizedBox(width: 12),
          Text(title, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14.5)),
          const Spacer(),
          const Icon(Icons.location_on_outlined, color: Color(0xFF94A3B8), size: 20),
        ],
      ),
    );
  }

  Widget _toggleRow(IconData icon, String title, bool value, Palette p) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          _iconBox(icon, Brand.primary),
          const SizedBox(width: 12),
          Expanded(
            child: Text(title, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14.5)),
          ),
          Switch.adaptive(
            value: value,
            onChanged: (_) {},
            activeColor: Brand.primary,
            activeTrackColor: alpha(Brand.primary, .35),
          ),
        ],
      ),
    );
  }
}
