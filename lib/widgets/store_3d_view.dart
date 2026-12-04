import 'dart:math' as math;
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import '../core/utils.dart';
import '../models/shop_models.dart';
import 'chain_style.dart';

// ═══════════════════════════════════════════════════════════════════════════
//  فروشگاه سه‌بعدی و تور مجازی (Virtual Tour)
//  موتور رندر سبک بدون وابستگی خارجی با پرسپکتیو اول‌شخص، نورپردازی طبقات،
//  بسته‌بندی‌های متنوع کالاها، ایستگاه‌های تور مجازی روی کف و انعکاس محیط.
// ═══════════════════════════════════════════════════════════════════════════

const double _kNear = 0.12;
const double _kPL = 0.28; // ارتفاع پایه قفسه
const double _kRowH = 0.78; // ارتفاع هر طبقه
const double _kSign = 0.5; // ارتفاع تابلوی بالای غرفه
const double _kEye = 1.46;

// ─── ابعاد چیدمان بر اساس سبک فروشگاه (_applyLayout) ───
double _kUW = 3.4; // عرض هر غرفه
double _kUD = 0.9; // عمق هر غرفه
double _kRUnit = 8.5; // شعاع حلقه غرفه‌ها
double _kRWall = 10.5; // شعاع دیوارها
double _kCeil = 3.6;
double _kStopD = 2.9;
double _kRStop = 5.1;
int _kNWall = 24;
double _kStep = 15;
double _ap = 10.0;

void _applyLayout(ChainStyle s) {
  switch (s) {
    case ChainStyle.hyper:
      _kUW = 3.4;
      _kUD = 1.0;
      _kRUnit = 9.3;
      _kRWall = 11.8;
      _kCeil = 4.6;
      _kNWall = 8;
      _kStopD = 3.85;
      _kFog = const Color(0xFFC4CAD6);
      _kSkyTop = const Color(0xFF6F7C99);
      _kSkyBot = const Color(0xFFD3D9E6);
      _kGround = const Color(0xFF6B7384);
      _kVig = const Color(0x590A0E1E);
      _kTint = const Color(0x2A4C6FB0);
    case ChainStyle.jumbo:
      _kUW = 3.6;
      _kUD = 1.1;
      _kRUnit = 9.0;
      _kRWall = 11.2;
      _kCeil = 4.2;
      _kNWall = 16;
      _kStopD = 3.85;
      _kFog = const Color(0xFFF7E4C2);
      _kSkyTop = const Color(0xFFFFA24F);
      _kSkyBot = const Color(0xFFFFE9B8);
      _kGround = const Color(0xFFC98A4B);
      _kVig = const Color(0x40662200);
      _kTint = const Color(0x30FF9A2E);
    case ChainStyle.local:
      _kUW = 3.1;
      _kUD = 0.8;
      _kRUnit = 7.4;
      _kRWall = 9.4;
      _kCeil = 3.2;
      _kNWall = 12;
      _kStopD = 3.5;
      _kFog = const Color(0xFFE5CBA3);
      _kSkyTop = const Color(0xFFE0A869);
      _kSkyBot = const Color(0xFFFBE8C8);
      _kGround = const Color(0xFF8A6A47);
      _kVig = const Color(0x592A1405);
      _kTint = const Color(0x2EFFB45A);
    case ChainStyle.fresh:
      _kUW = 3.4;
      _kUD = 0.85;
      _kRUnit = 8.0;
      _kRWall = 10.4;
      _kCeil = 3.8;
      _kNWall = 6;
      _kStopD = 3.7;
      _kFog = const Color(0xFFD5E9F6);
      _kSkyTop = const Color(0xFF7FD0F5);
      _kSkyBot = const Color(0xFFE8F8FF);
      _kGround = const Color(0xFF8FB3CC);
      _kVig = const Color(0x330A2A4A);
      _kTint = const Color(0x2433D6B5);
  }
  _kRStop = _kRUnit - _kUD / 2 - _kStopD;
  _kStep = 360.0 / _kNWall;
  _ap = _kRWall * math.cos(math.pi / _kNWall);
}

// atmosphere — different for every chain (set in _applyLayout)
Color _kFog = const Color(0xFFCDD4E0);
Color _kSkyTop = const Color(0xFF8EC5F0);
Color _kSkyBot = const Color(0xFFDCEBFA);
Color _kGround = const Color(0xFF7C8493);
Color _kVig = const Color(0x4D0A0E1E);
Color _kTint = const Color(0x00000000);

double _clampD(double v, double a, double b) => v < a ? a : (v > b ? b : v);

int _a8(double a) {
  final v = (a * 255).round();
  return v < 0 ? 0 : (v > 255 ? 255 : v);
}

double _wrapA(double a) {
  while (a > math.pi) {
    a -= 2 * math.pi;
  }
  while (a < -math.pi) {
    a += 2 * math.pi;
  }
  return a;
}

Color _mixC(Color a, Color b, double t) => Color.lerp(a, b, t)!;

int _stableHash(String s) {
  var h = 2166136261;
  for (final r in s.runes) {
    h ^= r;
    h = (h * 16777619) & 0x7fffffff;
  }
  return h;
}

enum _PackShape { bottle, can, box, pouch, bag, jar }

_PackShape _packShapeFor(Product p) {
  final name = p.name;
  final em = p.emoji;
  if (name.contains('شیر') ||
      name.contains('دوغ') ||
      name.contains('نوشابه') ||
      name.contains('آب') ||
      name.contains('روغن') ||
      name.contains('سس') ||
      em == '🥛' ||
      em == '🧴' ||
      em == '🧃') {
    return _PackShape.bottle;
  }
  if (name.contains('کنسرو') ||
      name.contains('رب') ||
      name.contains('تن') ||
      em == '🥫' ||
      em == '🥤') {
    return _PackShape.can;
  }
  if (name.contains('چیپس') ||
      name.contains('پفک') ||
      name.contains('ماکارونی') ||
      name.contains('برنج') ||
      name.contains('شکر') ||
      name.contains('قند')) {
    return _PackShape.bag;
  }
  if (name.contains('عسل') ||
      name.contains('مربا') ||
      name.contains('ترشی') ||
      name.contains('ماست') ||
      em == '🍯') {
    return _PackShape.jar;
  }
  if (name.contains('قهوه') ||
      name.contains('چای') ||
      name.contains('بیسکویت') ||
      name.contains('کیک') ||
      name.contains('شکلات')) {
    return _PackShape.pouch;
  }
  return _PackShape.box;
}

class _P3 {
  final double x, y, z;
  const _P3(this.x, this.y, this.z);
}

class _Q {
  final double x, y, z;
  const _Q(this.x, this.y, this.z);
}

class _Poly {
  final List<Offset> pts;
  final double depth;
  const _Poly(this.pts, this.depth);
}

class _Spot {
  final Offset c;
  final double px;
  const _Spot(this.c, this.px);
}

class _Hit {
  final String id;
  final Rect r;
  const _Hit(this.id, this.r);
}

class _Fly {
  final String emoji;
  final Offset from;
  final double size;
  final double spin;
  double t = 0;
  _Fly(this.emoji, this.from, this.size, this.spin);
}

class _Pop {
  final Offset pos;
  double t = 0;
  _Pop(this.pos);
}

class _StockFx {
  final String id;
  final int delta;
  double t = 0;
  _StockFx(this.id, this.delta);
}

class TapResult {
  final String? productId;
  final int? unit;
  final bool openedDoor;
  const TapResult({this.productId, this.unit, this.openedDoor = false});
}

class _Unit {
  final int i;
  final Section sec;
  final double a;
  final double ca;
  final double sa;
  final double px;
  final double pz;
  final int rows;
  final double bt;
  final bool fridge;
  final bool freezer;

  _Unit._(this.i, this.sec, this.a, this.ca, this.sa, this.px, this.pz, this.rows,
      this.bt, this.fridge, this.freezer);

  factory _Unit(int i, Section sec) {
    final a = (-140.0 + 40.0 * i) * math.pi / 180.0;
    final rows = (sec.products.length + 2) ~/ 3;
    return _Unit._(
      i,
      sec,
      a,
      math.cos(a),
      math.sin(a),
      _kRUnit * math.sin(a),
      _kRUnit * math.cos(a),
      rows,
      _kPL + rows * _kRowH,
      sec.zone != Zone.shelf,
      sec.zone == Zone.freezer,
    );
  }

  _P3 w(double lx, double ly, double lz) =>
      _P3(px + lx * ca - lz * sa, ly, pz - lx * sa - lz * ca);

  double get stopX => _kRStop * sa;
  double get stopZ => _kRStop * ca;
}

class _StoreScene {
  final List<_Unit> units;
  final Chain chain;
  final ChainTheme theme;
  final String? fontFamily;

  // دوربین و تور مجازی
  double camX = 0, camY = _kEye, camZ = -14.5, camYaw = 0, camPitch = 0;
  int focus = 0;
  double lookYaw = 0, lookPitch = 0;
  bool dragging = false;
  double time = 0;
  bool intro = true;
  double introT = 0;
  double entrance = 0;
  double bob = 0;
  double speed = 0;
  double bump = 0;
  bool _flushed = false;
  double sway = 0;
  final List<double> doors;
  final List<_Fly> flies = [];
  final List<_Pop> pops = [];
  final List<_StockFx> stockFx = [];
  VoidCallback? onLanded;

  // نتیجه آخرین فریم
  final List<_Hit> hits = [];
  final Map<int, Rect> unitRects = {};
  final Map<int, Rect> hotspotRects = {};
  final Map<String, _Spot> spots = {};
  double _w = 390, _h = 600, _f = 300, _hx = 195, _hy = 270;

  final Paint _fp = Paint()
    ..style = PaintingStyle.fill
    ..isAntiAlias = true;
  final Paint _sp = Paint()
    ..style = PaintingStyle.stroke
    ..isAntiAlias = true;
  final Map<String, TextPainter> _tc = {};
  final Map<String, TextPainter> _ec = {};
  final Map<String, String> _price = {};

  _StoreScene(List<Section> sections, this.chain, this.theme, this.fontFamily, int startFocus)
      : units = _buildUnits(sections, theme.style),
        doors = List<double>.filled(sections.length, 0.0) {
    focus = startFocus;
    camZ = -(_ap + 4.0);
  }

  static List<_Unit> _buildUnits(List<Section> sections, ChainStyle style) {
    _applyLayout(style);
    return [for (var i = 0; i < sections.length; i++) _Unit(i, sections[i])];
  }

  // ───────────────────────── به‌روزرسانی حرکت و تور مجازی ─────────────────────────
  void update(double dt) {
    time += dt;
    if (!_flushed && time > 2.5) {
      _flushed = true;
      _tc.clear();
    }
    final u = units[focus];
    var tx = u.stopX;
    var tz = u.stopZ;
    if (intro) {
      introT += dt;
      if (camZ < -(_ap - 3.0)) {
        tx = 0;
        tz = -(_ap - 4.0);
      } else {
        intro = false;
      }
    } else {
      // مسیر قوسی نرم بین غرفه‌ها
      final goalDist = math.sqrt(math.pow(tx - camX, 2) + math.pow(tz - camZ, 2));
      if (goalDist > 3.2) {
        final curA = math.atan2(camX, camZ);
        final diffA = _wrapA(u.a - curA);
        final midA = _wrapA(curA + diffA * 0.45);
        final arcR = math.max(3.6, _kRStop * 0.76);
        tx = arcR * math.sin(midA);
        tz = arcR * math.cos(midA);
      }
    }

    final dx = tx - camX;
    final dz = tz - camZ;
    final dist = math.sqrt(dx * dx + dz * dz);
    var sp = math.min(dist * 2.5, intro ? 5.2 : 5.8);
    if (intro && dist > 0.5) sp = math.max(sp, 3.0);
    final step = math.min(sp * dt, dist);
    if (dist > 1e-4) {
      camX += dx / dist * step;
      camZ += dz / dist * step;
    }
    speed = dt > 0 ? step / dt : 0;

    if (!dragging) {
      lookYaw *= math.exp(-dt * 1.6);
      // کمی رو به بالا تا طبقات بالایی قفسه داخل کادر بمانند
      lookPitch += (-0.06 - lookPitch) * (1 - math.exp(-dt * 2.1));
    }
    final wantYaw = intro ? 0.0 : _wrapA(u.a + lookYaw);
    final dy = _wrapA(wantYaw - camYaw);
    final yr = math.min(dy.abs() * 3.2, 3.4) * (dy < 0 ? -1.0 : 1.0);
    camYaw = _wrapA(camYaw + yr * dt);
    camPitch += (lookPitch - camPitch) * (1 - math.exp(-dt * 8.5));
    sway += (yr * 13 - sway) * (1 - math.exp(-dt * 6));

    bob += speed * dt * 2.1;
    camY = _kEye + math.sin(bob) * 0.022 * math.min(1.0, speed / 2.2);

    final camR = math.sqrt(camX * camX + camZ * camZ);
    final et = camR > _ap - 1.3 ? 1.0 : 0.0;
    entrance += _clampD(et - entrance, -dt * 1.1, dt * 1.1);
    if (introT < 0.35 && intro) entrance = 0;

    final arrived = math.sqrt(math.pow(u.stopX - camX, 2) + math.pow(u.stopZ - camZ, 2)) < 0.95;
    for (var i = 0; i < units.length; i++) {
      final want = (units[i].fridge && i == focus && arrived && !intro) ? 1.0 : 0.0;
      doors[i] += _clampD(want - doors[i], -dt * 1.7, dt * 1.7);
    }

    if (bump > 0) bump = math.max(0.0, bump - dt * 2.8);
    for (final f in flies) {
      f.t += dt;
    }
    final landed = flies.where((f) => f.t >= _flyDur).toList();
    if (landed.isNotEmpty) {
      flies.removeWhere((f) => f.t >= _flyDur);
      for (final _ in landed) {
        bump = 1.0;
        pops.add(_Pop(_cartMouth()));
        onLanded?.call();
      }
    }
    for (final p in pops) {
      p.t += dt;
    }
    pops.removeWhere((p) => p.t > 0.8);
    for (final f in stockFx) {
      f.t += dt;
    }
    stockFx.removeWhere((f) => f.t > 1.05);
  }

