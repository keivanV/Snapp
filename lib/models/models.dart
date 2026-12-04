import 'dart:math';
import 'package:flutter/material.dart';
import 'package:latlong2/latlong.dart';

// ───────────────────────── Places ─────────────────────────
class Place {
  final String name;
  final String address;
  final LatLng pos;
  Place({required this.name, required this.address, required this.pos});

  Map<String, dynamic> toJson() =>
      {'n': name, 'a': address, 'la': pos.latitude, 'lo': pos.longitude};

  factory Place.fromJson(Map<String, dynamic> j) => Place(
        name: j['n'] as String,
        address: (j['a'] as String?) ?? '',
        pos: LatLng((j['la'] as num).toDouble(), (j['lo'] as num).toDouble()),
      );
}

// ───────────────────────── Vehicles ─────────────────────────
enum VehicleType { bike, economy, comfort, premium }

extension VehicleInfo on VehicleType {
  String get title => switch (this) {
        VehicleType.bike => 'موتور',
        VehicleType.economy => 'اقتصادی',
        VehicleType.comfort => 'کامفورت',
        VehicleType.premium => 'ویژه',
      };

  String get subtitle => switch (this) {
        VehicleType.bike => 'سریع‌ترین در ترافیک',
        VehicleType.economy => 'مقرون‌به‌صرفه',
        VehicleType.comfort => 'خودروی تمیز و جادار',
        VehicleType.premium => 'لوکس، با راننده ویژه',
      };

  IconData get icon => switch (this) {
        VehicleType.bike => Icons.two_wheeler_rounded,
        VehicleType.economy => Icons.directions_car_rounded,
        VehicleType.comfort => Icons.local_taxi_rounded,
        VehicleType.premium => Icons.workspace_premium_rounded,
      };

  int get seats => this == VehicleType.bike ? 1 : (this == VehicleType.premium ? 3 : 4);
  double get base => switch (this) {
        VehicleType.bike => 12000,
        VehicleType.economy => 20000,
        VehicleType.comfort => 30000,
        VehicleType.premium => 50000,
      };
  double get perKm => switch (this) {
        VehicleType.bike => 4500,
        VehicleType.economy => 7000,
        VehicleType.comfort => 9500,
        VehicleType.premium => 14000,
      };
  double get perMin => switch (this) {
        VehicleType.bike => 600,
        VehicleType.economy => 900,
        VehicleType.comfort => 1200,
        VehicleType.premium => 1800,
      };

  /// Bikes filter through traffic so they are faster in congestion.
  double get timeFactor => this == VehicleType.bike ? 0.78 : 1.0;

  int get nearbyEtaMin => switch (this) {
        VehicleType.bike => 2,
        VehicleType.economy => 4,
        VehicleType.comfort => 5,
        VehicleType.premium => 7,
      };

  Color get color => switch (this) {
        VehicleType.bike => const Color(0xFFFF7A3D),
        VehicleType.economy => const Color(0xFF2D9CDB),
        VehicleType.comfort => const Color(0xFF7C5CFA),
        VehicleType.premium => const Color(0xFFF5A623),
      };

  double fareFor(double km, double min, double surge) {
    final raw = (base + perKm * km + perMin * min) * surge;
    return (raw / 1000).round() * 1000.0;
  }
}

enum PayMethod { cash, wallet }

extension PayInfo on PayMethod {
  String get title => this == PayMethod.cash ? 'نقدی' : 'کیف پول';
  IconData get icon =>
      this == PayMethod.cash ? Icons.payments_rounded : Icons.account_balance_wallet_rounded;
}

// ───────────────────────── Traffic / Routes ─────────────────────────
class TrafficSegment {
  final List<LatLng> points;
  final int level; // 0 free, 1 medium, 2 heavy
  TrafficSegment(this.points, this.level);
}

class RouteOption {
  final String id;
  final List<LatLng> points;
  final double distanceKm;
  final double freeFlowMin;
  final double durationMin;
  final List<TrafficSegment> segments;
  final List<String> tags; // 'fastest', 'shortest'

  /// true when the routing server was unreachable and the line is only a
  /// straight-ish estimate that does NOT follow real roads.
  final bool approximate;

  /// Names of the roads the route starts on / ends on (from the road network).
  final String? startRoad;
  final String? endRoad;

  /// Short walking links between the exact point the user chose and the
  /// nearest drivable road (empty when the point is already on the road).
  final List<LatLng> startAccess;
  final List<LatLng> endAccess;

  RouteOption({
    required this.id,
    required this.points,
    required this.distanceKm,
    required this.freeFlowMin,
    required this.durationMin,
    required this.segments,
    required this.tags,
    this.approximate = false,
    this.startRoad,
    this.endRoad,
    this.startAccess = const [],
    this.endAccess = const [],
  });

