import 'dart:convert';
import 'dart:math';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:latlong2/latlong.dart';
import '../models/models.dart';

/// Built-in list of well-known Tehran places (works fully offline).
class Gazetteer {
  static final List<Place> places = [
    Place(name: 'برج آزادی', address: 'میدان آزادی، تهران', pos: LatLng(35.6997, 51.3380)),
    Place(name: 'برج میلاد', address: 'اتوبان همت، تهران', pos: LatLng(35.7448, 51.3753)),
    Place(name: 'میدان تجریش', address: 'شمیرانات، تهران', pos: LatLng(35.8043, 51.4303)),
    Place(name: 'پارک ملت', address: 'بلوار ملت، تهران', pos: LatLng(35.7640, 51.4090)),
    Place(name: 'میدان ونک', address: 'ونک، تهران', pos: LatLng(35.7570, 51.4100)),
    Place(name: 'راه‌آهن تهران', address: 'میدان راه‌آهن، تهران', pos: LatLng(35.6616, 51.4067)),
    Place(name: 'فرودگاه مهرآباد', address: 'جاده مخصوص کرج، تهران', pos: LatLng(35.6892, 51.3134)),
    Place(name: 'فرودگاه امام خمینی', address: 'جاده ساوه، تهران', pos: LatLng(35.4161, 51.1522)),
    Place(name: 'بازار بزرگ تهران', address: 'خیابان پانزده خرداد', pos: LatLng(35.6728, 51.4215)),
    Place(name: 'دانشگاه تهران', address: 'خیابان انقلاب، تهران', pos: LatLng(35.7020, 51.3950)),
    Place(name: 'میدان انقلاب', address: 'میدان انقلاب اسلامی', pos: LatLng(35.7010, 51.3917)),
    Place(name: 'میدان ولیعصر', address: 'خیابان ولیعصر، تهران', pos: LatLng(35.7117, 51.4066)),
    Place(name: 'پل طبیعت', address: 'بزرگراه مدرس، تهران', pos: LatLng(35.7645, 51.4210)),
    Place(name: 'کاخ سعدآباد', address: 'شمیران، تهران', pos: LatLng(35.8100, 51.4170)),
    Place(name: 'ایران‌مال', address: 'بلوار شهید خرازی، تهران', pos: LatLng(35.7436, 51.1950)),
    Place(name: 'مترو صادقیه', address: 'میدان صادقیه، تهران', pos: LatLng(35.7152, 51.3185)),
    Place(name: 'میدان خلیج فارس', address: 'شهرک غرب، تهران', pos: LatLng(35.7600, 51.3700)),
    Place(name: 'میدان امام حسین', address: 'خیابان دماوند، تهران', pos: LatLng(35.6869, 51.4398)),
    Place(name: 'باغ کتاب', address: 'بزرگراه امام علی، تهران', pos: LatLng(35.7765, 51.4685)),
    Place(name: 'پارک وی', address: 'ولنجک، تهران', pos: LatLng(35.7861, 51.4040)),
  ];
}

/// Traffic model driven by time of day (rush hours) – deterministic demo data.
class Traffic {
  /// 0.1 (empty roads) … 1.0 (rush hour gridlock).
  static double intensity(DateTime t) {
    final h = t.hour + t.minute / 60.0;
    double bump(double c, double w) => exp(-pow((h - c) / w, 2).toDouble());
    var v = 0.12 + 0.88 * max(bump(8.0, 1.5), max(bump(17.8, 1.9), 0.55 * bump(13.5, 1.2)));
    if (t.weekday == DateTime.friday) v *= 0.5;
    return v.clamp(0.1, 1.0).toDouble();
  }

  static String label(double i) {
    if (i > 0.75) return 'ترافیک سنگین';
    if (i > 0.45) return 'ترافیک متوسط';
    return 'ترافیک روان';
  }

  static double surge(DateTime t) => 1.0 + 0.35 * intensity(t);
}