  static const double _flyDur = 0.78;

  Offset _cartMouth() => Offset(_w / 2 + sway, _h - 58 + 6);

  void launch(String productId, String emoji) {
    final s = spots[productId];
    final from = s != null ? s.c : Offset(_w / 2, _h * 0.45);
    final size = s != null ? s.px : 44.0;
    final spin = (flies.length % 2 == 0 ? 1.0 : -1.0) * (2.2 + (flies.length % 3) * 0.6);
    flies.add(_Fly(emoji, from, size, spin));
  }

  // ───────────────────────── تعامل و لمس ─────────────────────────
  TapResult tap(Offset p) {
    final u = units[focus];
    final canPick = !u.fridge || doors[focus] > 0.55;
    if (canPick) {
      for (final h in hits) {
        if (h.r.contains(p)) return TapResult(productId: h.id);
      }
    }
    final r = unitRects[focus];
    if (u.fridge && r != null && r.contains(p) && doors[focus] <= 0.55) {
      return const TapResult(openedDoor: true);
    }
    // لمس نشانگر ایستگاه تور مجازی روی کف
    for (final entry in hotspotRects.entries) {
      if (entry.key != focus && entry.value.contains(p)) {
        return TapResult(unit: entry.key);
      }
    }
    // لمس مستقیم غرفه‌های دیگر
    int? best;
    var bestD = 1e9;
    unitRects.forEach((i, rect) {
      if (i == focus) return;
      if (rect.contains(p)) {
        final d = (rect.center - p).distance;
        if (d < bestD) {
          bestD = d;
          best = i;
        }
      }
    });
    if (best != null) return TapResult(unit: best);
    return const TapResult();
  }

  // ───────────────────────── پروجکشن سه‌بعدی ─────────────────────────
  _Q _cp(_P3 p) {
    final dx = p.x - camX;
    final dy = p.y - camY;
    final dz = p.z - camZ;
    final cy = math.cos(camYaw);
    final sy = math.sin(camYaw);
    final xc = dx * cy - dz * sy;
    final z1 = dx * sy + dz * cy;
    final cp = math.cos(camPitch);
    final sp = math.sin(camPitch);
    return _Q(xc, dy * cp - z1 * sp, z1 * cp + dy * sp);
  }

  Offset _sc(_Q q) => Offset(_hx + _f * q.x / q.z, _hy - _f * q.y / q.z);

  _Poly? _proj(List<_P3> pts) {
    final q = [for (final p in pts) _cp(p)];
    final out = <_Q>[];
    final n = q.length;
    for (var i = 0; i < n; i++) {
      final a = q[i];
      final b = q[(i + 1) % n];
      final ai = a.z >= _kNear;
      final bi = b.z >= _kNear;
      if (ai) out.add(a);
      if (ai != bi) {
        final t = (_kNear - a.z) / (b.z - a.z);
        out.add(_Q(a.x + (b.x - a.x) * t, a.y + (b.y - a.y) * t, _kNear));
      }
    }
    if (out.length < 3) return null;
    var d = 0.0;
    for (final o in out) {
      d += o.z;
    }
    return _Poly([for (final o in out) _sc(o)], d / out.length);
  }

  Color _fogc(Color c, double d) => _mixC(c, _kFog, _clampD((d - 5.5) / 16.5, 0.0, 0.52));

  Path _pathOf(List<Offset> pts) {
    final path = Path()..moveTo(pts[0].dx, pts[0].dy);
    for (var i = 1; i < pts.length; i++) {
      path.lineTo(pts[i].dx, pts[i].dy);
    }
    path.close();
    return path;
  }

  _Poly? _poly(Canvas c, List<_P3> pts, Color col, {double a = 1.0, bool noFog = false}) {
    final r = _proj(pts);
    if (r == null) return null;
    final cc = noFog ? col : _fogc(col, r.depth);
    _fp
      ..shader = null
      ..color = cc.withAlpha(_a8(a));
    c.drawPath(_pathOf(r.pts), _fp);
    return r;
  }

  void _line(Canvas c, _P3 a, _P3 b, Color col, double al, double wpx) {
    var qa = _cp(a);
    var qb = _cp(b);
    if (qa.z < _kNear && qb.z < _kNear) return;
    if (qa.z < _kNear) {
      final t = (_kNear - qa.z) / (qb.z - qa.z);
      qa = _Q(qa.x + (qb.x - qa.x) * t, qa.y + (qb.y - qa.y) * t, _kNear);
    }
    if (qb.z < _kNear) {
      final t = (_kNear - qb.z) / (qa.z - qb.z);
      qb = _Q(qb.x + (qa.x - qb.x) * t, qb.y + (qa.y - qb.y) * t, _kNear);
    }
    _sp
      ..shader = null
      ..color = col.withAlpha(_a8(al))
      ..strokeWidth = wpx;
    c.drawLine(_sc(qa), _sc(qb), _sp);
  }

  List<_P3> _circle(double r, int n, double y) => [
        for (var i = 0; i < n; i++)
          _P3(r * math.sin(i / n * 2 * math.pi), y, r * math.cos(i / n * 2 * math.pi)),
      ];

  _Poly? _uq(Canvas c, _Unit u, List<List<double>> p, Color col,
      {double a = 1.0, bool noFog = false}) {
    return _poly(c, [for (final v in p) u.w(v[0], v[1], v[2])], col, a: a, noFog: noFog);
  }

  // ───────────────────────── متن و ایموجی ─────────────────────────
  TextPainter _tp(String s, Color color, bool bold) {
    final key = '$s|$bold|${color.hashCode}';
    var t = _tc[key];
    if (t == null) {
      t = TextPainter(
        text: TextSpan(
          text: s,
          style: TextStyle(
            fontSize: 36,
            color: color,
            fontWeight: bold ? FontWeight.w800 : FontWeight.w500,
            fontFamily: fontFamily,
            height: 1.15,
          ),
        ),
        textDirection: TextDirection.rtl,
      )..layout();
      if (_tc.length > 600) _tc.clear();
      _tc[key] = t;
    }
    return t;
  }

  void _text(Canvas c, String s, Offset center, double px, Color color,
      {bool bold = true, double maxW = 1e9}) {
    if (px < 3) return;
    final t = _tp(s, color, bold);
    var k = px / 36.0;
    if (t.width * k > maxW) k = maxW / t.width;
    c.save();
    c.translate(center.dx, center.dy);
    c.scale(k, k);
    t.paint(c, Offset(-t.width / 2, -t.height / 2));
    c.restore();
  }

  void _emoji(Canvas c, String e, Offset center, double px, {double rot = 0, double alpha = 1}) {
    if (px < 2) return;
    var t = _ec[e];
    if (t == null) {
      t = TextPainter(
        text: TextSpan(text: e, style: const TextStyle(fontSize: 72, color: Color(0xFF000000))),
        textDirection: TextDirection.ltr,
      )..layout();
      _ec[e] = t;
    }
    final k = px / 72.0;
    c.save();
    c.translate(center.dx, center.dy);
    if (rot != 0) c.rotate(rot);
    c.scale(k, k);
    if (alpha < 0.97) {
      c.saveLayer(Rect.fromLTWH(-t.width, -t.height, t.width * 2, t.height * 2),
          Paint()..color = Color.fromARGB(_a8(alpha), 255, 255, 255));
    }
    t.paint(c, Offset(-t.width / 2, -t.height / 2));
    if (alpha < 0.97) c.restore();
    c.restore();
  }

  String _priceOf(Product p) => _price.putIfAbsent(p.id, () => Fa.money(p.price));

  double _slotX(int idx) {
    final col = idx % 3;
    final sw = (_kUW - 0.24) / 3;
    return (1 - col) * sw;
  }

  double _slotBase(_Unit u, int idx) {
    final r = idx ~/ 3;
    return _kPL + (u.rows - 1 - r) * _kRowH;
  }

  double get _slotW => (_kUW - 0.24) / 3;

  // ───────────────────────── نشان موجودی ─────────────────────────
  final Map<String, int> _seen = {};
  final Map<String, int> _delta = {};
  final Map<String, double> _chg = {};

  void _syncStock(LiveStore live) {
    live.shelf.forEach((id, n) {
      final old = _seen[id];
      if (old == null) {
        _seen[id] = n;
        return;
      }
      if (old != n) {
        final step = n - old;
        _delta[id] = step;
        _chg[id] = time;
        _seen[id] = n;
        final onShelf = focus >= 0 &&
            focus < units.length &&
            units[focus].sec.products.any((p) => p.id == id);
        if (onShelf) {
          stockFx.removeWhere((f) => f.id == id);
          stockFx.add(_StockFx(id, step));
        }
      }
    });
  }

  double _pulseOf(String id) {
    final t = _chg[id];
    if (t == null) return 0.0;
    final k = 1.0 - (time - t) / 1.5;
    return k < 0 ? 0.0 : k;
  }

  // ───────────────────────── کمک‌های سه‌بعدی ─────────────────────────
  void _box(Canvas c, double cx, double cz, double w, double d, double y0, double h, Color top,
      Color side) {
    final x0 = cx - w / 2, x1 = cx + w / 2, z0 = cz - d / 2, z1 = cz + d / 2, y1 = y0 + h;
    const blk = Color(0xFF000000);
    const wht = Color(0xFFFFFFFF);
    if (camX < x0) {
      _poly(c, [_P3(x0, y0, z0), _P3(x0, y0, z1), _P3(x0, y1, z1), _P3(x0, y1, z0)],
          _mixC(side, blk, 0.16));
    }
    if (camX > x1) {
      _poly(c, [_P3(x1, y0, z0), _P3(x1, y0, z1), _P3(x1, y1, z1), _P3(x1, y1, z0)],
          _mixC(side, wht, 0.08));
    }
    if (camZ < z0) {
      _poly(c, [_P3(x0, y0, z0), _P3(x1, y0, z0), _P3(x1, y1, z0), _P3(x0, y1, z0)], side);
    }
    if (camZ > z1) {
      _poly(c, [_P3(x0, y0, z1), _P3(x1, y0, z1), _P3(x1, y1, z1), _P3(x0, y1, z1)],
          _mixC(side, blk, 0.1));
    }
    if (camY > y1) {
      _poly(c, [_P3(x0, y1, z0), _P3(x1, y1, z0), _P3(x1, y1, z1), _P3(x0, y1, z1)], top);
    }
  }

  void _em3(Canvas c, String e, double x, double y, double z, double size) {
    final q = _cp(_P3(x, y, z));
    if (q.z < _kNear) return;
    _emoji(c, e, _sc(q), _f * size / q.z);
  }

  void _t3(Canvas c, String s, double x, double y, double z, double size, Color col,
      {double maxW = 1e9}) {
    final q = _cp(_P3(x, y, z));
    if (q.z < _kNear) return;
    _text(c, s, _sc(q), _f * size / q.z, col, maxW: maxW >= 1e9 ? 1e9 : _f * maxW / q.z);
  }

  List<_P3> _disc(double cx, double y, double cz, double r, int n) => [
        for (var i = 0; i < n; i++)
          _P3(cx + r * math.sin(i / n * 2 * math.pi), y, cz + r * math.cos(i / n * 2 * math.pi)),
      ];

  List<_P3> _wallRing(double y) => [
        for (var m = 0; m < _kNWall; m++)
          _P3(
            _kRWall * math.sin((180 + _kStep * (m - 0.5)) * math.pi / 180),
            y,
            _kRWall * math.cos((180 + _kStep * (m - 0.5)) * math.pi / 180),
          ),
      ];

