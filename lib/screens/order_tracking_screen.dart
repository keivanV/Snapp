import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import '../legacy/theme.dart';
import '../core/utils.dart';
import '../models/shop_models.dart';
import '../state/app_state.dart';
import '../legacy/common.dart';
import '../legacy/map_fx.dart';
import '../legacy/map_helpers.dart';
import '../legacy/route_layer.dart';

/// Live tracking of a store order: status timeline, ETA and a courier that
/// rides from the store to the customer (simulated, accelerated for the demo).
class OrderTrackingScreen extends StatefulWidget {
  final Store store;
  final int total;
  final int items;
  final int etaMin;
  const OrderTrackingScreen({
    super.key,
    required this.store,
    required this.total,
    required this.items,
    required this.etaMin,
  });

  @override
  State<OrderTrackingScreen> createState() => _OrderTrackingScreenState();
}

class _OrderTrackingScreenState extends State<OrderTrackingScreen> {
  static const _stages = <(String, IconData, String)>[
    ('ثبت سفارش', Icons.receipt_long_rounded, 'سفارش شما ثبت و به فروشگاه ارسال شد'),
    ('جمع‌آوری', Icons.shopping_basket_rounded, 'کالاهای شما در حال جمع‌آوری از قفسه‌هاست'),
    ('بسته‌بندی', Icons.inventory_2_rounded, 'سفارش در حال بسته‌بندی و کنترل کیفیت است'),
    ('پیک در راه', Icons.delivery_dining_rounded, 'پیک سفرو سفارش را به مقصد می‌رساند'),
    ('تحویل', Icons.check_circle_rounded, 'سفارش با موفقیت تحویل داده شد'),
  ];
  static const _at = <double>[0, 6, 16, 24, 50]; // demo seconds at which each stage starts

  late final LatLng _from = widget.store.pos;
  late final LatLng _to = AppState.myPlace.pos;
  late final List<LatLng> _path = _buildPath();
  late final RouteTrack _track = RouteTrack(_path);
  Timer? _timer;
  double _elapsed = 0;
  bool _noted = false;