  String get title {
    final f = tags.contains('fastest');
    final s = tags.contains('shortest');
    if (f && s) return 'بهترین مسیر';
    if (f) return 'سریع‌ترین';
    if (s) return 'نزدیک‌ترین';
    return 'مسیر جایگزین';
  }

  String get subtitle {
    final f = tags.contains('fastest');
    final s = tags.contains('shortest');
    if (f && s) return 'سریع‌ترین و نزدیک‌ترین';
    if (f) return 'کمترین زمان با ترافیک فعلی';
    if (s) return 'کمترین مسافت';
    return 'مسیر دیگر';
  }

  double get delayMin => max(0, durationMin - freeFlowMin);

  int get overallLevel {
    final r = durationMin / max(freeFlowMin, 0.1);
    if (r < 1.15) return 0;
    if (r < 1.45) return 1;
    return 2;
  }

  int levelAt(double progress) {
    if (segments.isEmpty) return 0;
    final i = min(max((progress * segments.length).floor(), 0), segments.length - 1);
    return segments[i].level;
  }
}

class FareQuote {
  final int fare;
  final int discount;
  final int total;
  final double surge;
  const FareQuote(this.fare, this.discount, this.total, this.surge);
}

class Promo {
  final String code;
  final double percent; // 0..1
  final int flat;
  final int maxOff;
  final String title;
  const Promo(this.code, this.title, {this.percent = 0, this.flat = 0, this.maxOff = 1000000});

  int discountFor(int fare) {
    var d = (fare * percent).round() + flat;
    d = min(d, maxOff);
    return min(d, fare);
  }
}

// ───────────────────────── Driver ─────────────────────────
class Driver {
  final String name;
  final String phone;
  final double rating;
  final int trips;
  final String car;
  final String color;
  final String plate; // "12|ب|345|11"
  final VehicleType vehicle;
  final bool woman;
  final int years;

  Driver({
    required this.name,
    required this.phone,
    required this.rating,
    required this.trips,
    required this.car,
    required this.color,
    required this.plate,
    required this.vehicle,
    required this.woman,
    required this.years,
  });

  factory Driver.random(VehicleType v, Random r, {bool woman = false}) {
    const men = [
      'محمد رضایی', 'علی احمدی', 'حسین کریمی', 'مهدی نوری',
      'امیر صادقی', 'رضا موسوی', 'سعید حیدری', 'کیان محمدی'
    ];
    const women = ['مریم حسینی', 'سارا کاظمی', 'نگار رحیمی', 'الهام صالحی'];
    const bikes = ['هوندا CG 125', 'یاماها YBR', 'باجاج پالس', 'آپاچی TVS'];
    const eco = ['پژو ۲۰۶', 'سمند LX', 'دنا پلاس', 'تیبا ۲', 'ساینا'];
    const comfort = ['هیوندای النترا', 'کیا سراتو', 'پژو ۲۰۷ پانوراما', 'MVM X22'];
    const prem = ['تویوتا کمری', 'مزدا ۶', 'هیوندای سوناتا', 'کیا اپتیما'];
    const colors = ['سفید', 'مشکی', 'نقره‌ای', 'خاکستری', 'سرمه‌ای'];
    const letters = ['الف', 'ب', 'ج', 'د', 'س', 'ص', 'ط', 'ق', 'ل', 'م', 'ن', 'و', 'ه', 'ی'];
    final list = switch (v) {
      VehicleType.bike => bikes,
      VehicleType.economy => eco,
      VehicleType.comfort => comfort,
      VehicleType.premium => prem,
    };
    final isWoman = woman && v != VehicleType.bike;
    final names = isWoman ? women : men;
    return Driver(
      name: names[r.nextInt(names.length)],
      phone: '0912${1000000 + r.nextInt(8999999)}',
      rating: 4.6 + r.nextInt(5) / 10,
      trips: 800 + r.nextInt(8200),
      car: list[r.nextInt(list.length)],
      color: colors[r.nextInt(colors.length)],
      plate:
          '${10 + r.nextInt(89)}|${letters[r.nextInt(letters.length)]}|${100 + r.nextInt(899)}|${10 + r.nextInt(89)}',
      vehicle: v,
      woman: isWoman,
      years: 1 + r.nextInt(9),
    );
  }

  Map<String, dynamic> toJson() => {
        'n': name, 'p': phone, 'r': rating, 't': trips, 'c': car, 'co': color,
        'pl': plate, 'v': vehicle.index, 'w': woman, 'y': years,
      };

  factory Driver.fromJson(Map<String, dynamic> j) => Driver(
        name: j['n'] as String,
        phone: j['p'] as String,
        rating: (j['r'] as num).toDouble(),
        trips: j['t'] as int,
        car: j['c'] as String,
        color: j['co'] as String,
        plate: j['pl'] as String,
        vehicle: VehicleType.values[j['v'] as int],
        woman: (j['w'] as bool?) ?? false,
        years: (j['y'] as int?) ?? 2,
      );
}