  // ───────────────────────── رندر اصلی صحنه ─────────────────────────
  void paint(Canvas c, Size size, LiveStore live) {
    _w = size.width;
    _h = size.height;
    _f = _w * 0.78;
    _hx = _w / 2;
    // افق کمی بالاتر تا فاصلهٔ سبد تا قفسه بیشتر شود و طبقات بالا دیده شوند
    _hy = _h * 0.42;
    hits.clear();
    unitRects.clear();
    hotspotRects.clear();
    _syncStock(live);
    final prim = theme.primary;
    final style = theme.style;

    final horizon = _hy + _f * math.tan(camPitch);
    _fp
      ..shader = ui.Gradient.linear(
        const Offset(0, 0),
        Offset(0, math.max(horizon, 10.0)),
        [_kSkyTop, _kSkyBot],
      )
      ..color = const Color(0xFFFFFFFF);
    c.drawRect(Rect.fromLTWH(0, 0, _w, _h), _fp);
    _fp
      ..shader = null
      ..color = _kGround;
    c.drawRect(Rect.fromLTWH(0, horizon, _w, _h - horizon), _fp);
    _poly(c, _circle(70, 20, -0.001), _mixC(_kGround, const Color(0xFF000000), 0.05));

    final camR = math.sqrt(camX * camX + camZ * camZ);
    final inside = camR < _ap - 0.4;
    final Color fA, fB;
    switch (style) {
      case ChainStyle.hyper:
        fA = const Color(0xFF8D94A3);
        fB = const Color(0xFFBFC4CF);
      case ChainStyle.jumbo:
        fA = const Color(0xFFF2DDB4);
        fB = const Color(0xFFFFF4DC);
      case ChainStyle.local:
        fA = const Color(0xFFC79A66);
        fB = const Color(0xFFE2BE8C);
      case ChainStyle.fresh:
        fA = const Color(0xFFD6EFEA);
        fB = const Color(0xFFFAFFFE);
    }
    final fl = _proj(_wallRing(0));
    if (fl != null) {
      _fp
        ..shader = ui.Gradient.linear(Offset(0, horizon), Offset(0, _h), [fA, fB])
        ..color = const Color(0xFFFFFFFF);
      c.drawPath(_pathOf(fl.pts), _fp);
      _fp.shader = null;
    }
    _floorPattern(c);

    // مسیر راهروی تور مجازی
    final ringO = _circle(_kRStop + 1.35, 42, 0.003);
    final ringI = _circle(_kRStop - 1.35, 42, 0.003);
    for (var i = 0; i < 42; i++) {
      final j = (i + 1) % 42;
      _poly(c, [ringO[i], ringO[j], ringI[j], ringI[i]], prim, a: 0.065, noFog: true);
    }

    // ایستگاه‌های تور مجازی (Waypoints / Hotspots روی کف)
    _drawTourWaypoints(c);

    // سقف
    final ceilBase = switch (style) {
      ChainStyle.hyper => const Color(0xFF515867),
      ChainStyle.jumbo => const Color(0xFFFFE7A0),
      ChainStyle.local => const Color(0xFF7A5636),
      ChainStyle.fresh => const Color(0xFFF2FFFC),
    };
    _poly(c, _wallRing(_kCeil), ceilBase);
    _ceiling(c);

    final items = <_Item>[];
    final bias = inside ? 1000.0 : 0.0;
    for (var m = 0; m < _kNWall; m++) {
      final a0 = (180 + _kStep * (m - 0.5)) * math.pi / 180;
      final a1 = (180 + _kStep * (m + 0.5)) * math.pi / 180;
      final mid = (a0 + a1) / 2;
      final mx = _kRWall * math.sin(mid);
      final mz = _kRWall * math.cos(mid);
      final d = math.sqrt(math.pow(mx - camX, 2) + math.pow(mz - camZ, 2)) + bias;
      final mm = m;
      items.add(_Item(d, () => _wall(c, mm, a0, a1)));
    }
    for (final u in units) {
      final q = _cp(u.w(0, 1.2, 0));
      final cull = q.z < -1.5 || (q.z > 0 && q.x.abs() > q.z * 1.28 + 3.4);
      if (cull) continue;
      final d = math.sqrt(math.pow(u.px - camX, 2) + math.pow(u.pz - camZ, 2));
      items.add(_Item(d, () => _unit(c, u, live)));
    }

    final cz = -(_ap - 0.9);
    final counters = style == ChainStyle.local ? <double>[2.7] : <double>[-2.7, 2.7];
    for (var k = 0; k < counters.length; k++) {
      final cx = counters[k];
      final d = math.sqrt(math.pow(cx - camX, 2) + math.pow(cz - camZ, 2));
      final kk = k;
      items.add(_Item(d, () => _checkout(c, cx, cz, kk)));
    }
    items.sort((a, b) => b.d.compareTo(a.d));
    for (final it in items) {
      it.f();
    }

    // ambient colour grade of this chain
    _fp
      ..shader = null
      ..color = _kTint;
    c.drawRect(Rect.fromLTWH(0, 0, _w, _h), _fp);

    // وینیت سینمایی ملایم
    _fp
      ..shader = ui.Gradient.radial(
        Offset(_w / 2, _h * 0.5),
        _h * 0.88,
        [const Color(0x00000000), _kVig],
        const [0.4, 1.0],
      )
      ..color = const Color(0xFFFFFFFF);
    c.drawRect(Rect.fromLTWH(0, 0, _w, _h), _fp);
    _fp.shader = null;

    _drawCart(c, live);
    _drawFlies(c);
    _drawStockFx(c);
  }

  /// Big +1 / −1 rising off the product whose stock just changed.
  void _drawStockFx(Canvas c) {
    for (final f in stockFx) {
      final spot = spots[f.id];
      if (spot == null) continue;
      final u = (f.t / 1.05).clamp(0.0, 1.0);
      final fadeIn = u < 0.12 ? u / 0.12 : 1.0;
      final fadeOut = u > 0.5 ? (1 - u) / 0.5 : 1.0;
      final al = (fadeIn * fadeOut).clamp(0.0, 1.0);
      if (al < 0.04) continue;
      final up = f.delta > 0;
      final rise = 10 + 58 * u;
      final pos = Offset(spot.c.dx, spot.c.dy - spot.px * 0.42 - rise);
      final label = '${up ? '+' : '−'}${Fa.digits(f.delta.abs())}';
      final fs = math.max(18.0, math.min(30.0, spot.px * 0.46));
      final tp = _tp(label, const Color(0xFFFFFFFF), true);
      final tw = math.max(44.0, tp.width * (fs / 36.0) + 22);
      final th = fs + 12;
      final rect = Rect.fromCenter(center: pos, width: tw, height: th);
      final pop = u < 0.16 ? 0.72 + 0.28 * (u / 0.16) : 1.0;
      c.save();
      c.translate(pos.dx, pos.dy);
      c.scale(pop, pop);
      c.translate(-pos.dx, -pos.dy);
      _fp
        ..shader = null
        ..color = (up ? const Color(0xFF16A34A) : const Color(0xFFDC2626)).withAlpha(_a8(0.96 * al));
      c.drawRRect(RRect.fromRectAndRadius(rect, Radius.circular(th / 2)), _fp);
      c.saveLayer(
        rect.inflate(4),
        Paint()..color = Color.fromARGB(_a8(al), 255, 255, 255),
      );
      _text(c, label, pos, fs, const Color(0xFFFFFFFF), maxW: tw - 10);
      c.restore();
      c.restore();
    }
  }

  // ───────────────────────── ایستگاه‌های تور مجازی روی کف ─────────────────────────
  void _drawTourWaypoints(Canvas c) {
    final pulse = 0.5 + 0.5 * math.sin(time * 3.2);
    for (final u in units) {
      final q = _cp(_P3(u.stopX, 0.01, u.stopZ));
      if (q.z < 0.7) continue;
      final sc = _sc(q);
      final isCurrent = u.i == focus;
      final baseR = isCurrent ? 0.52 : 0.42 + 0.05 * pulse;

      // حلقه بیرونی و داخلی
      _poly(
        c,
        _disc(u.stopX, 0.005, u.stopZ, baseR + 0.14, 24),
        isCurrent ? theme.accent : const Color(0xFFFFFFFF),
        a: isCurrent ? 0.35 : 0.22,
        noFog: true,
      );
      _poly(
        c,
        _disc(u.stopX, 0.007, u.stopZ, baseR, 24),
        isCurrent ? theme.primary : const Color(0xFFFFFFFF),
        a: isCurrent ? 0.52 : 0.38,
        noFog: true,
      );
      _poly(
        c,
        _disc(u.stopX, 0.009, u.stopZ, baseR * 0.48, 20),
        isCurrent ? const Color(0xFFFFFFFF) : theme.primary,
        a: 0.85,
        noFog: true,
      );

      final rpx = math.max(18.0, _f * (baseR + 0.25) / q.z);
      hotspotRects[u.i] = Rect.fromCircle(center: sc, radius: rpx);
    }
  }

  // ───────────────────────── کف ─────────────────────────
  void _tileCells(Canvas c, double sz, Color col, double a, double inr) {
    final n = (inr / sz).ceil();
    for (var ix = -n; ix < n; ix++) {
      for (var iz = -n; iz < n; iz++) {
        if ((ix + iz) % 2 != 0) continue;
        final x0 = ix * sz, x1 = x0 + sz, z0 = iz * sz, z1 = z0 + sz;
        if (_out(x0, z0, inr) || _out(x1, z0, inr) || _out(x1, z1, inr) || _out(x0, z1, inr)) {
          continue;
        }
        _poly(c, [_P3(x0, 0.002, z0), _P3(x1, 0.002, z0), _P3(x1, 0.002, z1), _P3(x0, 0.002, z1)],
            col, a: a);
      }
    }
  }

  void _floorPattern(Canvas c) {
    final inr = _ap - 0.2;
    switch (theme.style) {
      case ChainStyle.hyper:
        _tileCells(c, 2.0, const Color(0xFF6F7788), 0.4, inr);
        _poly(c, [
          _P3(-0.45, 0.004, -(_ap - 0.1)),
          _P3(0.45, 0.004, -(_ap - 0.1)),
          const _P3(0.45, 0.004, -3.0),
          const _P3(-0.45, 0.004, -3.0),
        ], theme.primary, a: 0.55, noFog: true);
        // yellow safety walkway lines (warehouse look)
        for (final r in <double>[_kRStop + 1.35, _kRStop - 1.35]) {
          final ring = _circle(r, 48, 0.005);
          for (var i = 0; i < 48; i += 2) {
            _line(c, ring[i], ring[(i + 1) % 48], const Color(0xFFFFC107), 0.8, 2.5);
          }
        }
      case ChainStyle.jumbo:
        _tileCells(c, 1.6, const Color(0xFFFFB74D), 0.45, inr);
        // playful polka dots
        for (var ix = -5; ix <= 5; ix++) {
          for (var iz = -5; iz <= 5; iz++) {
            final x = ix * 2.4 + (iz.isOdd ? 1.2 : 0.0);
            final z = iz * 2.4;
            if (_out(x, z, inr - 0.5)) continue;
            _poly(c, _disc(x, 0.004, z, 0.34, 10), const Color(0xFFFFFFFF), a: 0.5);
          }
        }
      case ChainStyle.local:
        const bw = 0.55;
        final n = (inr / bw).floor();
        for (var i = -n; i < n; i++) {
          final x0 = i * bw, x1 = x0 + bw;
          final mx = math.max(x0.abs(), x1.abs());
          final zr = math.sqrt(math.max(0.0, inr * inr - mx * mx));
          if (zr < 0.5) continue;
          if (i.isOdd) {
            _poly(c, [_P3(x0, 0.002, -zr), _P3(x1, 0.002, -zr), _P3(x1, 0.002, zr), _P3(x0, 0.002, zr)],
                const Color(0xFF8E6238), a: 0.22);
          }
          _line(c, _P3(x0, 0.003, -zr), _P3(x0, 0.003, zr), const Color(0xFF6E4A28), 0.35, 1);
          for (var k = -zr + (i.isEven ? 0.0 : 0.9); k < zr; k += 1.8) {
            _line(c, _P3(x0, 0.003, k), _P3(x1, 0.003, k), const Color(0xFF6E4A28), 0.3, 1);
          }
        }
      case ChainStyle.fresh:
        _tileCells(c, 2.5, const Color(0xFFB4E3DA), 0.5, inr);
        // soft glowing rings on the floor
        for (final r in <double>[3.4, 3.55]) {
          final ring = _circle(r, 40, 0.005);
          for (var i = 0; i < 40; i++) {
            _line(c, ring[i], ring[(i + 1) % 40], const Color(0xFF39C6F0), 0.55, 2);
          }
        }
        for (final sx in <double>[-0.9, 0.9]) {
          _poly(c, [
            _P3(sx - 0.05, 0.004, -(_ap - 0.1)),
            _P3(sx + 0.05, 0.004, -(_ap - 0.1)),
            _P3(sx + 0.05, 0.004, -3.0),
            _P3(sx - 0.05, 0.004, -3.0),
          ], theme.primary, a: 0.5, noFog: true);
        }
    }
  }

  bool _out(double x, double z, double r) => x * x + z * z > r * r;

