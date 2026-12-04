import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import '../core/theme.dart';
import '../core/utils.dart';
import '../core/visuals.dart';
import '../models/models.dart';
import '../state/app_state.dart';
import '../widgets/common.dart';
import '../widgets/dialogs.dart';
import '../widgets/map_helpers.dart';

/// Reusable vertical timeline of trip events.
class EventTimeline extends StatelessWidget {
  final List<TripEvent> events;
  final bool newestFirst;
  const EventTimeline({super.key, required this.events, this.newestFirst = true});

  @override
  Widget build(BuildContext context) {
    final p = context.p;
    final list = newestFirst ? events.reversed.toList() : events;
    if (list.isEmpty) {
      return Padding(
        padding: const EdgeInsets.all(18),
        child: Text('هنوز رویدادی ثبت نشده است', style: TextStyle(color: p.sub)),
      );
    }
    return Column(
      children: [
        for (var i = 0; i < list.length; i++)
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SizedBox(
                  width: 40,
                  child: Column(
                    children: [
                      IconCircle(
                          icon: eventIcon(list[i].kind),
                          color: severityColor(list[i].severity),
                          size: 34),
                      if (i != list.length - 1)
                        Expanded(
                          child: Container(width: 2, color: alpha(p.sub, .25)),
                        ),
                    ],
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.only(bottom: 14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(list[i].title,
                                  style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14)),
                            ),
                            Text(Fa.clock(list[i].time, seconds: true),
                                style: TextStyle(color: p.sub, fontSize: 11.5)),
                          ],
                        ),
                        if (list[i].detail.isNotEmpty)
                          Padding(
                            padding: const EdgeInsets.only(top: 2),
                            child: Text(list[i].detail,
                                style: TextStyle(color: p.sub, fontSize: 12.5, height: 1.6)),
                          ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

/// What the safety team sees about your trip, second by second.
class LiveMonitorScreen extends StatelessWidget {
  const LiveMonitorScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final p = context.p;
    final live = app.hasActiveTrip || app.phase == RidePhase.completed;
    final Trip? last = app.trips.isNotEmpty ? app.trips.first : null;
    final events = live ? app.events : (last?.events ?? <TripEvent>[]);
    final route = live ? app.route?.points : last?.route;
    final kinds = events.map((e) => e.kind).toSet();

    final steps = <(EventKind, String)>[
      (EventKind.requested, 'ثبت درخواست'),
      (EventKind.assigned, 'تخصیص راننده'),
      (EventKind.arrived, 'رسیدن راننده'),
      (EventKind.boarded, 'ورود مسافر به خودرو'),
      (EventKind.started, 'شروع سفر'),
      (EventKind.destination, 'رسیدن به مقصد'),
    ];
    final currentIdx = steps.lastIndexWhere((s) => kinds.contains(s.$1));

    Color bannerColor = Brand.ok;
    String bannerText = live ? 'همه‌چیز عادی است • سفر تحت پایش' : 'آخرین سفر شما';
    IconData bannerIcon = Icons.verified_user_rounded;
    if (app.sosActive) {
      bannerColor = Brand.danger;
      bannerText = 'وضعیت اضطراری • اپراتور در حال پیگیری';
      bannerIcon = Icons.sos_rounded;
    } else if (app.deviationActive) {
      bannerColor = Brand.warn;
      bannerText = 'انحراف از مسیر شناسایی شد';
      bannerIcon = Icons.alt_route_rounded;
    } else if (app.phase == RidePhase.onTrip && app.speedKmh == 0) {
      bannerColor = Brand.warn;
      bannerText = 'توقف غیرعادی خودرو • در حال بررسی';
      bannerIcon = Icons.pause_circle_rounded;
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('پایش لحظه‌ای سفر'),
        actions: [
          if (app.hasActiveTrip)
            Padding(
              padding: const EdgeInsets.only(left: 8),
              child: IconButton(
                onPressed: () => sosFlow(context),
                icon: const Icon(Icons.sos_rounded, color: Brand.danger, size: 30),
              ),
            ),
        ],
      ),
      body: GlowBackground(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
          children: [
            // status banner
            AnimatedContainer(
              duration: const Duration(milliseconds: 300),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: alpha(bannerColor, .14),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: alpha(bannerColor, .5)),
              ),
              child: Row(
                children: [
                  if (live) PulseDot(color: bannerColor, size: 10) else Icon(bannerIcon, color: bannerColor),
                  const SizedBox(width: 4),
                  Icon(bannerIcon, color: bannerColor),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(bannerText,
                        style: TextStyle(color: bannerColor, fontWeight: FontWeight.w800)),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            // mini map
            if (route != null && route.length > 1)
              ClipRRect(
                borderRadius: BorderRadius.circular(26),
                child: SizedBox(
                  height: 230,
                  child: FlutterMap(
                    options: MapOptions(
                      initialCameraFit: CameraFit.bounds(
                        bounds: LatLngBounds.fromPoints(route),
                        padding: const EdgeInsets.all(36),
                      ),
                      interactionOptions: const InteractionOptions(flags: InteractiveFlag.none),
                    ),
                    children: [
                      baseTiles(p.dark),
                      PolylineLayer(
                        polylines: live && app.route != null
                            ? trafficLines(app.route!)
                            : [Polyline(points: route, strokeWidth: 6, color: Brand.primary)],
                      ),
                      MarkerLayer(markers: [
                        dotMarker(route.first, Brand.accent, size: 18),
                        dotMarker(route.last, Brand.danger, size: 18),
                        if (live && app.driverPos != null && app.hasActiveTrip)
                          vehicleMarker(app.driverPos!, app.vehicle),
                      ]),
                    ],
                  ),
                ),
              ),
            const SizedBox(height: 14),
            // telemetry
            if (live)
              GridView.count(
                crossAxisCount: 2,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                childAspectRatio: 2.1,
                mainAxisSpacing: 10,
                crossAxisSpacing: 10,
                children: [
                  InfoTile(
                      icon: Icons.speed_rounded,
                      label: 'سرعت خودرو (km/h)',
                      value: Fa.digits(app.speedKmh.round()),
                      color: Brand.cyan),
                  InfoTile(
                      icon: Icons.gps_fixed_rounded,
                      label: 'دقت GPS',
                      value: '±${Fa.digits(app.gpsAccuracy)} متر',
                      color: Brand.accent),
                  InfoTile(
                      icon: Icons.alt_route_rounded,
                      label: 'انطباق با مسیر',
                      value: app.deviationActive ? 'انحراف' : 'روی مسیر',
                      color: app.deviationActive ? Brand.warn : Brand.ok),
                  InfoTile(
                      icon: Icons.battery_5_bar_rounded,
                      label: 'باتری دستگاه راننده',
                      value: '${Fa.digits(app.battery)}٪',
                      color: Brand.primary),
                ],
              ),
            const SizedBox(height: 18),
            const SectionTitle('مراحل سفر'),
            GlassCard(
              child: Column(
                children: [
                  for (var i = 0; i < steps.length; i++)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 7),
                      child: Row(
                        children: [
                          AnimatedContainer(
                            duration: const Duration(milliseconds: 300),
                            width: 26,
                            height: 26,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: kinds.contains(steps[i].$1)
                                  ? Brand.ok
                                  : alpha(p.sub, .2),
                            ),
                            child: kinds.contains(steps[i].$1)
                                ? const Icon(Icons.check_rounded, size: 17, color: Colors.white)
                                : null,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              steps[i].$2,
                              style: TextStyle(
                                fontWeight: i == currentIdx ? FontWeight.w900 : FontWeight.w600,
                                color: kinds.contains(steps[i].$1) ? p.text : p.sub,
                              ),
                            ),
                          ),
                          if (i == currentIdx && live && app.phase != RidePhase.completed)
                            const Tag('اکنون', color: Brand.primary),
                        ],
                      ),
                    ),
                ],
              ),
            ),
            if (app.phase == RidePhase.onTrip) ...[
              const SizedBox(height: 18),
              const SectionTitle('ابزار دمو (شبیه‌سازی رویداد)'),
              GlassCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'برای دیدن واکنش سیستم پایش، یک رویداد غیرعادی شبیه‌سازی کنید:',
                      style: TextStyle(color: p.sub, fontSize: 12.5, height: 1.7),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: SoftButton(
                            label: 'انحراف از مسیر',
                            icon: Icons.alt_route_rounded,
                            color: Brand.warn,
                            onTap: app.simulateDeviation,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: SoftButton(
                            label: 'توقف طولانی',
                            icon: Icons.pause_circle_rounded,
                            color: Brand.warn,
                            onTap: app.simulateStop,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 18),
            SectionTitle('خط زمانی رویدادها', trailing: Tag('${Fa.digits(events.length)} رویداد', color: Brand.cyan)),
            GlassCard(child: EventTimeline(events: events)),
            if (app.hasActiveTrip) ...[
              const SizedBox(height: 18),
              Row(
                children: [
                  Expanded(
                    child: SoftButton(
                      label: 'تماس با اپراتور',
                      icon: Icons.headset_mic_rounded,
                      color: Brand.primary,
                      onTap: () {
                        app.contactSupportLog();
                        toast(context, 'اپراتور پشتیبانی به‌زودی تماس می‌گیرد');
                      },
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: SoftButton(
                      label: app.tripShared ? 'قطع اشتراک' : 'اشتراک سفر',
                      icon: Icons.share_location_rounded,
                      color: Brand.cyan,
                      onTap: app.toggleShare,
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}