class _Raw {
  final List<LatLng> points;
  final double km;
  final double min;
  _Raw(this.points, this.km, this.min);
}

/// A point moved onto the nearest drivable road of the routing network.
class SnapResult {
  final LatLng pos;
  final String? road;
  final double distM;
  const SnapResult(this.pos, this.road, this.distM);
}

class GeoService {
  /// Exact great-circle distance in km (haversine). The latlong2 `Distance`
  /// helper rounds its result, which collapsed short route segments to 0.
  static double km(LatLng a, LatLng b) {
    const r = 6371.0088;
    final dLat = (b.latitude - a.latitude) * pi / 180;
    final dLng = (b.longitude - a.longitude) * pi / 180;
    final h = pow(sin(dLat / 2), 2) +
        cos(a.latitude * pi / 180) * cos(b.latitude * pi / 180) * pow(sin(dLng / 2), 2);
    return 2 * r * asin(sqrt(h.toDouble()));
  }

  static Map<String, String> get _headers =>
      kIsWeb ? <String, String>{} : {'User-Agent': 'SafaroDemo/1.0 (flutter demo app)'};

  static double pathKm(List<LatLng> p) {
    var s = 0.0;
    for (var i = 1; i < p.length; i++) {
      s += km(p[i - 1], p[i]);
    }
    return s;
  }

  // ───────────── Search ─────────────
  static Future<List<Place>> search(String q, {LatLng? near}) async {
    final query = q.trim();
    if (query.isEmpty) return [];
    final local = Gazetteer.places
        .where((p) => p.name.contains(query) || p.address.contains(query))
        .toList();
    final remote = <Place>[];
    try {
      final uri = Uri.https('nominatim.openstreetmap.org', '/search', {
        'q': query,
        'format': 'jsonv2',
        'limit': '7',
        'accept-language': 'fa',
        'countrycodes': 'ir',
        'viewbox': '50.9,36.0,51.9,35.4',
      });
      final res = await http.get(uri, headers: _headers).timeout(const Duration(seconds: 5));
      if (res.statusCode == 200) {
        final list = jsonDecode(res.body) as List;
        for (final e in list) {
          final m = e as Map<String, dynamic>;
          final display = (m['display_name'] as String?) ?? '';
          final nm = m['name'] as String?;
          final name = (nm != null && nm.isNotEmpty) ? nm : display.split('،').first.trim();
          remote.add(Place(
            name: name,
            address: display,
            pos: LatLng(double.parse('${m['lat']}'), double.parse('${m['lon']}')),
          ));
        }
      }
    } catch (_) {
      // offline – local results only
    }
    final merged = <Place>[...local];
    for (final r in remote) {
      if (!merged.any((m) => m.name == r.name && km(m.pos, r.pos) < 0.3)) merged.add(r);
    }
    if (near != null) {
      merged.sort((a, b) => km(a.pos, near).compareTo(km(b.pos, near)));
    }
    return merged.take(12).toList();
  }

  /// Snaps [p] to the nearest *named* drivable road (OSRM /nearest).
  /// Returns null when the routing server cannot be reached.
  static Future<SnapResult?> snap(LatLng p) async {
    try {
      final uri = Uri.parse(
          'https://router.project-osrm.org/nearest/v1/driving/${p.longitude},${p.latitude}?number=5');
      final res = await http.get(uri, headers: _headers).timeout(const Duration(seconds: 5));
      if (res.statusCode != 200) return null;
      final j = jsonDecode(res.body) as Map<String, dynamic>;
      if (j['code'] != 'Ok') return null;
      final list = (j['waypoints'] as List?) ?? const [];
      if (list.isEmpty) return null;
      SnapResult toResult(dynamic w) {
        final m = w as Map<String, dynamic>;
        final loc = m['location'] as List;
        final nm = (m['name'] as String?)?.trim();
        return SnapResult(
          LatLng((loc[1] as num).toDouble(), (loc[0] as num).toDouble()),
          (nm == null || nm.isEmpty) ? null : nm,
          (m['distance'] as num).toDouble(),
        );
      }

      final first = toResult(list.first);
      // Prefer a named street that is almost as close as the nearest edge, so
      // we do not land on an unnamed service lane / ramp behind the building.
      for (final w in list) {
        final r = toResult(w);
        if (r.road != null && r.distM <= first.distM + 30) return r;
      }
      return first;
    } catch (_) {
      return null;
    }
  }