  // ───────────────────────── سقف ─────────────────────────
  void _ceiling(Canvas c) {
    final y = _kCeil - 0.02;
    final inr = _ap - 0.3;
    switch (theme.style) {
      case ChainStyle.hyper:
        for (var k = -10; k <= 10; k += 2) {
          final kd = k.toDouble();
          final zr = math.sqrt(math.max(0.0, inr * inr - kd * kd));
          _line(c, _P3(kd, y, -zr), _P3(kd, y, zr), const Color(0xFF4F5666), 0.9, 3);
          _line(c, _P3(-zr, y, kd), _P3(zr, y, kd), const Color(0xFF4F5666), 0.55, 2);
        }
        for (final u in units) {
          for (final off in <double>[0.3, 1.0]) {
            _uq(c, u, [
              [-1.5, y, off],
              [1.5, y, off],
              [1.5, y, off + 0.14],
              [-1.5, y, off + 0.14],
            ], const Color(0xFFFFFFFF), noFog: true);
          }
        }
        // hanging sale pennants across the hall
        for (final z0 in <double>[-4.0, 4.0]) {
          const n = 14;
          for (var i = 0; i < n; i++) {
            final xa = -7.0 + i * (14.0 / n), xb = xa + 14.0 / n;
            _poly(c, [_P3(xa, y - 0.5, z0), _P3(xb, y - 0.5, z0), _P3((xa + xb) / 2, y - 0.95, z0)],
                i.isEven ? theme.primary : const Color(0xFFFFFFFF), noFog: true);
          }
          _line(c, _P3(-7, y - 0.5, z0), _P3(7, y - 0.5, z0), const Color(0xFF3B4152), 1, 1.5);
        }
      case ChainStyle.jumbo:
        for (var k = -10; k <= 10; k += 2) {
          final kd = k.toDouble();
          final zr = math.sqrt(math.max(0.0, inr * inr - kd * kd));
          _line(c, _P3(kd, y, -zr), _P3(kd, y, zr), const Color(0xFFE8D8B8), 0.7, 1);
          _line(c, _P3(-zr, y, kd), _P3(zr, y, kd), const Color(0xFFE8D8B8), 0.7, 1);
        }
        for (final u in units) {
          _uq(c, u, [
            [-1.4, y, 0.2],
            [1.4, y, 0.2],
            [1.4, y, 1.7],
            [-1.4, y, 1.7],
          ], const Color(0xFFFFF1B8), noFog: true);
          _uq(c, u, [
            [-1.4, y, 0.2],
            [1.4, y, 0.2],
            [1.4, y, 0.3],
            [-1.4, y, 0.3],
          ], theme.primary, noFog: true);
        }
        // floating balloons
        const balloons = ['🎈', '🎈', '🎈', '🎈', '🎈', '🎈'];
        for (var i = 0; i < balloons.length; i++) {
          final a = i / balloons.length * 2 * math.pi + 0.4;
          final bx = 5.2 * math.sin(a), bz = 5.2 * math.cos(a);
          final by = _kCeil - 1.0 + 0.12 * math.sin(time * 1.4 + i);
          _line(c, _P3(bx, by - 0.2, bz), _P3(bx, by - 1.1, bz), const Color(0xFF8D6E63), 0.7, 1);
          _em3(c, balloons[i], bx, by, bz, 0.62);
        }
      case ChainStyle.local:
        for (var k = -9; k <= 9; k += 3) {
          final kd = k.toDouble();
          final zr = math.sqrt(math.max(0.0, inr * inr - kd * kd));
          _poly(c, [
            _P3(kd - 0.14, y, -zr),
            _P3(kd + 0.14, y, -zr),
            _P3(kd + 0.14, y, zr),
            _P3(kd - 0.14, y, zr),
          ], const Color(0xFF7B5636));
          _em3(c, '🌿', kd, _kCeil - 0.45, kd.toInt().isEven ? -3.2 : 3.6, 0.46);
        }
        for (final u in units) {
          final top = u.w(0, _kCeil, 1.1);
          final bot = u.w(0, _kCeil - 0.55, 1.1);
          _line(c, top, bot, const Color(0xFF3B2A1C), 0.9, 1.5);
          _uq(c, u, [
            [-0.08, _kCeil - 0.55, 1.1],
            [0.08, _kCeil - 0.55, 1.1],
            [0.3, _kCeil - 0.82, 1.1],
            [-0.3, _kCeil - 0.82, 1.1],
          ], const Color(0xFFE7A93B), noFog: true);
          _uq(c, u, [
            [-0.3, _kCeil - 0.82, 1.1],
            [0.3, _kCeil - 0.82, 1.1],
            [0.22, _kCeil - 0.86, 1.1],
            [-0.22, _kCeil - 0.86, 1.1],
          ], const Color(0xFFFFE9A8), noFog: true);
        }
      case ChainStyle.fresh:
        for (final u in units) {
          for (final off in <double>[-0.9, 0.0, 0.9]) {
            final ctr = u.w(off, y, 1.0);
            _poly(c, _disc(ctr.x, y - 0.002, ctr.z, 0.4, 10), const Color(0xFFDDEBFA), a: 0.6, noFog: true);
            _poly(c, _disc(ctr.x, y, ctr.z, 0.26, 10), const Color(0xFFFFFFFF), noFog: true);
          }
        }
        // cool LED rings
        for (final r in <double>[3.5, 6.6]) {
          final ring = _circle(r, 44, y - 0.01);
          for (var i = 0; i < 44; i++) {
            _line(c, ring[i], ring[(i + 1) % 44], const Color(0xFF7FE3FF), 0.95, 3);
          }
        }
    }
  }

  // ───────────────────────── صندوق فروش ─────────────────────────
  void _checkout(Canvas c, double cx, double cz, int k) {
    final st = theme.style;
    final body = st == ChainStyle.local
        ? const Color(0xFFB98A55)
        : _mixC(theme.primary, const Color(0xFF000000), 0.12);
    final topc = st == ChainStyle.local ? const Color(0xFFE2BE8C) : const Color(0xFFEFF1F5);
    _box(c, cx, cz, 1.9, 0.95, 0, 0.95, topc, body);
    _box(c, cx, cz, 1.2, 0.6, 0.95, 0.04, const Color(0xFF3A404E), const Color(0xFF2A2F3A));
    _box(c, cx + 0.72, cz, 0.28, 0.14, 0.99, 0.3, const Color(0xFF1E2230), const Color(0xFF2B3040));
    _em3(c, '🛍️', cx - 0.6, 1.2, cz, 0.3);
    final h = st == ChainStyle.hyper ? 2.55 : 2.35;
    _poly(c, [
      _P3(cx - 0.8, h, cz),
      _P3(cx + 0.8, h, cz),
      _P3(cx + 0.8, h + 0.38, cz),
      _P3(cx - 0.8, h + 0.38, cz),
    ], theme.primary);
    _t3(c, 'صندوق ${Fa.digits(k + 1)}', cx, h + 0.19, cz - 0.01, 0.2, const Color(0xFFFFFFFF),
        maxW: 1.4);
    _line(c, _P3(cx, h + 0.38, cz), _P3(cx, _kCeil, cz), const Color(0xFF6A7080), 0.9, 2);
  }

  // ───────────────────────── دیوار ─────────────────────────
  static const List<String> _banners = [
    'تازه و ارگانیک',
    'عطر نان تازه',
    'تنقلات خوشمزه',
    'همه‌چیز برای آشپزخانه',
    'لبنیات تازه',
    'نوشیدنی خنک',
    'گوشت و مرغ تازه',
    'ویژهٔ فریزر',
  ];

  int _bannerFor(int m) {
    final wallDeg = 180.0 + _kStep * m;
    var best = -1;
    var bestD = 1e9;
    for (var i = 0; i < units.length; i++) {
      final ud = -140.0 + 40.0 * i;
      var d = (ud - wallDeg) % 360.0;
      if (d > 180) d -= 360;
      d = d.abs();
      if (d < bestD) {
        bestD = d;
        best = i;
      }
    }
    return bestD <= math.max(21.0, _kStep / 2 + 1) ? best : -1;
  }

