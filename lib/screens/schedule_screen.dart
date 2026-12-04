import 'package:flutter/material.dart';
import '../core/theme.dart';
import '../core/utils.dart';
import '../models/models.dart';
import '../state/app_state.dart';
import '../widgets/common.dart';

/// Bottom sheet to book the ride that is being planned for a later time.
Future<void> showScheduleSheet(BuildContext context) async {
  final app = AppScope.read(context);
  if (app.route == null || app.dest == null) {
    toast(context, 'ابتدا مقصد را مشخص کنید', error: true);
    return;
  }
  var day = 0;
  var time = TimeOfDay.fromDateTime(DateTime.now().add(const Duration(minutes: 45)));
  const days = ['امروز', 'فردا', 'پس‌فردا'];

  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setS) {
        final p = ctx.p;
        final v = app.vehicle;
        final q = app.quote(v);
        DateTime when() {
          final n = DateTime.now().add(Duration(days: day));
          return DateTime(n.year, n.month, n.day, time.hour, time.minute);
        }

        return Container(
          margin: const EdgeInsets.all(12),
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(color: p.surface, borderRadius: BorderRadius.circular(30)),
          child: SafeArea(
            top: false,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const IconCircle(icon: Icons.event_available_rounded, color: Brand.primary),
                    const SizedBox(width: 12),
                    const Expanded(
                      child: Text('رزرو سفر برای بعد',
                          style: TextStyle(fontWeight: FontWeight.w900, fontSize: 18)),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text('${app.pickup?.name ?? ''}  ←  ${app.dest?.name ?? ''}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(color: p.sub, fontSize: 13)),
                const SizedBox(height: 16),
                Row(
                  children: [
                    for (var i = 0; i < days.length; i++) ...[
                      Expanded(
                        child: Pressable(
                          onTap: () => setS(() => day = i),
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 220),
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            decoration: BoxDecoration(
                              gradient: day == i ? Brand.gradient : null,
                              color: day == i ? null : alpha(p.sub, .1),
                              borderRadius: BorderRadius.circular(16),
                            ),
                            child: Column(
                              children: [
                                Text(days[i],
                                    style: TextStyle(
                                        fontWeight: FontWeight.w900,
                                        color: day == i ? Colors.white : p.text)),
                                const SizedBox(height: 2),
                                Text(Fa.shortDate(DateTime.now().add(Duration(days: i))),
                                    style: TextStyle(
                                        fontSize: 11.5,
                                        color: day == i ? Colors.white70 : p.sub)),
                              ],
                            ),
                          ),
                        ),
                      ),
                      if (i != days.length - 1) const SizedBox(width: 8),
                    ],
                  ],
                ),
                const SizedBox(height: 12),
                Pressable(
                  onTap: () async {
                    final t = await showTimePicker(context: ctx, initialTime: time);
                    if (t != null) setS(() => time = t);
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                    decoration: BoxDecoration(
                      color: alpha(p.sub, .1),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.schedule_rounded, color: Brand.primary),
                        const SizedBox(width: 10),
                        const Text('ساعت حرکت', style: TextStyle(fontWeight: FontWeight.w700)),
                        const Spacer(),
                        Text(Fa.clock(when()),
                            style: const TextStyle(
                                fontWeight: FontWeight.w900, fontSize: 18, color: Brand.primary)),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Icon(v.icon, color: v.color, size: 20),
                    const SizedBox(width: 8),
                    Text(v.title, style: const TextStyle(fontWeight: FontWeight.w800)),
                    const Spacer(),
                    Text('حدود ${Fa.toman(q.total)}',
                        style: const TextStyle(fontWeight: FontWeight.w900)),
                  ],
                ),
                const SizedBox(height: 6),
                Text('راننده ۱۵ دقیقه قبل از زمان حرکت برای شما اعلام می‌شود و قیمت نهایی هنگام شروع سفر ثابت می‌شود.',
                    style: TextStyle(color: p.sub, fontSize: 12, height: 1.7)),
                const SizedBox(height: 14),
                GradientButton(
                  label: 'ثبت رزرو',
                  icon: Icons.check_circle_rounded,
                  onPressed: () {
                    final err = app.scheduleCurrentRide(when());
                    if (err != null) {
                      toast(ctx, err, error: true);
                      return;
                    }
                    Navigator.of(ctx).pop();
                    toast(context, 'سفر شما رزرو شد ✅');
                  },
                ),
              ],
            ),
          ),
        );
      },
    ),
  );
}

/// List of booked rides.
class ScheduleScreen extends StatelessWidget {
  const ScheduleScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final p = context.p;
    return Scaffold(
      appBar: AppBar(title: const Text('سفرهای رزرو شده')),
      body: GlowBackground(
        child: app.scheduled.isEmpty
            ? Center(
                child: Padding(
                  padding: const EdgeInsets.all(32),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.event_busy_rounded, size: 64, color: alpha(p.sub, .6)),
                      const SizedBox(height: 12),
                      const Text('رزروی ندارید',
                          style: TextStyle(fontWeight: FontWeight.w900, fontSize: 18)),
                      const SizedBox(height: 6),
                      Text(
                        'هنگام انتخاب مقصد، گزینه‌ی «رزرو برای بعد» را بزنید تا سفرتان در زمان دلخواه آماده شود.',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: p.sub, height: 1.7),
                      ),
                    ],
                  ),
                ),
              )
            : ListView(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
                children: [
                  for (var i = 0; i < app.scheduled.length; i++)
                    FadeSlide(
                      delayMs: i * 60,
                      child: Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: _card(context, app, app.scheduled[i]),
                      ),
                    ),
                ],
              ),
      ),
    );
  }

  Widget _card(BuildContext context, AppState app, ScheduledRide s) {
    final p = context.p;
    final overdue = s.when.isBefore(DateTime.now());
    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              IconCircle(icon: s.vehicle.icon, color: s.vehicle.color),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(s.to.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 16)),
                    Text('از ${s.from.name}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(color: p.sub, fontSize: 12.5)),
                  ],
                ),
              ),
              Tag(overdue ? 'زمان رسیده' : 'رزرو شده',
                  color: overdue ? Brand.warn : Brand.ok,
                  icon: overdue ? Icons.notifications_active_rounded : Icons.event_available_rounded),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Icon(Icons.schedule_rounded, size: 18, color: p.sub),
              const SizedBox(width: 6),
              Text('${Fa.dayLabel(s.when)} ${Fa.clock(s.when)}',
                  style: const TextStyle(fontWeight: FontWeight.w800)),
              const Spacer(),
              Text('حدود ${Fa.toman(s.fare)}',
                  style: TextStyle(color: p.sub, fontWeight: FontWeight.w700)),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () => app.cancelScheduled(s.id),
                  child: const Text('لغو رزرو'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: FilledButton.icon(
                  onPressed: app.canSwitchMode
                      ? () async {
                          Navigator.of(context).pop();
                          await app.startScheduled(s.id);
                        }
                      : null,
                  icon: const Icon(Icons.play_arrow_rounded),
                  label: const Text('شروع الان'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