  /// Reverse geocoding. With [snapToRoad] the returned place is moved onto the
  /// nearest road and named after that road, so pickup/destination are always
  /// on a street the router can actually use.
  static Future<Place> reverse(LatLng p, {bool snapToRoad = false}) async {
    final snapF = snap(p);
    String? road;
    String? area;
    String? display;
    try {
      final uri = Uri.https('nominatim.openstreetmap.org', '/reverse', {
        'lat': '${p.latitude}',
        'lon': '${p.longitude}',
        'format': 'jsonv2',
        'accept-language': 'fa',
        'zoom': '17',
      });
      final res = await http.get(uri, headers: _headers).timeout(const Duration(seconds: 4));
      if (res.statusCode == 200) {
        final m = jsonDecode(res.body) as Map<String, dynamic>;
        final addr = (m['address'] as Map<String, dynamic>?) ?? {};
        road = (addr['road'] ?? addr['pedestrian'] ?? addr['neighbourhood'] ?? m['name']) as String?;
        area = (addr['suburb'] ?? addr['neighbourhood'] ?? addr['city_district'] ?? addr['city']) as String?;
        display = m['display_name'] as String?;
      }
    } catch (_) {}
    final sn = await snapF;
    var pos = p;
    String? name = road;
    if (sn != null) {
      if (snapToRoad && sn.distM <= 300) pos = sn.pos;
      // The routing network's road name wins: it is the street the car will use.
      final snapRoad = sn.road;
      if (snapRoad != null && sn.distM <= 150) name = snapRoad;
    }
    if (name != null && name.isNotEmpty) {
      return Place(name: name, address: area ?? 'تهران', pos: pos);
    }
    if (display != null && display.isNotEmpty) {
      return Place(name: display.split('،').first.trim(), address: display, pos: pos);
    }
    Place? nearest;
    var best = 9999.0;
    for (final g in Gazetteer.places) {
      final d = km(g.pos, p);
      if (d < best) {
        best = d;
        nearest = g;
      }
    }
    if (nearest != null && best < 1.5) {
      return Place(name: 'نزدیک ${nearest.name}', address: nearest.address, pos: pos);
    }
    return Place(name: 'نقطه انتخابی روی نقشه', address: 'تهران', pos: pos);
  }

  // ───────────── Routing + traffic ─────────────
  static Future<List<RouteOption>> routes(LatLng a, LatLng b, {DateTime? now}) async {
    now ??= DateTime.now();
    // Move both ends onto the nearest real road first, so the route starts and
    // ends exactly on a street instead of wherever the pin happened to fall.
    final snaps = await Future.wait([snap(a), snap(b)]);
    final sa = snaps[0], sb = snaps[1];
    final ra = sa?.pos ?? a;
    final rb = sb?.pos ?? b;
    var raws = <_Raw>[];
    var approximate = false;
    try {
      final uri = Uri.parse(
          'https://router.project-osrm.org/route/v1/driving/${ra.longitude},${ra.latitude};${rb.longitude},${rb.latitude}?overview=full&geometries=geojson&alternatives=true');
      final res = await http.get(uri, headers: _headers).timeout(const Duration(seconds: 10));
      if (res.statusCode == 200) {
        final j = jsonDecode(res.body) as Map<String, dynamic>;
        if (j['code'] == 'Ok') {
          for (final r in (j['routes'] as List)) {
            final m = r as Map<String, dynamic>;
            final coords = (m['geometry'] as Map<String, dynamic>)['coordinates'] as List;
            final pts = coords
                .map((c) => LatLng((c[1] as num).toDouble(), (c[0] as num).toDouble()))
                .toList();
            raws.add(_Raw(pts, (m['distance'] as num) / 1000.0, (m['duration'] as num) / 60.0));
          }
        }
      }
    } catch (_) {
      // fall back to synthetic routes
    }
    if (raws.isEmpty) {
      raws = _synthetic(a, b);
      approximate = true;
    }
    if (raws.length > 3) raws = raws.sublist(0, 3);
    return _build(
      raws,
      now,
      approximate: approximate,
      startRoad: sa?.road,
      endRoad: sb?.road,
      startAccess: approximate ? const [] : _access(a, ra),
      endAccess: approximate ? const [] : _access(rb, b),
    );
  }