  void _wall(Canvas c, int m, double a0, double a1) {
    final x0 = _kRWall * math.sin(a0);
    final z0 = _kRWall * math.cos(a0);
    final x1 = _kRWall * math.sin(a1);
    final z1 = _kRWall * math.cos(a1);
    final style = theme.style;
    final prim = theme.primary;
    final acc = theme.accent;
    final even = m % 2 == 0;
    final Color base;
    switch (style) {
      case ChainStyle.hyper:
        base = even ? const Color(0xFF3C4250) : const Color(0xFF353B48);
      case ChainStyle.jumbo:
        base = even ? const Color(0xFFFFD54F) : const Color(0xFFFFCA28);
      case ChainStyle.local:
        base = even ? const Color(0xFFC77B5A) : const Color(0xFFBA6F50);
      case ChainStyle.fresh:
        base = even ? const Color(0xFFE3F8F3) : const Color(0xFFD2F0E9);
    }

    _P3 at(double t, double y) => _P3(x0 + (x1 - x0) * t, y, z0 + (z1 - z0) * t);
    _Poly? wq(double t0, double t1, double ya, double yb, Color col,
            {double a = 1.0, bool nf = false}) =>
        _poly(c, [at(t0, ya), at(t1, ya), at(t1, yb), at(t0, yb)], col, a: a, noFog: nf);

    if (m == 0) {
      final zz = _ap;
      final hw = _kRWall * math.sin(_kStep / 2 * math.pi / 180);
      final dh = style == ChainStyle.hyper
          ? 1.6
          : (style == ChainStyle.jumbo ? 1.4 : (style == ChainStyle.local ? 1.0 : 1.5));
      _Poly? q(double xa, double xb, double ya, double yb, Color col,
              {double a = 1.0, double z = 0.0}) =>
          _poly(
            c,
            [_P3(xa, ya, z), _P3(xb, ya, z), _P3(xb, yb, z), _P3(xa, yb, z)],
            col,
            a: a,
          );
      final wz = -zz;
      q(-hw, -dh, 0, _kCeil, base, z: wz);
      q(dh, hw, 0, _kCeil, base, z: wz);
      q(-dh, dh, 2.5, _kCeil, base, z: wz);
      q(-dh, dh, 2.5, 2.58, acc, z: wz);
      final slide = entrance * (dh * 0.5);
      final pz = wz + 0.05;
      final fr = style == ChainStyle.local ? const Color(0xFF7B5636) : const Color(0xFFB4BCC8);
      void panel(double xa, double xb) {
        q(xa, xb, 0, 2.5, const Color(0xFF96C8E6), a: 0.28, z: pz);
        q(xa, xa + 0.06, 0, 2.5, fr, z: pz);
        q(xb - 0.06, xb, 0, 2.5, fr, z: pz);
        q(xa, xb, 2.44, 2.5, fr, z: pz);
        q(xa, xb, 0, 0.06, fr, z: pz);
        q(xa, xb, 1.0, 1.04, fr, a: 0.8, z: pz);
        if (style == ChainStyle.hyper || style == ChainStyle.fresh) {
          q((xa + xb) / 2 - 0.02, (xa + xb) / 2 + 0.02, 0, 2.5, fr, a: 0.6, z: pz);
        }
      }

      panel(-dh - slide, -slide);
      panel(slide, dh + slide);
      final sTop = math.min(3.3, _kCeil - 0.05);
      q(-dh - 0.05, dh + 0.05, 2.62, sTop, prim, z: wz - 0.02);
      final qq = _cp(_P3(0, (2.62 + sTop) / 2, wz - 0.04));
      if (qq.z > _kNear) {
        _text(c, chain.name, _sc(qq), _f * 0.36 / qq.z, const Color(0xFFFFFFFF));
      }
      if (style == ChainStyle.local) {
        for (var k = 0; k < 6; k++) {
          final xa = -dh + k * (2 * dh / 6);
          final xb = xa + 2 * dh / 6;
          _poly(c, [
            _P3(xa, 2.62, wz - 0.03),
            _P3(xb, 2.62, wz - 0.03),
            _P3((xa + xb) / 2, 2.4, wz - 0.12),
          ], k.isEven ? prim : const Color(0xFFF5E6C8));
        }
      }
      return;
    }

    final ceil = _kCeil;
    wq(0, 1, 0, ceil, base);
    wq(0, 1, 0, 0.35, _mixC(prim, const Color(0xFFFFFFFF), 0.15));
    wq(0, 1, 0.35, 0.4, acc);
    wq(0, 1, ceil - 0.9, ceil - 0.75, _mixC(prim, const Color(0xFFFFFFFF), 0.1));

    final qm = _cp(at(0.5, 1.5));
    final near = qm.z > 0 && qm.z < 11;

    switch (style) {
      case ChainStyle.hyper:
        if (near) {
          for (var k = 1; k < 10; k++) {
            _line(c, at(k / 10, 0.4), at(k / 10, ceil - 0.9), const Color(0xFFB9BFCB), 0.7, 1);
          }
        }
        _line(c, at(0, ceil - 0.3), at(1, ceil - 0.3), const Color(0xFF7D8596), 1, 3);
        _line(c, at(0, ceil - 0.45), at(1, ceil - 0.45), const Color(0xFF9AA2B2), 1, 2);
      case ChainStyle.jumbo:
        for (var k = 0; k < 6; k++) {
          final ta = k / 6.0, tb = (k + 1) / 6.0;
          _poly(c, [at(ta, ceil - 0.75), at(tb, ceil - 0.75), at((ta + tb) / 2, ceil - 1.05)],
              k.isEven ? prim : acc);
        }
      case ChainStyle.local:
        if (near) {
          for (var r = 0; r < 9; r++) {
            final y = 0.45 + r * 0.25;
            _line(c, at(0, y), at(1, y), const Color(0xFF8A4A33), 0.45, 1);
            final off = r.isEven ? 0.0 : 0.5;
            for (var k = 0; k < 8; k++) {
              final t = (k + off) / 8.0;
              if (t <= 0 || t >= 1) continue;
              _line(c, at(t, y), at(t, y + 0.25), const Color(0xFF8A4A33), 0.4, 1);
            }
          }
        }
        wq(0, 1, ceil - 0.2, ceil, const Color(0xFF6E4A2C));
      case ChainStyle.fresh:
        if (!even) {
          wq(0.12, 0.88, 0.9, 2.5, const Color(0xFFA8D8F0), a: 0.5);
          wq(0.12, 0.88, 0.9, 0.95, const Color(0xFFFFFFFF));
          wq(0.12, 0.88, 2.45, 2.5, const Color(0xFFFFFFFF));
          wq(0.12, 0.16, 0.9, 2.5, const Color(0xFFFFFFFF));
          wq(0.84, 0.88, 0.9, 2.5, const Color(0xFFFFFFFF));
          wq(0.49, 0.51, 0.9, 2.5, const Color(0xFFFFFFFF), a: 0.9);
          wq(0.16, 0.5, 1.5, 1.9, const Color(0xFFFFFFFF), a: 0.25);
        }
    }

    // ── per-chain decoration: every store gets its own look ──
    switch (style) {
      case ChainStyle.hyper:
        for (var k = 0; k < 10; k++) {
          wq(k / 10, (k + 1) / 10, 0, 0.18,
              k.isEven ? const Color(0xFFFFC107) : const Color(0xFF2A2F3A));
        }
        wq(0, 0.02, 0, ceil, const Color(0xFF8E96A8));
        wq(0.98, 1, 0, ceil, const Color(0xFF8E96A8));
        wq(0.02, 0.98, 1.15, 1.2, const Color(0xFFFF8A3D), a: 0.8);
        wq(0.02, 0.98, 2.05, 2.1, const Color(0xFFFF8A3D), a: 0.8);
        wq(0.1, 0.9, ceil - 1.27, ceil - 1.22, const Color(0xFFFFFFFF), nf: true);
        if (near) {
          if (even) {
            wq(0.1, 0.9, 1.3, 2.0, prim);
            wq(0.1, 0.9, 1.3, 1.34, acc);
            wq(0.1, 0.9, 1.96, 2.0, acc);
            final sc = at(0.5, 1.65);
            _t3(c, chain.name, sc.x, sc.y, sc.z, 0.36, const Color(0xFFFFFFFF), maxW: 3.0);
          } else {
            wq(0.15, 0.85, 1.3, 2.0, acc);
            final sc = at(0.5, 1.65);
            _t3(c, 'قیمت عمده', sc.x, sc.y, sc.z, 0.3, const Color(0xFF2A2F3A), maxW: 2.6);
          }
        }
      case ChainStyle.jumbo:
        for (var k = 0; k < 12; k++) {
          wq(k / 12, (k + 0.5) / 12, 0.4, ceil - 0.9, const Color(0xFFFFFFFF), a: 0.5);
        }
        const gar = [Color(0xFFE91E63), Color(0xFF29B6F6), Color(0xFF8BC34A), Color(0xFFFFEB3B)];
        for (var k = 0; k < 8; k++) {
          final t0 = k / 8.0, t1 = (k + 1) / 8.0, tm = (t0 + t1) / 2;
          _poly(c, [
            at(t0, ceil - 1.3 - 0.16 * math.sin(math.pi * t0)),
            at(t1, ceil - 1.3 - 0.16 * math.sin(math.pi * t1)),
            at(tm, ceil - 1.62 - 0.16 * math.sin(math.pi * tm)),
          ], gar[k % gar.length]);
        }
        if (near && even) {
          final pts = <_P3>[];
          for (var i = 0; i < 16; i++) {
            final ang = i / 16 * 2 * math.pi;
            final r = i.isEven ? 1.0 : 0.62;
            pts.add(at(0.5 + 0.2 * r * math.cos(ang), 1.65 + 0.5 * r * math.sin(ang)));
          }
          _poly(c, pts, acc);
          final sc = at(0.5, 1.65);
          _t3(c, 'تخفیف', sc.x, sc.y, sc.z, 0.2, const Color(0xFFB71C1C), maxW: 1.2);
        }
      case ChainStyle.local:
        if (near) {
          for (var k = 0; k <= 8; k++) {
            final t = k / 8.0;
            final p0 = at(t, ceil - 0.5 - 0.22 * math.sin(math.pi * t));
            if (k < 8) {
              final t2 = (k + 1) / 8.0;
              _line(c, p0, at(t2, ceil - 0.5 - 0.22 * math.sin(math.pi * t2)),
                  const Color(0xFF3B2A1C), 0.9, 1);
            }
            final pb = _P3(p0.x, p0.y - 0.05, p0.z);
            _line(c, p0, pb, const Color(0xFFFFD166), 0.35, 13);
            _line(c, p0, pb, const Color(0xFFFFF4C2), 1, 5);
          }
          wq(0, 1, 0.4, 1.0, const Color(0xFF8A5E37));
          for (var k = 1; k < 10; k++) {
            _line(c, at(k / 10, 0.4), at(k / 10, 1.0), const Color(0xFF5E3B1E), 0.6, 1);
          }
          wq(0, 1, 1.0, 1.06, const Color(0xFF4A2E17));
          if (!even) {
            wq(0.18, 0.82, 1.3, 2.25, const Color(0xFF5E3B1E));
            wq(0.21, 0.79, 1.36, 2.19, const Color(0xFF2B3A33));
            final sc = at(0.5, 1.9);
            _t3(c, 'منوی امروز', sc.x, sc.y, sc.z, 0.26, const Color(0xFFF5E6C8), maxW: 2.0);
            final sd = at(0.5, 1.55);
            _t3(c, 'نان تازه • مربا • عسل', sd.x, sd.y, sd.z, 0.17, const Color(0xFFFFE0A3), maxW: 2.0);
          } else {
            wq(0.15, 0.85, 1.5, 1.56, const Color(0xFF5E3B1E));
            wq(0.15, 0.85, 2.1, 2.16, const Color(0xFF5E3B1E));
            const jars = ['🍯', '🫙', '🍅', '🧅'];
            for (var k = 0; k < jars.length; k++) {
              final jp = at(0.24 + k * 0.17, 1.75);
              _em3(c, jars[k], jp.x, jp.y, jp.z, 0.4);
              final jq = at(0.24 + k * 0.17, 2.35);
              _em3(c, jars[(k + 2) % 4], jq.x, jq.y, jq.z, 0.36);
            }
            final pb = at(0.08, 0.5);
            _em3(c, '🪴', pb.x, pb.y, pb.z, 0.7);
          }
        }
      case ChainStyle.fresh:
        wq(0, 1, ceil - 0.78, ceil - 0.74, const Color(0xFF7FE3FF), nf: true);
        wq(0, 1, 0.4, 0.43, const Color(0xFF7FE3FF), a: 0.7, nf: true);
        wq(0, 1, 0.43, 0.75, const Color(0xFF57C8D6), a: 0.28);
        if (near && even) {
          const g1 = Color(0xFF2E9E5B), g2 = Color(0xFF58C77F);
          wq(0.1, 0.9, 0.7, 2.3, const Color(0xFF1F7A45));
          for (var r = 0; r < 5; r++) {
            for (var k = 0; k < 7; k++) {
              final ta = 0.1 + 0.8 * k / 7, tb = 0.1 + 0.8 * (k + 0.8) / 7;
              final ya = 0.74 + r * 0.31;
              wq(ta, tb, ya, ya + 0.26, (r + k).isEven ? g1 : g2, a: 0.9);
            }
          }
        }
    }

    final bi = _bannerFor(m);
    if (bi >= 0) {
      final mx = (x0 + x1) / 2;
      final mz = (z0 + z1) / 2;
      final tx = (x1 - x0) / 2;
      final tz = (z1 - z0) / 2;
      const s = 0.8;
      final yb0 = ceil - 0.65;
      final yb1 = ceil - 0.1;
      final pa = _P3(mx - tx * s, yb0, mz - tz * s);
      final pb = _P3(mx + tx * s, yb0, mz + tz * s);
      final pc = _P3(mx + tx * s, yb1, mz + tz * s);
      final pd = _P3(mx - tx * s, yb1, mz - tz * s);
      _poly(c, [pa, pb, pc, pd], _mixC(prim, const Color(0xFF000000), 0.1));
      final qq = _cp(_P3(mx, (yb0 + yb1) / 2, mz));
      if (qq.z > _kNear) {
        _text(c, _banners[bi % _banners.length], _sc(qq), _f * 0.2 / qq.z, const Color(0xFFFFFFFF));
      }
    }
  }