  List<LatLng> _buildPath() {
    var a = _from, b = _to;
    var dx = b.longitude - a.longitude;
    var dy = b.latitude - a.latitude;
    if (dx.abs() + dy.abs() < 1e-4) {
      b = LatLng(a.latitude + .004, a.longitude + .003);
      dx = b.longitude - a.longitude;
      dy = b.latitude - a.latitude;
    }
    final len = math.sqrt(dx * dx + dy * dy);
    final nx = -dy / len, ny = dx / len;
    final out = <LatLng>[];
    const n = 48;
    for (var i = 0; i <= n; i++) {
      final t = i / n;
      final bend = math.sin(math.pi * t) * len * .16 + math.sin(t * 9) * len * .015;
      out.add(LatLng(
        a.latitude + dy * t + ny * bend,
        a.longitude + dx * t + nx * bend,
      ));
    }
    return out;
  }

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(milliseconds: 500), (_) {
      if (!mounted) return;
      setState(() => _elapsed += .5);
      if (_stage == _stages.length - 1) {
        _timer?.cancel();
        if (!_noted) {
          _noted = true;
          final app = AppScope.read(context);
          app.addNote('سفارش تحویل داده شد 📦', widget.store.title, kind: 1);
          app.touch();
        }
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  int get _stage {
    var s = 0;
    for (var i = 0; i < _at.length; i++) {
      if (_elapsed >= _at[i]) s = i;
    }
    return s;
  }

  double get _t => ((_elapsed - _at[3]) / (_at[4] - _at[3])).clamp(0.0, 1.0);

  LatLng get _courier {
    if (_stage < 3) return _from;
    if (_t >= 1) return _to;
    final f = _t * (_path.length - 1);
    final i = f.floor().clamp(0, _path.length - 2);
    final k = f - i;
    final a = _path[i], b = _path[i + 1];
    return LatLng(a.latitude + (b.latitude - a.latitude) * k,
        a.longitude + (b.longitude - a.longitude) * k);
  }

  @override
  Widget build(BuildContext context) {
    final p = context.p;
    final ch = widget.store.chain;
    final stage = _stage;
    final delivered = stage == _stages.length - 1;
    final remainSec = math.max(0.0, _at[4] - _elapsed);
    final remainMin = widget.etaMin * remainSec / _at[4];

    return Scaffold(
      body: Stack(
        children: [
          FlutterMap(
            options: MapOptions(
              initialCenter: _from,
              initialZoom: 14,
              interactionOptions: const InteractionOptions(
                flags: InteractiveFlag.all & ~InteractiveFlag.rotate,
              ),
              initialCameraFit: CameraFit.coordinates(
                coordinates: [_from, _to],
                padding: const EdgeInsets.fromLTRB(50, 130, 50, 400),
                maxZoom: 16,
              ),
            ),
            children: [
              baseTiles(p.dark),
              RouteLayer(
                points: _path,
                traveled: stage >= 3 ? _track.slice(0, _t) : const [],
                progress: stage >= 3 ? _t : 0,
                flow: stage == 3,
                colors: const [Color(0xFF16C784), Color(0xFF38D996), Color(0xFF27C97F)],
              ),
              MarkerLayer(
                markers: [
                  pinMarker(_from, ch.color, ch.icon),
                  pinMarker(_to, Brand.primary, Icons.home_rounded),
                  if (stage >= 3)
                    Marker(
                      point: _courier,
                      width: 54,
                      height: 54,
                      child: Container(
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: Colors.white,
                          border: Border.all(color: ch.color, width: 3),
                          boxShadow: glow(ch.color, o: .45, blur: 14, dy: 4),
                        ),
                        child: Icon(Icons.delivery_dining_rounded, color: ch.color, size: 28),
                      ),
                    ),
                ],
              ),
            ],
          ),
          const MapAtmosphere(shop: true),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(14, 10, 14, 0),
              child: Row(
                children: [
                  RoundIconButton(
                    icon: Icons.arrow_forward_rounded,
                    onTap: () => Navigator.of(context).pop(),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: GlassCard(
                      radius: 22,
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                      child: Row(
                        children: [
                          Icon(ch.icon, color: ch.color, size: 22),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(widget.store.title,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 15)),
                          ),
                          Tag(
                            delivered ? 'تحویل شد' : Fa.mins(remainMin),
                            color: delivered ? Brand.ok : Brand.primary,
                            icon: delivered ? Icons.check_rounded : Icons.schedule_rounded,
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          Align(
            alignment: Alignment.bottomCenter,
            child: SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
                child: GlassCard(
                  radius: 30,
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _timeline(context, stage),
                      const SizedBox(height: 12),
                      AnimatedSwitcher(
                        duration: const Duration(milliseconds: 300),
                        child: Text(
                          _stages[stage].$3,
                          key: ValueKey(stage),
                          textAlign: TextAlign.center,
                          style: TextStyle(color: p.sub, fontSize: 13, height: 1.6),
                        ),
                      ),
                      if (stage >= 3) ...[
                        const SizedBox(height: 12),
                        _courierCard(context),
                      ],
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Icon(Icons.shopping_bag_rounded, size: 18, color: p.sub),
                          const SizedBox(width: 6),
                          Text('${Fa.digits(widget.items)} کالا',
                              style: TextStyle(color: p.sub, fontWeight: FontWeight.w700)),
                          const Spacer(),
                          Text(Fa.toman(widget.total),
                              style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 15)),
                        ],
                      ),
                      if (delivered) ...[
                        const SizedBox(height: 12),
                        GradientButton(
                          label: 'بازگشت به خانه',
                          icon: Icons.home_rounded,
                          gradient: Brand.gradientWarm,
                          onPressed: () => Navigator.of(context).pop(),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _timeline(BuildContext context, int stage) {
    final p = context.p;
    Color lineColor(bool on) => on ? Brand.accent : alpha(p.sub, .25);
    return Row(
      children: [
        for (var i = 0; i < _stages.length; i++)
          Expanded(
            child: Column(
              children: [
                Row(
                  children: [
                    Expanded(
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 400),
                        height: 3,
                        color: i == 0 ? Colors.transparent : lineColor(stage >= i),
                      ),
                    ),
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 400),
                      width: 34,
                      height: 34,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: stage >= i ? Brand.gradientGreen : null,
                        color: stage >= i ? null : alpha(p.sub, .14),
                        boxShadow: stage == i ? glow(Brand.accent, o: .5, blur: 12, dy: 3) : null,
                      ),
                      child: Icon(
                        stage > i ? Icons.check_rounded : _stages[i].$2,
                        size: 18,
                        color: stage >= i ? Colors.white : p.sub,
                      ),
                    ),
                    Expanded(
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 400),
                        height: 3,
                        color: i == _stages.length - 1
                            ? Colors.transparent
                            : lineColor(stage > i),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  _stages[i].$1,
                  textAlign: TextAlign.center,
                  maxLines: 1,
                  style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: stage == i ? FontWeight.w900 : FontWeight.w600,
                    color: stage >= i ? p.text : p.sub,
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }

  Widget _courierCard(BuildContext context) {
    final p = context.p;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: p.dark ? const Color(0x0FFFFFFF) : const Color(0xFFF1F6F3),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        children: [
          const IconCircle(icon: Icons.person_rounded, color: Brand.primary, size: 44),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('امیر محمدی', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 15)),
                Row(
                  children: [
                    const Icon(Icons.star_rounded, color: Brand.warn, size: 16),
                    const SizedBox(width: 3),
                    Text('${Fa.digits('4٫9')} • پیک سفرو',
                        style: TextStyle(color: p.sub, fontSize: 12.5)),
                  ],
                ),
              ],
            ),
          ),
          RoundIconButton(
            icon: Icons.chat_bubble_rounded,
            size: 42,
            onTap: () => toast(context, 'پیام شما برای پیک ارسال شد'),
          ),
          const SizedBox(width: 8),
          RoundIconButton(
            icon: Icons.call_rounded,
            size: 42,
            color: Brand.ok,
            onTap: () => toast(context, 'در حال برقراری تماس امن با پیک...'),
          ),
        ],
      ),
    );
  }
}
