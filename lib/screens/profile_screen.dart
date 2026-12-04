import 'package:flutter/material.dart';
import '../core/theme.dart';
import '../core/utils.dart';
import '../state/app_state.dart';
import '../widgets/common.dart';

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
    final avg = rated.isEmpty ? 4.7 : rated.fold<int>(0, (s, t) => s + t.rating) / rated.length;
    final lvl = _level(done.length);

    return Scaffold(
      backgroundColor: const Color(0xFFF6F8F7),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(18, 12, 18, 110),
          children: [
            // Header
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Icon(Icons.notifications_outlined, size: 26),
                const Text('حساب من', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
                const Icon(Icons.settings_outlined, size: 26),
              ],
            ),
            const SizedBox(height: 20),
            // User info
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(pr.name, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900)),
                      const SizedBox(height: 4),
                      Text(Fa.digits(pr.phone), style: TextStyle(color: p.sub, fontSize: 14)),
                      const SizedBox(height: 10),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFFF8E1),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: const Color(0xFFFFD54F)),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(lvl.$3, color: lvl.$2, size: 16),
                            const SizedBox(width: 6),
                            Text(lvl.$1, style: TextStyle(color: lvl.$2, fontWeight: FontWeight.w700, fontSize: 13)),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  width: 80,
                  height: 80,
                  decoration: BoxDecoration(
                    color: Brand.primarySoft,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.person_outline_rounded, color: Brand.primary, size: 40),
                ),
              ],
            ),
            const SizedBox(height: 24),
            // Stats
            GlassCard(
              radius: 20,
              padding: const EdgeInsets.symmetric(vertical: 16),
              child: Row(
                children: [
                  Expanded(child: _stat(Icons.luggage_outlined, 'سفرها', Fa.digits(done.length))),
                  Container(width: 1, height: 40, color: p.border),
                  Expanded(child: _stat(Icons.star_outline_rounded, 'امتیاز', avg.toStringAsFixed(1))),
                  Container(width: 1, height: 40, color: p.border),
                  Expanded(child: _stat(Icons.account_balance_wallet_outlined, 'کیف پول', '${(app.wallet / 1000).toStringAsFixed(0)} هزار')),
                ],
              ),
            ),
            const SizedBox(height: 16),
            // Saved places
            GlassCard(
              radius: 20,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.bookmark_border_rounded, color: Brand.primary, size: 20),
                      const SizedBox(width: 8),
                      const Text('مکان‌های ذخیره‌شده', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
                      const Spacer(),
                      const Icon(Icons.chevron_right_rounded),
                    ],
                  ),
                  const SizedBox(height: 12),
                  _placeRow(Icons.home_rounded, 'خانه'),
                  const Divider(height: 1),
                  _placeRow(Icons.work_rounded, 'محل کار'),
                ],
              ),
            ),
            const SizedBox(height: 16),
            // Invite
            GlassCard(
              radius: 20,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('دعوت از دوستان', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
                  const SizedBox(height: 8),
                  Text('کد دعوت خود را با دوستانتان به اشتراک بگذارید و هدیه بگیرید.', style: TextStyle(color: p.sub, fontSize: 13)),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                          decoration: BoxDecoration(
                            border: Border.all(color: p.border),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Text('SAFARO-7K2M', style: TextStyle(fontWeight: FontWeight.w700, letterSpacing: 1)),
                        ),
                      ),
                      const SizedBox(width: 10),
                      FilledButton.icon(
                        onPressed: () {},
                        icon: const Icon(Icons.copy_rounded, size: 18),
                        label: const Text('کپی'),
                        style: FilledButton.styleFrom(backgroundColor: Brand.primary),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            // Notifications
            GlassCard(
              radius: 20,
              child: Column(
                children: [
                  Row(
                    children: [
                      const Icon(Icons.notifications_outlined, color: Brand.primary),
                      const SizedBox(width: 12),
                      const Expanded(child: Text('اعلان‌ها', style: TextStyle(fontWeight: FontWeight.w800))),
                      Switch(value: true, onChanged: (_) {}, activeColor: Brand.primary),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      const Icon(Icons.volume_up_outlined, color: Brand.primary),
                      const SizedBox(width: 12),
                      const Expanded(child: Text('صدای اعلان', style: TextStyle(fontWeight: FontWeight.w800))),
                      Switch(value: true, onChanged: (_) {}, activeColor: Brand.primary),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _stat(IconData icon, String label, String value) {
    return Column(
      children: [
        Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(color: Brand.primarySoft, shape: BoxShape.circle),
          child: Icon(icon, color: Brand.primary, size: 22),
        ),
        const SizedBox(height: 8),
        Text(label, style: const TextStyle(fontSize: 12, color: Colors.grey)),
        const SizedBox(height: 2),
        Text(value, style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 16, color: Brand.primary)),
      ],
    );
  }

  Widget _placeRow(IconData icon, String title) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(color: Brand.primarySoft, borderRadius: BorderRadius.circular(10)),
            child: Icon(icon, color: Brand.primary, size: 20),
          ),
          const SizedBox(width: 12),
          Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
          const Spacer(),
          const Icon(Icons.location_on_outlined, color: Colors.grey, size: 20),
        ],
      ),
    );
  }
}