  // ───────────────────────── بسته‌بندی واقعی کالا ─────────────────────────
  void _pack(Canvas c, Offset ctr, double px, Product p, double fade) {
    if (px < 7) return;
    final h = _stableHash(p.id);
    final hue = (h % 360).toDouble();
    final shape = _packShapeFor(p);

    final baseCol = HSLColor.fromAHSL(1, hue, 0.56, 0.56).toColor();
    final lightCol = HSLColor.fromAHSL(1, hue, 0.66, 0.76).toColor();
    final darkCol = HSLColor.fromAHSL(1, hue, 0.52, 0.34).toColor();

    final double w;
    final double hh;
    switch (shape) {
      case _PackShape.bottle:
        w = px * 0.74;
        hh = px * 1.38;
      case _PackShape.can:
        w = px * 0.84;
        hh = px * 1.02;
      case _PackShape.jar:
        w = px * 0.88;
        hh = px * 1.04;
      case _PackShape.bag:
        w = px * 1.08;
        hh = px * 1.24;
      case _PackShape.pouch:
        w = px * 0.96;
        hh = px * 1.16;
      case _PackShape.box:
        w = px * 1.02;
        hh = px * 1.22;
    }

    final bottomY = ctr.dy + px * 0.58;
    final bodyRect = Rect.fromLTWH(ctr.dx - w / 2, bottomY - hh, w, hh);

    // سایه تماس کالا روی طبقه
    _fp
      ..shader = null
      ..color = const Color(0xFF000000).withAlpha(_a8(0.28 * fade));
    c.drawOval(
      Rect.fromCenter(center: Offset(ctr.dx, bottomY + px * 0.02), width: w * 1.05, height: px * 0.16),
      _fp,
    );

    if (shape == _PackShape.bottle) {
      // بدنه بطری
      final shoulderY = bodyRect.top + hh * 0.28;
      final mainBody = Rect.fromLTRB(bodyRect.left, shoulderY, bodyRect.right, bodyRect.bottom);
      final bodyRR = RRect.fromRectAndRadius(mainBody, Radius.circular(w * 0.22));
      _fp.shader = ui.Gradient.linear(
        Offset(mainBody.left, ctr.dy),
        Offset(mainBody.right, ctr.dy),
        [lightCol.withAlpha(_a8(fade)), baseCol.withAlpha(_a8(fade)), darkCol.withAlpha(_a8(fade))],
        const [0.0, 0.42, 1.0],
      );
      c.drawRRect(bodyRR, _fp);
      _fp.shader = null;

      // گردن بطری
      final neckW = w * 0.42;
      final neckRect = Rect.fromLTWH(ctr.dx - neckW / 2, bodyRect.top + hh * 0.08, neckW, hh * 0.24);
      _fp.color = lightCol.withAlpha(_a8(0.85 * fade));
      c.drawRRect(RRect.fromRectAndRadius(neckRect, Radius.circular(neckW * 0.25)), _fp);

      // درپوش بطری
      final capW = neckW * 1.16;
      final capRect = Rect.fromLTWH(ctr.dx - capW / 2, bodyRect.top, capW, hh * 0.11);
      _fp.color = _mixC(theme.primary, const Color(0xFF111827), 0.2).withAlpha(_a8(fade));
      c.drawRRect(RRect.fromRectAndRadius(capRect, Radius.circular(capW * 0.2)), _fp);
    } else if (shape == _PackShape.can || shape == _PackShape.jar) {
      final rr = RRect.fromRectAndRadius(bodyRect, Radius.circular(w * 0.18));
      _fp.shader = ui.Gradient.linear(
        Offset(bodyRect.left, ctr.dy),
        Offset(bodyRect.right, ctr.dy),
        [lightCol.withAlpha(_a8(fade)), baseCol.withAlpha(_a8(fade)), darkCol.withAlpha(_a8(fade))],
        const [0.0, 0.45, 1.0],
      );
      c.drawRRect(rr, _fp);
      _fp.shader = null;

      // درپوش فلزی یا شیشه‌ای بالا و پایین
      final lidH = hh * 0.12;
      _fp.color = (shape == _PackShape.can ? const Color(0xFFD1D5DB) : const Color(0xFFF59E0B))
          .withAlpha(_a8(fade));
      c.drawRRect(
        RRect.fromRectAndRadius(
            Rect.fromLTWH(bodyRect.left + w * 0.03, bodyRect.top - lidH * 0.3, w * 0.94, lidH),
            Radius.circular(lidH * 0.4)),
        _fp,
      );
    } else if (shape == _PackShape.bag || shape == _PackShape.pouch) {
      final path = Path()
        ..moveTo(bodyRect.left + w * 0.06, bodyRect.top)
        ..lineTo(bodyRect.right - w * 0.06, bodyRect.top)
        ..quadraticBezierTo(bodyRect.right + w * 0.04, ctr.dy, bodyRect.right - w * 0.03, bodyRect.bottom)
        ..lineTo(bodyRect.left + w * 0.03, bodyRect.bottom)
        ..quadraticBezierTo(bodyRect.left - w * 0.04, ctr.dy, bodyRect.left + w * 0.06, bodyRect.top)
        ..close();
      _fp.shader = ui.Gradient.linear(
        Offset(bodyRect.left, bodyRect.top),
        Offset(bodyRect.right, bodyRect.bottom),
        [lightCol.withAlpha(_a8(fade)), baseCol.withAlpha(_a8(fade)), darkCol.withAlpha(_a8(fade))],
        const [0.0, 0.5, 1.0],
      );
      c.drawPath(path, _fp);
      _fp.shader = null;

      // دوخت بالای پاکت
      _fp.color = darkCol.withAlpha(_a8(0.6 * fade));
      c.drawRect(
        Rect.fromLTWH(bodyRect.left + w * 0.06, bodyRect.top, w * 0.88, hh * 0.08),
        _fp,
      );
    } else {
      // جعبه با لبه سه‌بعدی کناری
      final rr = RRect.fromRectAndRadius(bodyRect, Radius.circular(w * 0.11));
      _fp.shader = ui.Gradient.linear(
        Offset(bodyRect.left, bodyRect.top),
        Offset(bodyRect.right, bodyRect.bottom),
        [lightCol.withAlpha(_a8(fade)), baseCol.withAlpha(_a8(fade)), darkCol.withAlpha(_a8(fade))],
        const [0.0, 0.55, 1.0],
      );
      c.drawRRect(rr, _fp);
      _fp.shader = null;

      // وجه کناری تیره برای حس عمق جعبه
      _fp.color = darkCol.withAlpha(_a8(0.55 * fade));
      c.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(bodyRect.right - w * 0.15, bodyRect.top + hh * 0.02, w * 0.15, hh * 0.96),
          Radius.circular(w * 0.06),
        ),
        _fp,
      );
    }

    // لیبل سفید وسط بسته‌بندی
    final labelTop = bodyRect.top + hh * (shape == _PackShape.bottle ? 0.36 : 0.22);
    final labelH = hh * (shape == _PackShape.bottle ? 0.48 : 0.54);
    final labelRect = Rect.fromLTWH(bodyRect.left + w * 0.08, labelTop, w * 0.84, labelH);
    _fp.color = const Color(0xFFFFFFFF).withAlpha(_a8(0.32 * fade));
    c.drawRRect(RRect.fromRectAndRadius(labelRect, Radius.circular(w * 0.08)), _fp);

    // بازتاب نور براق در سمت چپ
    _fp.color = const Color(0xFFFFFFFF).withAlpha(_a8(0.34 * fade));
    c.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(bodyRect.left + w * 0.12, bodyRect.top + hh * 0.14, w * 0.1, hh * 0.72),
        Radius.circular(w * 0.05),
      ),
      _fp,
    );
  }

  // ───────────────────────── badge موجودی ─────────────────────────
  void _stockBadge(Canvas c, _Unit u, int idx, Product p, int left) {
    final lx = _slotX(idx);
    final base = _slotBase(u, idx);
    final q = _cp(u.w(lx, base + _kRowH - 0.15, _kUD / 2 - 0.02));
    if (q.z < _kNear) return;
    final sc = _sc(q);
    final hpx = _f * 0.15 / q.z;
    if (hpx < 9) return;
    final pulse = _pulseOf(p.id);
    final d = _delta[p.id] ?? 0;
    final Color col = left == 0
        ? const Color(0xFF6B7280)
        : (left <= 3
            ? const Color(0xFFEF4444)
            : (left <= 8 ? const Color(0xFFF59E0B) : const Color(0xFF22C55E)));
    final label = left == 0 ? 'ناموجود' : (left <= 3 ? 'فقط ${Fa.digits(left)}' : Fa.digits(left));
    final tp = _tp(label, const Color(0xFFFFFFFF), true);
    final k = hpx * 0.6 / 36.0;
    var wpx = tp.width * k + hpx * 0.9;
    final maxW = _f * _slotW * 0.95 / q.z;
    if (wpx > maxW) wpx = maxW;
    final s = 1.0 + 0.35 * pulse;
    final breathe = (left > 0 && left <= 3) ? 0.5 + 0.5 * math.sin(time * 5) : 0.0;
    c.save();
    c.translate(sc.dx, sc.dy);
    c.scale(s, s);
    final rr = RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset.zero, width: wpx, height: hpx), Radius.circular(hpx / 2));
    final glowA = pulse > 0 ? pulse * 0.6 : breathe * 0.35;
    if (glowA > 0) {
      final gc = pulse > 0 ? (d > 0 ? const Color(0xFF22C55E) : const Color(0xFFEF4444)) : col;
      _fp
        ..shader = null
        ..color = gc.withAlpha(_a8(glowA));
      c.drawRRect(rr.inflate(hpx * 0.28), _fp);
    }
    _fp
      ..shader = null
      ..color = const Color(0x55000000);
    c.drawRRect(rr.shift(Offset(0, hpx * 0.08)), _fp);
    _fp.color = col;
    c.drawRRect(rr, _fp);
    _sp
      ..shader = null
      ..color = const Color(0xFFFFFFFF)
      ..strokeWidth = math.max(1.0, hpx * 0.07);
    c.drawRRect(rr, _sp);
    _text(c, label, Offset.zero, hpx * 0.6, const Color(0xFFFFFFFF), maxW: wpx * 0.9);
    c.restore();
  }

  // ───────────────────────── غرفه و قفسه‌های واقعی ─────────────────────────
  void _unit(Canvas c, _Unit u, LiveStore live) {
    final dx = u.px - camX;
    final dz = u.pz - camZ;
    final dist = math.sqrt(dx * dx + dz * dz);
    final isFocus = u.i == focus;
    final near = dist < 8.5;
    final hw = _kUW / 2;
    final hd = _kUD / 2;
    final style = theme.style;

    Color back, side, boardTop, boardUnder, lip, plinth;
    if (u.fridge) {
      back = u.freezer ? const Color(0xFFD6E6FF) : const Color(0xFFCEEEFA);
      side = const Color(0xFFB2BECD);
      boardTop = const Color(0xFFEBF6FC);
      boardUnder = const Color(0xFFBED6E2);
      lip = const Color(0xFF78CDE6);
      plinth = const Color(0xFF586272);
    } else if (style == ChainStyle.local) {
      back = const Color(0xFFC49A74);
      side = const Color(0xFF9C7550);
      boardTop = const Color(0xFFDEBA8E);
      boardUnder = const Color(0xFF96704E);
      lip = const Color(0xFFB0845C);
      plinth = const Color(0xFF6E5038);
    } else if (style == ChainStyle.jumbo) {
      back = const Color(0xFFFFF3D6);
      side = const Color(0xFFFFB74D);
      boardTop = const Color(0xFFFFFFFF);
      boardUnder = const Color(0xFFEBC878);
      lip = theme.primary;
      plinth = const Color(0xFF784614);
    } else if (style == ChainStyle.fresh) {
      back = const Color(0xFFEEF7F2);
      side = const Color(0xFFBBDFFA);
      boardTop = const Color(0xFFFFFFFF);
      boardUnder = const Color(0xFFC8E0F4);
      lip = theme.primary;
      plinth = const Color(0xFF3C6082);
    } else {
      back = const Color(0xFFE8ECF3);
      side = const Color(0xFFAEB7C6);
      boardTop = const Color(0xFFD2D8E3);
      boardUnder = const Color(0xFFA0A8B8);
      lip = theme.primary;
      plinth = const Color(0xFF464E5E);
    }

    // سایه محیطی کف قفسه
    _uq(c, u, [
      [-hw - 0.3, 0.004, -hd - 0.1],
      [hw + 0.3, 0.004, -hd - 0.1],
      [hw + 0.3, 0.004, hd + 0.42],
      [-hw - 0.3, 0.004, hd + 0.42],
    ], const Color(0xFF0F172A), a: isFocus ? 0.28 : 0.20, noFog: true);

    // پایه فلزی/چوبی با نوار محافظ
    _uq(c, u, [
      [-hw, 0.0, hd],
      [hw, 0.0, hd],
      [hw, _kPL, hd],
      [-hw, _kPL, hd],
    ], plinth);
    _uq(c, u, [
      [-hw, 0.04, hd + 0.004],
      [hw, 0.04, hd + 0.004],
      [hw, 0.08, hd + 0.004],
      [-hw, 0.08, hd + 0.004],
    ], _mixC(plinth, const Color(0xFFFFFFFF), 0.25));

    // دیواره پشت و کناره‌ها
    _uq(c, u, [
      [-hw, _kPL, -hd],
      [hw, _kPL, -hd],
      [hw, u.bt, -hd],
      [-hw, u.bt, -hd],
    ], back);
    _uq(c, u, [
      [-hw, 0.0, -hd],
      [-hw, 0.0, hd],
      [-hw, u.bt, hd],
      [-hw, u.bt, -hd],
    ], _mixC(side, const Color(0xFF000000), 0.10));
    _uq(c, u, [
      [hw, 0.0, -hd],
      [hw, 0.0, hd],
      [hw, u.bt, hd],
      [hw, u.bt, -hd],
    ], _mixC(side, const Color(0xFFFFFFFF), 0.12));

    // طبقه‌ها + نور مخفی زیر طبقه و سایه عمق
    for (var k = 0; k <= u.rows; k++) {
      final y = _kPL + k * _kRowH;
      final topVisible = camY > y;
      _uq(c, u, [
        [-hw, y, -hd],
        [hw, y, -hd],
        [hw, y, hd],
        [-hw, y, hd],
      ], topVisible ? boardTop : boardUnder, a: u.fridge ? 0.82 : 1.0);

      if (k > 0) {
        // سایه عمق زیر طبقه روی دیواره پشتی
        _uq(c, u, [
          [-hw, y - 0.18, -hd + 0.004],
          [hw, y - 0.18, -hd + 0.004],
          [hw, y, -hd + 0.004],
          [-hw, y, -hd + 0.004],
        ], const Color(0xFF000000), a: 0.16, noFog: true);

        // نوار نور مخفی LED زیر لبه طبقه
        final ledColor = u.fridge
            ? const Color(0xFFE0F7FF)
            : (isFocus ? const Color(0xFFFFFBEB) : const Color(0xFFFFFFFF));
        _uq(c, u, [
          [-hw + 0.08, y - 0.025, hd - 0.22],
          [hw - 0.08, y - 0.025, hd - 0.22],
          [hw - 0.08, y - 0.025, hd - 0.06],
          [-hw + 0.08, y - 0.025, hd - 0.06],
        ], ledColor, a: u.fridge ? 0.92 : (isFocus ? 0.72 : 0.42), noFog: true);
      }
    }

    if (style == ChainStyle.local && near) {
      for (var k = 1; k < 8; k++) {
        final x = -hw + k * (_kUW / 8);
        _line(c, u.w(x, _kPL, -hd + 0.01), u.w(x, u.bt, -hd + 0.01), const Color(0xFF7A5634), 0.5, 1);
      }
    }
    if (isFocus && !u.fridge) {
      for (var r = 0; r < u.rows; r++) {
        for (var i = 0; i < 9; i++) {
          final q = _cp(u.w(-hw + 0.2 + i * (_kUW - 0.4) / 8, _kPL + r * _kRowH + _kRowH * 0.8, -hd + 0.01));
          if (q.z < _kNear) continue;
          _fp
            ..shader = null
            ..color = const Color(0x2E000000);
          c.drawCircle(_sc(q), math.max(1.0, _f * 0.011 / q.z), _fp);
        }
      }
    }
    if (u.fridge) {
      for (var k = 1; k <= u.rows; k++) {
        final y = _kPL + k * _kRowH - 0.05;
        _uq(c, u, [
          [-hw + 0.05, y, -hd],
          [hw - 0.05, y, -hd],
          [hw - 0.05, y + 0.05, -hd],
          [-hw + 0.05, y + 0.05, -hd],
        ], const Color(0xFF8FEAFF), a: 0.72, noFog: true);
      }
    }

    final isCrate = u.sec.id == 'veg' || u.sec.id == 'bakery';
    final Color crateC, crateD;
    switch (style) {
      case ChainStyle.hyper:
        crateC = const Color(0xFFB8BEC9);
        crateD = const Color(0xFF7D8596);
      case ChainStyle.jumbo:
        crateC = const Color(0xFFFFA726);
        crateD = const Color(0xFFC96F10);
      case ChainStyle.local:
        crateC = const Color(0xFFD9B26F);
        crateD = const Color(0xFF8A6440);
      case ChainStyle.fresh:
        crateC = const Color(0xFFF4F8FC);
        crateD = const Color(0xFFA9C2D8);
    }

    // چیدمان کالاها از عقب به جلو با انحراف جزئی طبیعی
    final prods = u.sec.products;
    final maxCopies = near ? 3 : 1;
    final esize = math.min(0.38, _kRowH * 0.52);
    for (var j = maxCopies - 1; j >= 0; j--) {
      for (var idx = 0; idx < prods.length; idx++) {
        final p = prods[idx];
        final left = live.shelf[p.id] ?? 0;
        if (left <= j) continue;
        final ph = _stableHash('${p.id}-$j');
        final microX = ((ph % 11) - 5) * 0.008;
        final microZ = ((ph % 7) - 3) * 0.006;
        final lx = _slotX(idx) + microX;
        final base = _slotBase(u, idx);
        final lz = hd - 0.34 - j * 0.2 + microZ;
        final jx = j == 1 ? -0.075 : (j == 2 ? 0.068 : 0.0);
        final q = _cp(u.w(lx + jx, base + 0.02 + (isCrate ? 0.1 : 0.0) + esize / 2, lz));
        if (q.z < _kNear) continue;
        final sc = _sc(q);
        final px = _f * esize / q.z * 0.90;

        _uq(c, u, [
          [lx + jx - 0.2, base + 0.004, lz - 0.14],
          [lx + jx + 0.2, base + 0.004, lz - 0.14],
          [lx + jx + 0.2, base + 0.004, lz + 0.14],
          [lx + jx - 0.2, base + 0.004, lz + 0.14],
        ], const Color(0xFF000000), a: 0.18, noFog: true);

        final fade = _clampD((q.z - 5.5) / 16.5, 0.0, 0.45);
        if (!isCrate) _pack(c, sc, px, p, 1 - fade * 0.8);
        _emoji(
          c,
          p.emoji,
          sc.translate(0, isCrate ? 0 : -px * 0.02),
          px * (isCrate ? 1.02 : 0.72),
          alpha: 1 - fade * 0.8,
        );
        if (j == 0) spots[p.id] = _Spot(sc, px);
      }
    }

    if (isCrate && near) {
      for (var idx = 0; idx < prods.length; idx++) {
        final lx = _slotX(idx);
        final base = _slotBase(u, idx);
        final cw = _slotW * 0.46;
        _uq(c, u, [
          [lx - cw, base + 0.004, hd - 0.03],
          [lx + cw, base + 0.004, hd - 0.03],
          [lx + cw, base + 0.2, hd - 0.03],
          [lx - cw, base + 0.2, hd - 0.03],
        ], crateC);
        for (final yy in <double>[0.06, 0.12]) {
          _uq(c, u, [
            [lx - cw, base + yy, hd - 0.025],
            [lx + cw, base + yy, hd - 0.025],
            [lx + cw, base + yy + 0.025, hd - 0.025],
            [lx - cw, base + yy + 0.025, hd - 0.025],
          ], crateD);
        }
        _uq(c, u, [
          [lx - cw, base + 0.17, hd - 0.025],
          [lx + cw, base + 0.17, hd - 0.025],
          [lx + cw, base + 0.2, hd - 0.025],
          [lx - cw, base + 0.2, hd - 0.025],
        ], crateD);
      }
    }

    if (!u.fridge) {
      for (final px0 in <double>[-_slotW / 2, _slotW / 2]) {
        _uq(c, u, [
          [px0 - 0.022, 0.0, hd + 0.005],
          [px0 + 0.022, 0.0, hd + 0.005],
          [px0 + 0.022, u.bt, hd + 0.005],
          [px0 - 0.022, u.bt, hd + 0.005],
        ], _mixC(plinth, const Color(0xFFFFFFFF), 0.25));
      }
    }

    // لبه طبقه‌ها: تختهٔ ضخیم‌تر با پیشانی جلو و نوار قیمت
    for (var k = 0; k <= u.rows; k++) {
      final y = _kPL + k * _kRowH;
      _uq(c, u, [
        [-hw, y - 0.11, hd],
        [hw, y - 0.11, hd],
        [hw, y, hd],
        [-hw, y, hd],
      ], lip);
      _uq(c, u, [
        [-hw, y - 0.045, hd + 0.045],
        [hw, y - 0.045, hd + 0.045],
        [hw, y, hd + 0.045],
        [-hw, y, hd + 0.045],
      ], _mixC(lip, const Color(0xFFFFFFFF), 0.22));
      _uq(c, u, [
        [-hw, y - 0.012, hd + 0.048],
        [hw, y - 0.012, hd + 0.048],
        [hw, y, hd + 0.048],
        [-hw, y, hd + 0.048],
      ], const Color(0xFFFFFFFF), a: 0.5, noFog: true);
    }

    final upr = u.fridge ? const Color(0xFF96A0B0) : _mixC(side, const Color(0xFFFFFFFF), 0.06);
    _uq(c, u, [
      [-hw, 0.0, hd],
      [-hw + 0.09, 0.0, hd],
      [-hw + 0.09, u.bt + _kSign, hd],
      [-hw, u.bt + _kSign, hd],
    ], upr);
    _uq(c, u, [
      [hw - 0.09, 0.0, hd],
      [hw, 0.0, hd],
      [hw, u.bt + _kSign, hd],
      [hw - 0.09, u.bt + _kSign, hd],
    ], upr);

    // برچسب قیمت روی ریل طبقه
    if (near) {
      for (var idx = 0; idx < prods.length; idx++) {
        final p = prods[idx];
        final lx = _slotX(idx);
        final base = _slotBase(u, idx);
        final q = _cp(u.w(lx, base - 0.07, hd + 0.05));
        if (q.z < _kNear) continue;
        final sc = _sc(q);
        final wpx = _f * _slotW * 0.90 / q.z;
        final hpx = _f * 0.142 / q.z;
        if (hpx < 8) continue;
        final rr = RRect.fromRectAndRadius(
            Rect.fromCenter(center: sc, width: wpx, height: hpx), Radius.circular(hpx * 0.28));
        _fp
          ..shader = null
          ..color = const Color(0xF5FFFFFF);
        c.drawRRect(rr, _fp);
        _sp
          ..shader = null
          ..color = theme.primary.withAlpha(80)
          ..strokeWidth = 1.0;
        c.drawRRect(rr, _sp);
        final left = live.shelf[p.id] ?? 0;
        final pulse = _pulseOf(p.id);
        final d = _delta[p.id] ?? 0;
        final label = left == 0
            ? '${p.name} · تمام'
            : '${p.name}  ${Fa.digits(left)}  ${_priceOf(p)}';
        final col = left == 0
            ? const Color(0xFFDC3C50)
            : (pulse > 0.05
                ? (d > 0 ? const Color(0xFF15803D) : const Color(0xFFDC2626))
                : const Color(0xFF1E2234));
        _text(
          c,
          label,
          sc,
          math.min(hpx * 0.62, wpx * 0.13),
          col,
          maxW: wpx * 0.94,
        );
      }
    }

    if (near) {
      for (var idx = 0; idx < prods.length; idx++) {
        _stockBadge(c, u, idx, prods[idx], live.shelf[prods[idx].id] ?? 0);
      }
    }

    final fr = _proj([
      u.w(-hw, 0, hd),
      u.w(hw, 0, hd),
      u.w(hw, u.bt + _kSign, hd),
      u.w(-hw, u.bt + _kSign, hd),
    ]);
    if (fr != null) {
      var x0 = 1e9, y0 = 1e9, x1 = -1e9, y1 = -1e9;
      for (final p in fr.pts) {
        x0 = math.min(x0, p.dx);
        y0 = math.min(y0, p.dy);
        x1 = math.max(x1, p.dx);
        y1 = math.max(y1, p.dy);
      }
      unitRects[u.i] = Rect.fromLTRB(x0, y0, x1, y1);
    }

    // درهای شیشه‌ای یخچال
    if (u.fridge) {
      final open = doors[u.i];
      final th = open * 1.6;
      final gc = u.freezer ? const Color(0xFFAACDFF) : const Color(0xFFA0E1F5);
      void door(double hinge, double sgn) {
        _P3 edge(double s, double y) =>
            u.w(hinge + sgn * s * math.cos(th), y, hd + s * math.sin(th));
        const t = _kPL + 0.04;
        final tp = u.bt - 0.02;
        final hwid = hw;
        _poly(c, [edge(0, t), edge(hwid, t), edge(hwid, tp), edge(0, tp)], gc, a: 0.34 - open * 0.1);
        _poly(c, [edge(0, t), edge(hwid, t), edge(hwid, t + 0.35), edge(0, t + 0.35)],
            const Color(0xFFFFFFFF),
            a: 0.22 * (1 - open * 0.5));
        const fc = Color(0xFFC8D0DC);
        const bw = 0.06;
        _poly(c, [edge(0, t), edge(hwid, t), edge(hwid, t + bw), edge(0, t + bw)], fc);
        _poly(c, [edge(0, tp - bw), edge(hwid, tp - bw), edge(hwid, tp), edge(0, tp)], fc);
        _poly(c, [edge(0, t), edge(0.06, t), edge(0.06, tp), edge(0, tp)], fc);
        _poly(c, [edge(hwid - 0.06, t), edge(hwid, t), edge(hwid, tp), edge(hwid - 0.06, tp)], fc);
        final hy0 = (t + tp) / 2 - 0.35;
        final hy1 = (t + tp) / 2 + 0.35;
        _poly(c, [
          edge(hwid - 0.16, hy0),
          edge(hwid - 0.12, hy0),
          edge(hwid - 0.12, hy1),
          edge(hwid - 0.16, hy1),
        ], const Color(0xFF5A6272));
      }

      door(-hw, 1.0);
      door(hw, -1.0);

      if (open > 0.05 && near) {
        final q = _cp(u.w(0, _kPL + 0.1, hd + 0.2));
        if (q.z > _kNear) {
          final s = _sc(q);
          for (var i = 0; i < 5; i++) {
            final ph = (time * 0.35 + i / 5) % 1.0;
            final mx = s.dx + math.sin(i * 2.3 + time) * (_f * 0.5) / q.z;
            final my = s.dy - ph * (_f * 0.25) / q.z + (_f * 0.1) / q.z;
            final rr = _f * (0.5 + 0.2 * (i % 3)) / q.z;
            final al = 0.3 * open * math.sin(math.pi * ph);
            _fp
              ..shader = ui.Gradient.radial(
                Offset(mx, my),
                rr,
                [Color.fromARGB(_a8(al), 255, 255, 255), const Color(0x00FFFFFF)],
              )
              ..color = const Color(0xFFFFFFFF);
            c.drawCircle(Offset(mx, my), rr, _fp);
          }
          _fp.shader = null;
        }
      }
    }

    // تابلوی بالای غرفه
    const sy0 = 0.0;
    final s0 = u.bt + sy0;
    final s1 = u.bt + _kSign;
    if (u.fridge) {
      _uq(c, u, [
        [-hw, s0, hd + 0.02],
        [hw, s0, hd + 0.02],
        [hw, s1, hd + 0.02],
        [-hw, s1, hd + 0.02],
      ], const Color(0xFF05121C));
      _uq(c, u, [
        [-hw, s0, hd + 0.025],
        [hw, s0, hd + 0.025],
        [hw, s0 + 0.04, hd + 0.025],
        [-hw, s0 + 0.04, hd + 0.025],
      ], u.freezer ? const Color(0xFF60A5FA) : const Color(0xFF00C2FF));
    } else {
      _uq(c, u, [
        [-hw, s0, hd + 0.02],
        [hw, s0, hd + 0.02],
        [hw, s1, hd + 0.02],
        [-hw, s1, hd + 0.02],
      ], theme.primary);
      _uq(c, u, [
        [-hw, s0, hd + 0.025],
        [hw, s0, hd + 0.025],
        [hw, s0 + 0.06, hd + 0.025],
        [-hw, s0 + 0.06, hd + 0.025],
      ], theme.accent);
    }
    final tq = _cp(u.w(0, (s0 + s1) / 2 + 0.02, hd + 0.03));
    if (tq.z > _kNear) {
      _text(c, u.sec.title, _sc(tq), _f * 0.27 / tq.z,
          u.fridge ? const Color(0xFF5CE1FF) : const Color(0xFFFFFFFF));
      final e = _cp(u.w(hw - 0.35, (s0 + s1) / 2 + 0.02, hd + 0.03));
      if (e.z > _kNear) {
        _emoji(c, u.sec.products[0].emoji, _sc(e), _f * 0.3 / e.z * 0.88);
      }
    }

    // ناحیه لمس کالاها (فقط غرفه فعلی)
    if (isFocus) {
      for (var idx = 0; idx < prods.length; idx++) {
        final p = prods[idx];
        final lx = _slotX(idx);
        final base = _slotBase(u, idx);
        final sw = _slotW * 0.46;
        final corners = <_Q>[
          _cp(u.w(lx - sw, base, hd - 0.1)),
          _cp(u.w(lx + sw, base, hd - 0.1)),
          _cp(u.w(lx + sw, base + _kRowH - 0.08, hd - 0.1)),
          _cp(u.w(lx - sw, base + _kRowH - 0.08, hd - 0.1)),
        ];
        var bad = false;
        for (final q in corners) {
          if (q.z < _kNear) bad = true;
        }
        if (bad) continue;
        var x0 = 1e9, y0 = 1e9, x1 = -1e9, y1 = -1e9;
        for (final q in corners) {
          final o = _sc(q);
          x0 = math.min(x0, o.dx);
          y0 = math.min(y0, o.dy);
          x1 = math.max(x1, o.dx);
          y1 = math.max(y1, o.dy);
        }
        final r = Rect.fromLTRB(x0, y0, x1, y1);
        hits.add(_Hit(p.id, r));
        final qty = live.cart[p.id] ?? 0;
        if (qty > 0) {
          final b = Offset(r.right - 8, r.top + 8);
          _fp
            ..shader = null
            ..color = const Color(0xFF22C55E);
          c.drawCircle(b, 9.5, _fp);
          _sp
            ..shader = null
            ..color = const Color(0xFFFFFFFF)
            ..strokeWidth = 1.4;
          c.drawCircle(b, 9.5, _sp);
          _text(c, Fa.digits(qty), b, 12, const Color(0xFFFFFFFF));
        }
      }
    }
  }

  // ───────────────────────── سبد خرید روی صفحه ─────────────────────────
  void _drawCart(Canvas c, LiveStore live) {
    final cx = _w / 2 + sway;
    // کمی پایین‌تر تا روی طبقات قفسه نیفتد
    final top = _h - 58;
    const bw = 146.0;
    const bb = 100.0;
    const bh = 44.0;
    final b = bump * bump;
    final prim = theme.primary;

    c.save();
    c.translate(cx, top + bh);
    c.scale(1 + b * 0.05, 1 - b * 0.10);
    c.translate(-cx, -(top + bh));

    _fp
      ..shader = null
      ..color = const Color(0x40000000);
    c.drawOval(Rect.fromCenter(center: Offset(cx, top + bh + 16), width: bw, height: 16), _fp);
    for (final sx in <double>[-1.0, 1.0]) {
      final p = Offset(cx + sx * (bb / 2 - 10), top + bh + 8);
      _fp.color = const Color(0xFF2A2F3F);
      c.drawCircle(p, 8, _fp);
      _fp.color = const Color(0xFF9AA3B5);
      c.drawCircle(p, 3, _fp);
    }
    final handle = Path()
      ..moveTo(cx - bw / 2 + 3, top + 4)
      ..cubicTo(cx - bw / 2 - 16, top - 2, cx - bw / 2 - 16, top - 20, cx - bw / 2 - 2, top - 24)
      ..lineTo(cx + bw / 2 + 2, top - 24)
      ..cubicTo(cx + bw / 2 + 16, top - 20, cx + bw / 2 + 16, top - 2, cx + bw / 2 - 3, top + 4);
    _sp
      ..shader = null
      ..color = const Color(0xFFB8C0CE)
      ..strokeWidth = 5
      ..strokeCap = StrokeCap.round;
    c.drawPath(handle, _sp);
    _sp.strokeCap = StrokeCap.butt;

    final inner = Path()
      ..moveTo(cx - bw / 2, top)
      ..lineTo(cx + bw / 2, top)
      ..lineTo(cx + bb / 2, top + bh)
      ..lineTo(cx - bb / 2, top + bh)
      ..close();
    _fp.color = const Color(0xFF181C2A);
    c.drawPath(inner, _fp);

    final emojis = <String>[];
    live.cart.forEach((id, q) {
      final pr = live.byId[id];
      if (pr == null) return;
      for (var i = 0; i < math.min(q, 3); i++) {
        emojis.add(pr.emoji);
      }
    });
    final shown = emojis.length > 10 ? emojis.sublist(emojis.length - 10) : emojis;
    for (var k = 0; k < shown.length; k++) {
      final col = k % 4;
      final row = k ~/ 4;
      final x = cx - 42 + col * 28 + (row.isOdd ? 10 : 0);
      final y = top + 1 - row * 11;
      _emoji(c, shown[k], Offset(x, y), 26, rot: ((k * 37) % 11 - 5) * 0.05);
    }

    const front = 16.0;
    double halfAt(double y) {
      final f = (y - top) / bh;
      return (bw / 2) + ((bb / 2) - (bw / 2)) * f;
    }

    final fp = Path()
      ..moveTo(cx - halfAt(top + front), top + front)
      ..lineTo(cx + halfAt(top + front), top + front)
      ..lineTo(cx + bb / 2, top + bh)
      ..lineTo(cx - bb / 2, top + bh)
      ..close();
    _fp
      ..shader = ui.Gradient.linear(
        Offset(cx, top + front),
        Offset(cx, top + bh),
        [prim, _mixC(prim, const Color(0xFF000000), 0.35)],
      )
      ..color = const Color(0xFFFFFFFF);
    c.drawPath(fp, _fp);
    _fp.shader = null;
    _sp
      ..color = const Color(0x55FFFFFF)
      ..strokeWidth = 1;
    for (var i = 1; i < 4; i++) {
      final y = top + front + (bh - front) * i / 4;
      c.drawLine(Offset(cx - halfAt(y), y), Offset(cx + halfAt(y), y), _sp);
    }
    for (var i = -4; i <= 4; i++) {
      final f = i / 5.0;
      c.drawLine(Offset(cx + f * halfAt(top + front), top + front), Offset(cx + f * bb / 2, top + bh), _sp);
    }
    _fp.color = const Color(0xFFE6EAF2);
    c.drawRRect(
      RRect.fromRectAndRadius(
          Rect.fromLTWH(cx - bw / 2 - 3, top - 3, bw + 6, 8), const Radius.circular(4)),
      _fp,
    );

    final n = live.itemCount;
    if (n > 0) {
      final bc = Offset(cx + bw / 2 + 2, top + 2);
      final r = 12.0 + b * 4;
      _fp.color = const Color(0xFFFF4D6A);
      c.drawCircle(bc, r, _fp);
      _text(c, Fa.digits(n), bc, 14, const Color(0xFFFFFFFF));
    }
    c.restore();

    for (final p in pops) {
      final u = p.t / 0.8;
      final pos = Offset(p.pos.dx + 6, p.pos.dy - 22 - 38 * u);
      final al = 1 - u;
      _fp
        ..shader = null
        ..color = const Color(0xFF22C55E).withAlpha(_a8(al));
      c.drawRRect(
        RRect.fromRectAndRadius(
            Rect.fromCenter(center: pos, width: 38, height: 22), const Radius.circular(11)),
        _fp,
      );
      _text(c, '+۱', pos, 14, Color.fromARGB(_a8(al), 255, 255, 255));
      _sp
        ..color = Color.fromARGB(_a8(al * 0.8), 255, 255, 255)
        ..strokeWidth = 2.5;
      c.drawCircle(Offset(p.pos.dx, p.pos.dy + 6), 12 + 34 * u, _sp);
    }
  }

  // ───────────────────────── پرواز کالا به سبد ─────────────────────────
  void _drawFlies(Canvas c) {
    final to = _cartMouth();
    for (final f in flies) {
      final u = _clampD(f.t / _flyDur, 0.0, 1.0);
      final e = u < 0.5 ? 4 * u * u * u : 1 - math.pow(-2 * u + 2, 3) / 2;
      final ctrl = Offset((f.from.dx + to.dx) / 2 + (f.from.dx < to.dx ? -36 : 36),
          math.min(f.from.dy, to.dy) - 130);
      Offset at(double t) {
        final a = 1 - t;
        return Offset(
          a * a * f.from.dx + 2 * a * t * ctrl.dx + t * t * to.dx,
          a * a * f.from.dy + 2 * a * t * ctrl.dy + t * t * to.dy,
        );
      }

      for (var k = 3; k >= 1; k--) {
        final tt = _clampD(e - k * 0.045, 0.0, 1.0);
        final sz = f.size * (1.12 - 0.55 * tt) * (1 - k * 0.12);
        _emoji(c, f.emoji, at(tt), sz, rot: f.spin * tt, alpha: 0.18 / k);
      }
      final lift = math.sin(math.pi * u);
      final sz = f.size * (1.0 + 0.35 * lift) * (1 - 0.52 * e);
      _emoji(c, f.emoji, at(e), sz, rot: f.spin * e);
    }
  }
}