  /// Real road geometry between two points (used for the driver's approach).
  /// Returns null when the routing server is unreachable.
  static Future<List<LatLng>?> roadPath(LatLng a, LatLng b) async {
    try {
      final uri = Uri.parse(
          'https://router.project-osrm.org/route/v1/driving/${a.longitude},${a.latitude};${b.longitude},${b.latitude}?overview=full&geometries=geojson');
      final res = await http.get(uri, headers: _headers).timeout(const Duration(seconds: 8));
      if (res.statusCode != 200) return null;
      final j = jsonDecode(res.body) as Map<String, dynamic>;
      if (j['code'] != 'Ok') return null;
      final m = (j['routes'] as List).first as Map<String, dynamic>;
      final coords = (m['geometry'] as Map<String, dynamic>)['coordinates'] as List;
      final pts = coords
          .map((c) => LatLng((c[1] as num).toDouble(), (c[0] as num).toDouble()))
          .toList();
      return pts.length >= 2 ? pts : null;
    } catch (_) {
      return null;
    }
  }

  /// Traffic-coloured pieces for any polyline (used for the driver's approach).
  static List<TrafficSegment> colorize(List<LatLng> pts, {DateTime? now}) {
    now ??= DateTime.now();
    if (pts.length < 2) return [];
    final inten = Traffic.intensity(now);
    final rnd = Random((pts.first.latitude * 1000).round() * 13 +
        (pts.last.longitude * 1000).round() * 7 +
        now.hour * 5 +
        (now.minute ~/ 15));
    final cum = <double>[0];
    for (var k = 1; k < pts.length; k++) {
      cum.add(cum.last + km(pts[k - 1], pts[k]));
    }
    final totalLen = cum.last;
    final nSeg = max(3, min(10, (totalLen / 0.5).round()));
    final out = <TrafficSegment>[];
    var prev = rnd.nextDouble();
    var from = 0;
    for (var s = 0; s < nSeg; s++) {
      var to = pts.length - 1;
      if (s < nSeg - 1) {
        final target = totalLen * (s + 1) / nSeg;
        to = from;
        while (to < pts.length - 1 && cum[to] < target) {
          to++;
        }
      }
      if (to <= from) to = min(from + 1, pts.length - 1);
      if (to <= from) break;
      final seg = pts.sublist(from, to + 1);
      from = to;
      prev = 0.5 * prev + 0.5 * rnd.nextDouble();
      final score = prev * (0.55 + 0.95 * inten) * 1.25;
      out.add(TrafficSegment(seg, score > 1.0 ? 2 : (score > 0.62 ? 1 : 0)));
    }
    return out;
  }

  /// Short link between the user's exact point and the road point (if any).
  static List<LatLng> _access(LatLng from, LatLng to) =>
      km(from, to) < 0.006 ? const <LatLng>[] : <LatLng>[from, to];

