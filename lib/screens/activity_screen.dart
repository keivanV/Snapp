import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import '../core/theme.dart';
import '../core/utils.dart';
import '../models/models.dart';
import '../state/app_state.dart';
import '../widgets/common.dart';
import '../widgets/map_helpers.dart';
import 'monitor_screen.dart';
import 'support_chat_screen.dart';

class ActivityScreen extends StatefulWidget {
  const ActivityScreen({super.key});

  @override
  State<ActivityScreen> createState() => _ActivityScreenState();
}

class _ActivityScreenState extends State<ActivityScreen> {
  int _filter = 0; // 0 all, 1 completed, 2 cancelled

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final p = context.p;
    final all = app.trips;
    final done = all.where((t) => t.completed).toList();
    final spent = done.fold<double>(0, (s, t) => s + t.fare);
    final km = done.fold<double>(0, (s, t) => s + t.distanceKm);
    final list = switch (_filter) {
      1 => done,
      2 => all.where((t) => !t.completed).toList(),
      _ => all,
    };

    // group by day label
    final groups = <String, List<Trip>>{};
    for (final t in list) {
      groups.putIfAbsent(Fa.dayLabel(t.date), () => []).add(t);
    }

    return GlowBackground(
      child: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
          children: [
            const Padding(
              padding: EdgeInsets.fromLTRB(4, 6, 4, 14),
              child: Text('تاریخچه سفرها',
                  style: TextStyle(fontSize: 26, fontWeight: FontWeight.w900)),
            ),
            FadeSlide(
              child: Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  gradient: Brand.gradientNight,
                  borderRadius: BorderRadius.circular(28),
                  boxShadow: [BoxShadow(color: alpha(Brand.primary, .35), blurRadius: 26, offset: const Offset(0, 10))],
                ),
                child: Row(
                  children: [
                    _stat('سفر', Fa.digits(done.length), Icons.local_taxi_rounded),
                    _divider(),
                    _stat('مسافت', Fa.km(km).replaceAll(' کیلومتر', ' km'), Icons.route_rounded),
                    _divider(),
                    _stat('هزینه', '${Fa.money(spent / 1000)}هزار', Icons.payments_rounded),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 14),
            FadeSlide(delayMs: 80, child: _WeekChart(trips: done)),
            const SizedBox(height: 16),
            Row(
              children: [
                for (final f in [(0, 'همه'), (1, 'انجام‌شده'), (2, 'لغو‌شده')])
                  Padding(
                    padding: const EdgeInsets.only(left: 8),
                    child: Pressable(
                      onTap: () => setState(() => _filter = f.$1),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
                        decoration: BoxDecoration(
                          gradient: _filter == f.$1 ? Brand.gradient : null,
                          color: _filter == f.$1 ? null : alpha(p.sub, .12),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(f.$2,
                            style: TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 13,
                                color: _filter == f.$1 ? Colors.white : p.text)),
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            if (list.isEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 80),
                child: Column(
                  children: [
                    Icon(Icons.map_outlined, size: 64, color: p.sub),
                    const SizedBox(height: 12),
                    Text('هنوز سفری ثبت نشده است', style: TextStyle(color: p.sub)),
                  ],
                ),
              ),
            for (final e in groups.entries) ...[
              SectionTitle(e.key),
              for (var i = 0; i < e.value.length; i++)
                FadeSlide(
                  delayMs: i * 60,
                  child: Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: _TripCard(trip: e.value[i]),
                  ),
                ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _stat(String label, String value, IconData icon) => Expanded(
        child: Column(
          children: [
            Icon(icon, color: Colors.white70, size: 22),
            const SizedBox(height: 6),
            Text(value,
                style: const TextStyle(
                    color: Colors.white, fontWeight: FontWeight.w900, fontSize: 16)),
            Text(label, style: const TextStyle(color: Colors.white60, fontSize: 12)),
          ],
        ),
      );

  Widget _divider() => Container(width: 1, height: 44, color: Colors.white24);
}

class _WeekChart extends StatelessWidget {
  final List<Trip> trips;
  const _WeekChart({required this.trips});

  @override
  Widget build(BuildContext context) {
    final p = context.p;
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final days = List.generate(7, (i) {
      final d = today.subtract(Duration(days: 6 - i));
      final sum = trips
          .where((t) => t.date.year == d.year && t.date.month == d.month && t.date.day == d.day)
          .fold<double>(0, (s, t) => s + t.fare);
      return (d, sum);
    });
    final maxV = days.fold<double>(1, (m, e) => e.$2 > m ? e.$2 : m);
    final total = days.fold<double>(0, (s, e) => s + e.$2);
    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Text('هزینه ۷ روز اخیر', style: TextStyle(fontWeight: FontWeight.w800)),
              const Spacer(),
              Text(Fa.toman(total), style: TextStyle(color: p.sub, fontSize: 12)),
            ],
          ),
          const SizedBox(height: 14),
          SizedBox(
            height: 132,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                for (final e in days)
                  Expanded(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        if (e.$2 > 0)
                          Text(Fa.money(e.$2 / 1000), style: TextStyle(fontSize: 9, color: p.sub)),
                        const SizedBox(height: 4),
                        TweenAnimationBuilder<double>(
                          tween: Tween(begin: 0, end: e.$2 / maxV),
                          duration: const Duration(milliseconds: 700),
                          curve: Curves.easeOutCubic,
                          builder: (_, v, __) => Container(
                            height: 6 + 72 * v,
                            margin: const EdgeInsets.symmetric(horizontal: 5),
                            decoration: BoxDecoration(
                              gradient: e.$2 > 0 ? Brand.gradient : null,
                              color: e.$2 > 0 ? null : alpha(p.sub, .18),
                              borderRadius: BorderRadius.circular(8),
                            ),
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(Fa.digits(Fa.toJalali(e.$1.year, e.$1.month, e.$1.day)[2]),
                            style: TextStyle(fontSize: 11, color: p.sub)),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _TripCard extends StatelessWidget {
  final Trip trip;
  const _TripCard({required this.trip});

  @override
  Widget build(BuildContext context) {
    final p = context.p;
    final t = trip;
    return GlassCard(
      padding: const EdgeInsets.all(16),
      onTap: () => Navigator.of(context).push(fadeRoute(TripDetailScreen(trip: t))),
      child: Column(
        children: [
          Row(
            children: [
              IconCircle(icon: t.vehicle.icon, color: t.completed ? t.vehicle.color : Brand.danger, size: 46),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(t.to.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 15.5)),
                    const SizedBox(height: 2),
                    Text('${Fa.clock(t.date)} • ${t.vehicle.title}',
                        style: TextStyle(color: p.sub, fontSize: 12.5)),
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(t.completed ? Fa.money(t.fare) : 'لغو شد',
                      style: TextStyle(
                          fontWeight: FontWeight.w900,
                          fontSize: 16,
                          color: t.completed ? null : Brand.danger)),
                  if (t.completed) Text('تومان', style: TextStyle(color: p.sub, fontSize: 10.5)),
                ],
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Column(
                children: [
                  const Icon(Icons.circle, size: 9, color: Brand.accent),
                  Container(width: 2, height: 16, color: alpha(p.sub, .3)),
                  const Icon(Icons.circle, size: 9, color: Brand.danger),
                ],
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(t.from.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 13)),
                    const SizedBox(height: 10),
                    Text(t.to.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 13)),
                  ],
                ),
              ),
              if (t.completed && t.rating > 0)
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.star_rounded, color: Brand.warn, size: 18),
                    Text(Fa.digits(t.rating), style: const TextStyle(fontWeight: FontWeight.w800)),
                  ],
                ),
            ],
          ),
        ],
      ),
    );
  }
}

// ═════════════════ Trip detail ═════════════════
class TripDetailScreen extends StatelessWidget {
  final Trip trip;
  const TripDetailScreen({super.key, required this.trip});

  @override
  Widget build(BuildContext context) {
    final p = context.p;
    final t = trip;
    final d = t.driver;
    final pts = t.route.length > 1 ? t.route : <LatLng>[t.from.pos, t.to.pos];

    return Scaffold(
      appBar: AppBar(title: const Text('جزئیات سفر')),
      body: GlowBackground(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(26),
              child: SizedBox(
                height: 210,
                child: FlutterMap(
                  options: MapOptions(
                    initialCameraFit: CameraFit.bounds(
                      bounds: LatLngBounds.fromPoints(pts),
                      padding: const EdgeInsets.all(34),
                    ),
                    interactionOptions: const InteractionOptions(flags: InteractiveFlag.none),
                  ),
                  children: [
                    baseTiles(p.dark),
                    PolylineLayer(polylines: [
                      Polyline(points: pts, strokeWidth: 10, color: const Color(0x55000000)),
                      Polyline(points: pts, strokeWidth: 5.5, color: Brand.primary),
                    ]),
                    MarkerLayer(markers: [
                      dotMarker(t.from.pos, Brand.accent, size: 18),
                      dotMarker(t.to.pos, Brand.danger, size: 18),
                    ]),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            GlassCard(
              child: Column(
                children: [
                  Row(
                    children: [
                      Text(Fa.dateTime(t.date), style: TextStyle(color: p.sub, fontSize: 12.5)),
                      const Spacer(),
                      Tag(t.completed ? 'انجام شد' : 'لغو شد',
                          color: t.completed ? Brand.ok : Brand.danger),
                    ],
                  ),
                  const SizedBox(height: 14),
                  _place(Icons.circle, Brand.accent, t.from),
                  Padding(
                    padding: const EdgeInsets.only(right: 4),
                    child: Align(
                      alignment: Alignment.centerRight,
                      child: Container(width: 2, height: 20, color: alpha(p.sub, .3)),
                    ),
                  ),
                  _place(Icons.circle, Brand.danger, t.to),
                  if (t.completed) ...[
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        Expanded(child: InfoTile(icon: Icons.route_rounded, label: 'مسافت', value: Fa.km(t.distanceKm), color: Brand.cyan)),
                        const SizedBox(width: 8),
                        Expanded(child: InfoTile(icon: Icons.timer_rounded, label: 'مدت', value: Fa.mins(t.durationMin), color: Brand.warn)),
                        const SizedBox(width: 8),
                        Expanded(child: InfoTile(icon: Icons.alt_route_rounded, label: 'مسیر', value: t.routeLabel, color: Brand.primary)),
                      ],
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 14),
            GlassCard(
              child: Row(
                children: [
                  AvatarCircle(name: d.name, seed: d.name.length, size: 52),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(d.name, style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 15.5)),
                        Text('${d.car} • ${d.color}', style: TextStyle(color: p.sub, fontSize: 12.5)),
                        const SizedBox(height: 4),
                        StarRow(rating: d.rating, size: 14),
                      ],
                    ),
                  ),
                  PlateView(d.plate, scale: .85),
                  Builder(builder: (ctx) {
                    final app = AppScope.of(ctx);
                    final fav = app.favDrivers.contains(d.name);
                    return IconButton(
                      tooltip: 'راننده مورد علاقه',
                      onPressed: () {
                        app.toggleFavDriver(d.name);
                        toast(ctx, fav ? 'از علاقه‌مندی‌ها حذف شد' : '${d.name} به علاقه‌مندی‌ها اضافه شد');
                      },
                      icon: Icon(fav ? Icons.favorite_rounded : Icons.favorite_border_rounded,
                          color: Brand.danger),
                    );
                  }),
                ],
              ),
            ),
            if (t.completed) ...[
              const SizedBox(height: 14),
              GlassCard(
                child: Column(
                  children: [
                    _row('کرایه', Fa.toman(t.fare + t.discount)),
                    if (t.discount > 0) _row('تخفیف', '- ${Fa.toman(t.discount)}', color: Brand.ok),
                    if (t.tip > 0) _row('انعام', Fa.toman(t.tip)),
                    Divider(color: p.border),
                    _row('پرداخت‌شده (${t.pay.title})', Fa.toman(t.fare), bold: true),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              GlassCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Text('امتیاز شما', style: TextStyle(fontWeight: FontWeight.w800)),
                        const Spacer(),
                        if (t.rating > 0) StarRow(rating: t.rating.toDouble(), size: 20),
                      ],
                    ),
                    if (t.rating == 0)
                      Padding(
                        padding: const EdgeInsets.only(top: 6),
                        child: Text('هنوز امتیازی ثبت نکرده‌اید.', style: TextStyle(color: p.sub)),
                      ),
                    if (t.tags.isNotEmpty) ...[
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          for (final g in t.tags)
                            Tag(g, color: t.rating >= 4 ? Brand.ok : Brand.danger),
                        ],
                      ),
                    ],
                    if (t.review.isNotEmpty) ...[
                      const SizedBox(height: 10),
                      Text('«${t.review}»', style: TextStyle(color: p.sub, height: 1.7)),
                    ],
                  ],
                ),
              ),
            ],
            const SizedBox(height: 18),
            SectionTitle('گزارش پایش سفر', trailing: Tag('${Fa.digits(t.events.length)} رویداد', color: Brand.cyan)),
            GlassCard(child: EventTimeline(events: t.events, newestFirst: false)),
            const SizedBox(height: 18),
            Row(
              children: [
                Expanded(
                  child: SoftButton(
                    label: 'گزارش مشکل',
                    icon: Icons.flag_rounded,
                    color: Brand.danger,
                    onTap: () => Navigator.of(context).push(
                      fadeRoute(SupportChatScreen(initialTopic: 'گزارش مشکل سفر به ${t.to.name}')),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: SoftButton(
                    label: 'رسید سفر',
                    icon: Icons.copy_rounded,
                    color: Brand.primary,
                    onTap: () {
                      Clipboard.setData(ClipboardData(
                          text:
                              'سفرو • ${t.from.name} ← ${t.to.name} • ${Fa.toman(t.fare)} • ${Fa.dateTime(t.date)}'));
                      toast(context, 'رسید کپی شد');
                    },
                  ),
                ),
              ],
            ),
            if (t.completed) ...[
              const SizedBox(height: 12),
              GradientButton(
                label: 'تکرار این سفر',
                icon: Icons.replay_rounded,
                onPressed: () async {
                  final app = AppScope.read(context);
                  if (app.hasActiveTrip) {
                    toast(context, 'سفر فعال دارید', error: true);
                    return;
                  }
                  Navigator.of(context).popUntil((r) => r.isFirst);
                  app.tabNotifier.value = 0;
                  await app.setPickup(t.from);
                  await app.setDestination(t.to);
                },
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _place(IconData i, Color c, Place pl) => Row(
        children: [
          Icon(i, size: 11, color: c),
          const SizedBox(width: 12),
          Expanded(
            child: Text(pl.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontWeight: FontWeight.w700)),
          ),
        ],
      );

  Widget _row(String a, String b, {bool bold = false, Color? color}) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 5),
        child: Row(
          children: [
            Text(a, style: TextStyle(fontWeight: bold ? FontWeight.w800 : FontWeight.w500)),
            const Spacer(),
            Text(b,
                style: TextStyle(
                    fontWeight: bold ? FontWeight.w900 : FontWeight.w700,
                    fontSize: bold ? 16 : 14,
                    color: color)),
          ],
        ),
      );
}