class _Item {
  final double d;
  final void Function() f;
  const _Item(this.d, this.f);
}

// ═══════════════════════════════════════════════════════════════════════════
//  ویجت تور مجازی سه‌بعدی
// ═══════════════════════════════════════════════════════════════════════════

class Store3DView extends StatefulWidget {
  final LiveStore live;
  final Chain chain;
  final int sectionIndex;
  final ValueChanged<int> onSectionChanged;
  final bool Function(Product) onAdd;

  const Store3DView({
    super.key,
    required this.live,
    required this.chain,
    required this.sectionIndex,
    required this.onSectionChanged,
    required this.onAdd,
  });

  @override
  State<Store3DView> createState() => _Store3DViewState();
}

class _Store3DViewState extends State<Store3DView> with SingleTickerProviderStateMixin {
  late final Ticker _ticker;
  final ValueNotifier<int> _frame = ValueNotifier<int>(0);
  _StoreScene? _scene;
  Duration _last = Duration.zero;
  bool _hint = true;

  @override
  void initState() {
    super.initState();
    _ticker = createTicker(_onTick)..start();
  }

  void _onTick(Duration elapsed) {
    final s = _scene;
    if (s == null) return;
    var dt = (elapsed - _last).inMicroseconds / 1e6;
    _last = elapsed;
    if (dt <= 0) return;
    if (dt > 0.05) dt = 0.05;
    s.update(dt);
    _frame.value++;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _scene ??= _StoreScene(
      widget.live.sections,
      widget.chain,
      chainTheme(widget.chain),
      Theme.of(context).textTheme.bodyMedium?.fontFamily,
      widget.sectionIndex,
    );
  }