  static List<_Raw> _synthetic(LatLng a, LatLng b) {
    final p1 = curve(a, b, 0.07);
    final p2 = curve(a, b, -0.20);
    final d1 = pathKm(p1) * 1.18;
    final d2 = pathKm(p2) * 1.18;
    return [
      _Raw(p1, d1, d1 / 34 * 60),
      _Raw(p2, d2, d2 / 40 * 60),
    ];
  }

  static List<RouteOption> _build(
    List<_Raw> raws,
    DateTime now, {
    bool approximate = false,
    String? startRoad,
    String? endRoad,
    List<LatLng> startAccess = const [],
    List<LatLng> endAccess = const [],
  }) {
    final inten = Traffic.intensity(now);
    final tmp = <RouteOption>[];
    for (var i = 0; i < raws.length; i++) {
      final raw = raws[i];
      // Keep the true road geometry (only drop points that are within ~2 m of
      // a straight line) so the line hugs every bend instead of cutting corners.
      final pts = _simplify(raw.points);
      final cum = <double>[0];
      for (var k = 1; k < pts.length; k++) {
        cum.add(cum.last + km(pts[k - 1], pts[k]));
      }
      final totalLen = cum.last;
      final nSeg = max(6, min(16, (totalLen / 0.8).round()));
      final seed = (pts.first.latitude * 1000).round() * 31 +
          (pts.last.longitude * 1000).round() * 17 +
          now.hour * 7 +
          (now.minute ~/ 15) * 3 +
          i * 101;
      final rnd = Random(seed);
      final segs = <TrafficSegment>[];
      var weighted = 0.0;
      var total = 0.0;
      var prev = rnd.nextDouble();
      var from = 0;
      for (var s = 0; s < nSeg; s++) {
        var to = pts.length - 1;
        if (s < nSeg - 1) {
          final target = totalLen * (s + 1) / nSeg;
          to = from;
          while (to < pts.length - 1 && cum[to] < target) {
            to++;
          }
        }
        if (to <= from) to = min(from + 1, pts.length - 1);
        final seg = pts.sublist(from, to + 1);
        from = to;
        if (seg.length < 2) continue;
        final raw01 = rnd.nextDouble();
        prev = 0.5 * prev + 0.5 * raw01;
        final score = prev * (0.55 + 0.95 * inten) * 1.25;
        final level = score > 1.0 ? 2 : (score > 0.62 ? 1 : 0);
        final len = pathKm(seg);
        const mult = [1.0, 1.45, 2.3];
        weighted += len * mult[level];
        total += len;
        segs.add(TrafficSegment(seg, level));
      }
      final factor = total == 0 ? 1.0 : weighted / total;
      tmp.add(RouteOption(
        id: 'r$i',
        points: pts,
        distanceKm: raw.km,
        freeFlowMin: raw.min,
        durationMin: raw.min * factor,
        segments: segs,
        tags: [],
        approximate: approximate,
        startRoad: startRoad,
        endRoad: endRoad,
        startAccess: startAccess,
        endAccess: endAccess,
      ));
    }
    var fastest = 0;
    var shortest = 0;
    for (var i = 1; i < tmp.length; i++) {
      if (tmp[i].durationMin < tmp[fastest].durationMin) fastest = i;
      if (tmp[i].distanceKm < tmp[shortest].distanceKm) shortest = i;
    }
    final out = <RouteOption>[];
    for (var i = 0; i < tmp.length; i++) {
      final t = tmp[i];
      out.add(RouteOption(
        id: t.id,
        points: t.points,
        distanceKm: t.distanceKm,
        freeFlowMin: t.freeFlowMin,
        durationMin: t.durationMin,
        segments: t.segments,
        tags: [if (i == fastest) 'fastest', if (i == shortest) 'shortest'],
        approximate: t.approximate,
        startRoad: t.startRoad,
        endRoad: t.endRoad,
        startAccess: t.startAccess,
        endAccess: t.endAccess,
      ));
    }
    out.sort((x, y) {
      final fx = x.tags.contains('fastest') ? 0 : 1;
      final fy = y.tags.contains('fastest') ? 0 : 1;
      return fx != fy ? fx.compareTo(fy) : x.durationMin.compareTo(y.durationMin);
    });
    return out;
  }