// ───────────────────────── Trip events (monitoring) ─────────────────────────
enum EventKind {
  requested, assigned, arrived, boarded, started, checkpoint, traffic,
  deviation, stop, resumed, sos, support, shared, destination, payment, cancelled,
}

class TripEvent {
  final DateTime time;
  final EventKind kind;
  final String title;
  final String detail;
  final int severity; // 0 info, 1 ok, 2 warning, 3 critical

  TripEvent(this.time, this.kind, this.title, this.detail, {this.severity = 0});

  Map<String, dynamic> toJson() => {
        't': time.millisecondsSinceEpoch,
        'k': kind.index,
        'ti': title,
        'd': detail,
        's': severity,
      };

  factory TripEvent.fromJson(Map<String, dynamic> j) => TripEvent(
        DateTime.fromMillisecondsSinceEpoch(j['t'] as int),
        EventKind.values[j['k'] as int],
        j['ti'] as String,
        (j['d'] as String?) ?? '',
        severity: (j['s'] as int?) ?? 0,
      );
}

// ───────────────────────── Trip ─────────────────────────
class Trip {
  final String id;
  final Place from;
  final Place to;
  final VehicleType vehicle;
  final double fare;
  final double discount;
  final double distanceKm;
  final double durationMin;
  final DateTime date;
  final bool completed;
  final Driver driver;
  final PayMethod pay;
  final List<LatLng> route;
  final List<TripEvent> events;
  final String routeLabel;
  int rating;
  String review;
  List<String> tags;
  int tip;

  Trip({
    required this.id,
    required this.from,
    required this.to,
    required this.vehicle,
    required this.fare,
    this.discount = 0,
    required this.distanceKm,
    required this.durationMin,
    required this.date,
    required this.completed,
    required this.driver,
    required this.pay,
    required this.route,
    required this.events,
    this.routeLabel = 'بهترین مسیر',
    this.rating = 0,
    this.review = '',
    List<String>? tags,
    this.tip = 0,
  }) : tags = tags ?? [];

  Map<String, dynamic> toJson() => {
        'id': id,
        'from': from.toJson(),
        'to': to.toJson(),
        'v': vehicle.index,
        'fare': fare,
        'disc': discount,
        'km': distanceKm,
        'min': durationMin,
        'date': date.millisecondsSinceEpoch,
        'ok': completed,
        'driver': driver.toJson(),
        'pay': pay.index,
        'route': route.map((e) => [e.latitude, e.longitude]).toList(),
        'events': events.map((e) => e.toJson()).toList(),
        'rl': routeLabel,
        'rating': rating,
        'review': review,
        'tags': tags,
        'tip': tip,
      };

  factory Trip.fromJson(Map<String, dynamic> j) => Trip(
        id: j['id'] as String,
        from: Place.fromJson(j['from'] as Map<String, dynamic>),
        to: Place.fromJson(j['to'] as Map<String, dynamic>),
        vehicle: VehicleType.values[j['v'] as int],
        fare: (j['fare'] as num).toDouble(),
        discount: ((j['disc'] as num?) ?? 0).toDouble(),
        distanceKm: (j['km'] as num).toDouble(),
        durationMin: (j['min'] as num).toDouble(),
        date: DateTime.fromMillisecondsSinceEpoch(j['date'] as int),
        completed: j['ok'] as bool,
        driver: Driver.fromJson(j['driver'] as Map<String, dynamic>),
        pay: PayMethod.values[j['pay'] as int],
        route: (j['route'] as List)
            .map((e) => LatLng((e[0] as num).toDouble(), (e[1] as num).toDouble()))
            .toList(),
        events: (j['events'] as List)
            .map((e) => TripEvent.fromJson(e as Map<String, dynamic>))
            .toList(),
        routeLabel: (j['rl'] as String?) ?? 'بهترین مسیر',
        rating: (j['rating'] as int?) ?? 0,
        review: (j['review'] as String?) ?? '',
        tags: ((j['tags'] as List?) ?? []).map((e) => e as String).toList(),
        tip: (j['tip'] as int?) ?? 0,
      );
}

// ───────────────────────── User / wallet ─────────────────────────
class UserProfile {
  String name;
  String phone;
  String email;
  int avatar; // gradient index
  Place? home;
  Place? work;
  String emergencyName;
  String emergencyPhone;
  bool shareAuto;
  bool notifications;
  bool sound;

  UserProfile({
    this.name = '',
    this.phone = '',
    this.email = '',
    this.avatar = 0,
    this.home,
    this.work,
    this.emergencyName = '',
    this.emergencyPhone = '',
    this.shareAuto = true,
    this.notifications = true,
    this.sound = true,
  });