  @override
  void didUpdateWidget(covariant Store3DView old) {
    super.didUpdateWidget(old);
    final s = _scene;
    if (s != null && s.focus != widget.sectionIndex) {
      s.focus = widget.sectionIndex;
      s.lookYaw = 0;
    }
  }

  @override
  void dispose() {
    _ticker.dispose();
    _frame.dispose();
    super.dispose();
  }

  void _go(int delta) {
    final s = _scene;
    if (s == null) return;
    final n = s.units.length;
    final i = ((s.focus + delta) % n + n) % n;
    s.focus = i;
    s.lookYaw = 0;
    widget.onSectionChanged(i);
  }

  void _onTapUp(TapUpDetails d) {
    final s = _scene;
    if (s == null) return;
    final r = s.tap(d.localPosition);
    if (r.productId != null) {
      final p = widget.live.byId[r.productId!];
      if (p == null) return;
      if (widget.onAdd(p)) {
        s.launch(p.id, p.emoji);
        if (_hint) setState(() => _hint = false);
      }
    } else if (r.unit != null) {
      s.focus = r.unit!;
      s.lookYaw = 0;
      widget.onSectionChanged(r.unit!);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = _scene;
    if (s == null) return const SizedBox.shrink();
    final t = chainTheme(widget.chain);
    final currentSec = widget.live.sections[widget.sectionIndex];

    return Stack(
      fit: StackFit.expand,
      children: [
        GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapUp: _onTapUp,
          onPanStart: (_) => s.dragging = true,
          onPanUpdate: (d) {
            s.lookYaw = _clampD(s.lookYaw - d.delta.dx * 0.0042, -1.05, 1.05);
            s.lookPitch = _clampD(s.lookPitch + d.delta.dy * 0.0022, -0.22, 0.24);
          },
          onPanEnd: (d) {
            s.dragging = false;
            final vx = d.velocity.pixelsPerSecond.dx;
            if (s.lookYaw > 0.42 || vx < -950) {
              _go(1);
            } else if (s.lookYaw < -0.42 || vx > 950) {
              _go(-1);
            }
          },
          onPanCancel: () => s.dragging = false,
          child: ClipRect(
            child: RepaintBoundary(
              child: CustomPaint(
                size: Size.infinite,
                painter: _ScenePainter(s, widget.live, _frame),
              ),
            ),
          ),
        ),
        // دکمه‌های جابه‌جایی بین ایستگاه‌های تور مجازی
        Positioned(
          left: 10,
          top: 0,
          bottom: 72,
          child: Center(child: _navBtn(Icons.chevron_left_rounded, () => _go(-1))),
        ),
        Positioned(
          right: 10,
          top: 0,
          bottom: 72,
          child: Center(child: _navBtn(Icons.chevron_right_rounded, () => _go(1))),
        ),
        // راهنمای تور مجازی در بالا
        Positioned(
          top: 10,
          left: 16,
          right: 16,
          child: IgnorePointer(
            child: AnimatedOpacity(
              opacity: _hint ? 1 : 0,
              duration: const Duration(milliseconds: 400),
              child: Center(
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
                  decoration: BoxDecoration(
                    color: const Color(0xBF0F172A),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: Colors.white24),
                  ),
                  child: const Text(
                    'تور مجازی • روی کالا بزنید یا روی حلقه‌های کف و غرفه‌ها قدم بزنید',
                    style: TextStyle(color: Colors.white, fontSize: 11.5, fontWeight: FontWeight.w700),
                  ),
                ),
              ),
            ),
          ),
        ),
        // کپسول نمایشگر ایستگاه فعلی تور مجازی
        Positioned(
          top: _hint ? 46 : 10,
          left: 0,
          right: 0,
          child: IgnorePointer(
            child: Center(
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 250),
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                decoration: BoxDecoration(
                  color: const Color(0xB80F172A),
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(color: t.primary.withAlpha(160)),
                  boxShadow: const [BoxShadow(color: Color(0x33000000), blurRadius: 10)],
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(currentSec.icon, color: t.accent, size: 15),
                    const SizedBox(width: 6),
                    Text(
                      currentSec.title,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      '${Fa.digits(widget.sectionIndex + 1)} / ${Fa.digits(widget.live.sections.length)}',
                      style: const TextStyle(
                        color: Colors.white70,
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _navBtn(IconData icon, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 42,
        height: 42,
        decoration: BoxDecoration(
          color: const Color(0xA60F172A),
          shape: BoxShape.circle,
          border: Border.all(color: Colors.white24),
          boxShadow: const [BoxShadow(color: Color(0x40000000), blurRadius: 10)],
        ),
        child: Icon(icon, color: Colors.white, size: 26),
      ),
    );
  }
}

class _ScenePainter extends CustomPainter {
  final _StoreScene scene;
  final LiveStore live;
  _ScenePainter(this.scene, this.live, Listenable repaint) : super(repaint: repaint);

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.clipRect(Offset.zero & size);
    scene.paint(canvas, size, live);
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _ScenePainter old) => true;
}