  /// Douglas–Peucker simplification with a metre tolerance. The tolerance is
  /// doubled until the result fits in [maxPts] points.
  static List<LatLng> _simplify(List<LatLng> p, {double tolM = 2.0, int maxPts = 3000}) {
    if (p.length <= 2) return p;
    var tol = tolM;
    var out = _dp(p, tol);
    while (out.length > maxPts) {
      tol *= 2;
      out = _dp(p, tol);
    }
    return out;
  }

  static List<LatLng> _dp(List<LatLng> p, double tolM) {
    final kx = 111320.0 * cos(p.first.latitude * pi / 180);
    const ky = 110540.0;
    final xs = <double>[for (final q in p) q.longitude * kx];
    final ys = <double>[for (final q in p) q.latitude * ky];
    final keep = List<bool>.filled(p.length, false);
    keep[0] = true;
    keep[p.length - 1] = true;
    final stack = <List<int>>[
      [0, p.length - 1]
    ];
    while (stack.isNotEmpty) {
      final r = stack.removeLast();
      final s = r[0], e = r[1];
      if (e <= s + 1) continue;
      final dx = xs[e] - xs[s], dy = ys[e] - ys[s];
      final len = sqrt(dx * dx + dy * dy);
      var maxD = -1.0;
      var idx = -1;
      for (var i = s + 1; i < e; i++) {
        final px = xs[i] - xs[s], py = ys[i] - ys[s];
        final d = len == 0 ? sqrt(px * px + py * py) : (px * dy - py * dx).abs() / len;
        if (d > maxD) {
          maxD = d;
          idx = i;
        }
      }
      if (maxD > tolM && idx > 0) {
        keep[idx] = true;
        stack.add([s, idx]);
        stack.add([idx, e]);
      }
    }
    return <LatLng>[
      for (var i = 0; i < p.length; i++)
        if (keep[i]) p[i]
    ];
  }

  /// Quadratic bezier between a and b (used offline / for seeded trips).
  static List<LatLng> curve(LatLng a, LatLng b, double bulge, {int n = 60}) {
    final mx = (a.latitude + b.latitude) / 2;
    final my = (a.longitude + b.longitude) / 2;
    final dx = b.latitude - a.latitude;
    final dy = b.longitude - a.longitude;
    final cx = mx - dy * bulge;
    final cy = my + dx * bulge;
    return List.generate(n + 1, (i) {
      final t = i / n;
      final u = 1 - t;
      return LatLng(
        u * u * a.latitude + 2 * u * t * cx + t * t * b.latitude,
        u * u * a.longitude + 2 * u * t * cy + t * t * b.longitude,
      );
    });
  }

  /// Evenly spaced resampling along a polyline.
  static List<LatLng> resample(List<LatLng> pts, int n) {
    if (pts.length < 2) return List.generate(n, (_) => pts.first);
    final cum = <double>[0];
    for (var i = 1; i < pts.length; i++) {
      cum.add(cum.last + km(pts[i - 1], pts[i]));
    }
    final total = cum.last;
    if (total == 0) return List.generate(n, (_) => pts.first);
    final out = <LatLng>[];
    var j = 0;
    for (var i = 0; i < n; i++) {
      final target = total * i / (n - 1);
      while (j < cum.length - 2 && cum[j + 1] < target) {
        j++;
      }
      final segLen = cum[j + 1] - cum[j];
      final t = segLen == 0 ? 0.0 : ((target - cum[j]) / segLen).clamp(0.0, 1.0).toDouble();
      out.add(LatLng(
        pts[j].latitude + (pts[j + 1].latitude - pts[j].latitude) * t,
        pts[j].longitude + (pts[j + 1].longitude - pts[j].longitude) * t,
      ));
    }
    return out;
  }
}