  Map<String, dynamic> toJson() => {
        'name': name, 'phone': phone, 'email': email, 'avatar': avatar,
        'home': home?.toJson(), 'work': work?.toJson(),
        'en': emergencyName, 'ep': emergencyPhone,
        'share': shareAuto, 'notif': notifications, 'sound': sound,
      };

  factory UserProfile.fromJson(Map<String, dynamic> j) => UserProfile(
        name: (j['name'] as String?) ?? '',
        phone: (j['phone'] as String?) ?? '',
        email: (j['email'] as String?) ?? '',
        avatar: (j['avatar'] as int?) ?? 0,
        home: j['home'] == null ? null : Place.fromJson(j['home'] as Map<String, dynamic>),
        work: j['work'] == null ? null : Place.fromJson(j['work'] as Map<String, dynamic>),
        emergencyName: (j['en'] as String?) ?? '',
        emergencyPhone: (j['ep'] as String?) ?? '',
        shareAuto: (j['share'] as bool?) ?? true,
        notifications: (j['notif'] as bool?) ?? true,
        sound: (j['sound'] as bool?) ?? true,
      );
}

class AppNote {
  final String title;
  final String body;
  final DateTime time;
  final int kind; // 0 info, 1 ride, 2 promo, 3 safety, 4 wallet
  bool read;
  AppNote(this.title, this.body, this.time, {this.kind = 0, this.read = false});

  Map<String, dynamic> toJson() =>
      {'t': title, 'b': body, 'd': time.millisecondsSinceEpoch, 'k': kind, 'r': read};

  factory AppNote.fromJson(Map<String, dynamic> j) => AppNote(
        j['t'] as String,
        j['b'] as String,
        DateTime.fromMillisecondsSinceEpoch(j['d'] as int),
        kind: (j['k'] as int?) ?? 0,
        read: (j['r'] as bool?) ?? false,
      );
}

class WalletTx {
  final String id;
  final String title;
  final double amount; // negative = spent
  final DateTime date;
  WalletTx(this.id, this.title, this.amount, this.date);

  Map<String, dynamic> toJson() =>
      {'id': id, 't': title, 'a': amount, 'd': date.millisecondsSinceEpoch};

  factory WalletTx.fromJson(Map<String, dynamic> j) => WalletTx(
        j['id'] as String,
        j['t'] as String,
        (j['a'] as num).toDouble(),
        DateTime.fromMillisecondsSinceEpoch(j['d'] as int),
      );
}

/// A ride booked for later.
class ScheduledRide {
  final String id;
  final Place from;
  final Place to;
  final VehicleType vehicle;
  final DateTime when;
  final int fare;
  ScheduledRide({
    required this.id,
    required this.from,
    required this.to,
    required this.vehicle,
    required this.when,
    required this.fare,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'f': from.toJson(),
        't': to.toJson(),
        'v': vehicle.index,
        'w': when.millisecondsSinceEpoch,
        'fare': fare,
      };

  factory ScheduledRide.fromJson(Map<String, dynamic> j) => ScheduledRide(
        id: j['id'] as String,
        from: Place.fromJson(j['f'] as Map<String, dynamic>),
        to: Place.fromJson(j['t'] as Map<String, dynamic>),
        vehicle: VehicleType.values[(j['v'] as int).clamp(0, VehicleType.values.length - 1)],
        when: DateTime.fromMillisecondsSinceEpoch(j['w'] as int),
        fare: (j['fare'] as num).toInt(),
      );
}

/// One slice of the daily lucky wheel.
class WheelPrize {
  final String label;
  final int credit; // toman added to the wallet
  final int points; // club points
  const WheelPrize(this.label, {this.credit = 0, this.points = 0});
}

const kWheelPrizes = <WheelPrize>[
  WheelPrize('۵ هزار تومان', credit: 5000),
  WheelPrize('۱۰۰ امتیاز', points: 100),
  WheelPrize('۱۰ هزار تومان', credit: 10000),
  WheelPrize('۵۰ امتیاز', points: 50),
  WheelPrize('۲۰ هزار تومان', credit: 20000),
  WheelPrize('۲۵۰ امتیاز', points: 250),
  WheelPrize('۱۵ هزار تومان', credit: 15000),
  WheelPrize('۱۵۰ امتیاز', points: 150),
];

/// Club levels by lifetime points.
const kClubLevels = <(String, int, Color)>[
  ('برنزی', 0, Color(0xFFCD7F32)),
  ('نقره‌ای', 300, Color(0xFF9FB0C8)),
  ('طلایی', 1000, Color(0xFFFFB020)),
  ('الماس', 2500, Color(0xFF8B7CFF)),
];
