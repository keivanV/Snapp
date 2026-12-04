import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import '../core/theme.dart';
import '../core/utils.dart';
import '../core/visuals.dart';
import '../models/models.dart';
import '../state/app_state.dart';
import '../widgets/common.dart';
import '../widgets/map_helpers.dart';

class _SimCar {
  final String id;
  final String driver;
  LatLng pos;
  double dLat;
  double dLng;
  int status; // 0 ok, 1 traffic, 2 alert
  _SimCar(this.id, this.driver, this.pos, this.dLat, this.dLng, this.status);
}

/// Demo of what the support team sees: all active trips on one live map.
class OperatorConsoleScreen extends StatefulWidget {
  const OperatorConsoleScreen({super.key});

  @override
  State<OperatorConsoleScreen> createState() => _OperatorConsoleScreenState();
}

class _OperatorConsoleScreenState extends State<OperatorConsoleScreen> {
  final _rng = Random(7);
  late final List<_SimCar> _cars;
  Timer? _t;

  @override
  void initState() {
    super.initState();
    const names = ['محمد رضایی', 'سارا کاظمی', 'علی احمدی', 'مهدی نوری', 'نگار رحیمی', 'امیر صادقی', 'رضا موسوی', 'سعید حیدری'];
    _cars = List.generate(8, (i) {
      final pos = LatLng(35.70 + _rng.nextDouble() * .09, 51.33 + _rng.nextDouble() * .12);
      return _SimCar('T-${4100 + i * 7}', names[i], pos, (_rng.nextDouble() - .5) * .0007,
          (_rng.nextDouble() - .5) * .0009, i == 3 ? 1 : (i == 6 ? 2 : 0));
    });
    _t = Timer.periodic(const Duration(milliseconds: 800), (_) {
      if (!mounted) return;
      setState(() {
        for (final c in _cars) {
          c.pos = LatLng(c.pos.latitude + c.dLat, c.pos.longitude + c.dLng);
          if (c.pos.latitude < 35.69 || c.pos.latitude > 35.80) c.dLat = -c.dLat;
          if (c.pos.longitude < 51.32 || c.pos.longitude > 51.46) c.dLng = -c.dLng;
          if (_rng.nextInt(12) == 0) {
            c.dLat += (_rng.nextDouble() - .5) * .0002;
            c.dLng += (_rng.nextDouble() - .5) * .0002;
          }
        }
      });
    });
  }

  @override
  void dispose() {
    _t?.cancel();
    super.dispose();
  }

  Color _statusColor(int s) => switch (s) { 0 => Brand.ok, 1 => Brand.warn, _ => Brand.danger };
  String _statusText(int s) => switch (s) { 0 => 'روی مسیر', 1 => 'ترافیک سنگین', _ => 'توقف غیرعادی' };

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final mine = app.hasActiveTrip && app.driverPos != null &&
        (app.phase == RidePhase.arriving || app.phase == RidePhase.waiting || app.phase == RidePhase.onTrip);
    final alerts = app.events.where((e) => e.severity >= 2).toList().reversed.toList();
    final activeCount = _cars.length + (mine ? 1 : 0);
    final alertCount = _cars.where((c) => c.status == 2).length + alerts.length;

    return Theme(
      data: buildTheme(true),
      child: Builder(builder: (context) {
        final p = context.p;
        return Scaffold(
          appBar: AppBar(title: const Text('مرکز عملیات سفرو')),
          body: GlowBackground(
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
                  child: Row(
                    children: [
                      Expanded(child: InfoTile(icon: Icons.local_taxi_rounded, label: 'سفر فعال', value: Fa.digits(activeCount), color: Brand.cyan)),
                      const SizedBox(width: 8),
                      Expanded(child: InfoTile(icon: Icons.warning_amber_rounded, label: 'هشدار', value: Fa.digits(alertCount), color: Brand.danger)),
                      const SizedBox(width: 8),
                      Expanded(child: InfoTile(icon: Icons.timer_rounded, label: 'میانگین پاسخ', value: '${Fa.digits(42)} ثانیه', color: Brand.ok)),
                    ],
                  ),
                ),
                SizedBox(
                  height: 280,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(26),
                      child: FlutterMap(
                        options: MapOptions(
                          initialCenter: LatLng(35.745, 51.39),
                          initialZoom: 11.6,
                          minZoom: 9,
                          maxZoom: 17,
                          interactionOptions:
                              const InteractionOptions(flags: InteractiveFlag.all & ~InteractiveFlag.rotate),
                        ),
                        children: [
                          baseTiles(true),
                          MarkerLayer(markers: [
                            for (final c in _cars) dotMarker(c.pos, _statusColor(c.status), size: c.status == 0 ? 13 : 18),
                            if (mine) vehicleMarker(app.driverPos!, app.vehicle),
                          ]),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 6),
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                    children: [
                      if (mine)
                        _row(
                          p,
                          'سفر شما',
                          app.driver?.name ?? '',
                          app.sosActive ? 2 : (app.deviationActive ? 2 : 0),
                          highlight: true,
                          override: app.sosActive ? 'SOS فعال' : (app.deviationActive ? 'انحراف از مسیر' : 'روی مسیر'),
                        ),
                      for (final c in _cars) _row(p, c.id, c.driver, c.status),
                      if (alerts.isNotEmpty) ...[
                        const SectionTitle('هشدارهای سفر شما'),
                        GlassCard(child: _alertList(alerts)),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      }),
    );
  }

  Widget _alertList(List<TripEvent> alerts) => Column(
        children: [
          for (final e in alerts)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Row(
                children: [
                  IconCircle(icon: eventIcon(e.kind), color: severityColor(e.severity), size: 36),
                  const SizedBox(width: 10),
                  Expanded(child: Text(e.title, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13))),
                  Text(Fa.clock(e.time, seconds: true), style: const TextStyle(fontSize: 11)),
                ],
              ),
            ),
        ],
      );

  Widget _row(Palette p, String id, String driver, int status, {bool highlight = false, String? override}) {
    final c = _statusColor(status);
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: GlassCard(
        radius: 18,
        padding: const EdgeInsets.all(12),
        gradient: highlight
            ? LinearGradient(colors: [alpha(Brand.primary, .35), alpha(Brand.cyan, .2)])
            : null,
        child: Row(
          children: [
            IconCircle(icon: Icons.directions_car_rounded, color: c, size: 40),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(id, style: const TextStyle(fontWeight: FontWeight.w900)),
                  Text(driver, style: TextStyle(color: p.sub, fontSize: 12)),
                ],
              ),
            ),
            Tag(override ?? _statusText(status), color: c),
          ],
        ),
      ),
    );
  }
}
