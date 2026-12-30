import 'dart:async';
import 'dart:convert';
import 'dart:math';
import 'package:flutter/foundation.dart' show kIsWeb, defaultTargetPlatform, TargetPlatform;
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../core/utils.dart';
import '../models/models.dart';
import '../services/geo_service.dart';

enum RidePhase { idle, planning, searching, arriving, waiting, onTrip, completed }

/// Which service the main screen shows: taxi rides or shopping.
enum ServiceMode { ride, shop }

/// Provides [AppState] to the widget tree.
class AppScope extends InheritedNotifier<AppState> {
  const AppScope({super.key, required AppState state, required super.child})
      : super(notifier: state);

  static AppState of(BuildContext c) =>
      c.dependOnInheritedWidgetOfExactType<AppScope>()!.notifier!;

  static AppState read(BuildContext c) =>
      (c.getElementForInheritedWidgetOfExactType<AppScope>()!.widget as AppScope).notifier!;
}

class AppState extends ChangeNotifier {
  final ValueNotifier<bool> darkNotifier = ValueNotifier(false);
  final ValueNotifier<int> tabNotifier = ValueNotifier(0);
  final ValueNotifier<ServiceMode> modeNotifier = ValueNotifier(ServiceMode.ride);
  final Random _rng = Random();

  /// Current user location (demo default = Vanak, Tehran until GPS responds).
  static Place myPlace = Place(
      name: 'موقعیت فعلی شما', address: 'ونک، تهران', pos: LatLng(35.7570, 51.4100));

  // ───── account ─────
  bool loggedIn = false;
  bool seeded = false;
  UserProfile profile = UserProfile();
  double wallet = 150000;
  List<Trip> trips = [];
  List<WalletTx> txs = [];
  List<Place> recents = [];
  List<AppNote> notes = [];
  Set<String> favDrivers = {};
  bool referralRedeemed = false;

  // ───── club / scheduled rides ─────
  List<ScheduledRide> scheduled = [];
  int clubPoints = 0;
  int lifetimePoints = 0;
  String lastSpinDay = '';

  bool get darkMode => darkNotifier.value;

  ServiceMode get mode => modeNotifier.value;

  /// Switches between ride and shop. Rides in progress cannot be left.
  bool get canSwitchMode => phase == RidePhase.idle;

  void setMode(ServiceMode m) {
    if (modeNotifier.value == m || !canSwitchMode) return;
    tabNotifier.value = 0;
    modeNotifier.value = m;
  }

  // ───── ride flow ─────
  RidePhase phase = RidePhase.idle;
  Place? pickup = myPlace;
  Place? dest;
  List<RouteOption> routeOptions = [];
  int routeIndex = 0;
  int routesVersion = 0;
  bool loadingRoutes = false;
  VehicleType vehicle = VehicleType.economy;
  PayMethod pay = PayMethod.cash;
  bool womenDriver = false;
  bool quiet = false;
  Promo? promo;
  double surge = 1.0;

  Driver? driver;
  LatLng? driverPos;
  String tripPin = '';
  double progress = 0; // 0..1 for current phase
  int etaSeconds = 0;
  double speedKmh = 0;
  double distanceDone = 0;
  bool sosActive = false;
  bool deviationActive = false;
  bool tripShared = false;
  int gpsAccuracy = 6;
  int battery = 78;
  List<TripEvent> events = [];
  DateTime? phaseStart;
  Trip? lastCompleted;
  FareQuote? _locked;

  Timer? _timer;
  Timer? _searchTimer;
  List<LatLng> _path = [];

  /// Driver's road path to the pickup point, coloured by traffic.
  List<LatLng> approachPath = [];
  List<TrafficSegment> approachSegs = [];

  /// Part of the approach the driver has already covered.
  List<LatLng> get approachTraveled =>
      (phase == RidePhase.arriving && _path.isNotEmpty && approachPath.isNotEmpty)
          ? _path.sublist(0, min(_idx + 1, _path.length))
          : <LatLng>[];

  int _idx = 0;
  int _initialEta = 240;
  int _waitTicks = 0;
  int _stopTicks = 0;
  int _devTicks = 0;
  int _routeToken = 0;
  int _lastLevel = 0;
  final Set<double> _doneMarks = {};

  RouteOption? get route =>
      routeOptions.isEmpty ? null : routeOptions[min(routeIndex, routeOptions.length - 1)];

  bool get hasActiveTrip =>
      phase == RidePhase.searching ||
      phase == RidePhase.arriving ||
      phase == RidePhase.waiting ||
      phase == RidePhase.onTrip;

  // ═════════════════ persistence ═════════════════
  Future<void> load() async {
    try {
      final sp = await SharedPreferences.getInstance();
      final raw = sp.getString('safaro_state_v1');
      if (raw == null) return;
      final j = jsonDecode(raw) as Map<String, dynamic>;
      loggedIn = (j['loggedIn'] as bool?) ?? false;
      seeded = (j['seeded'] as bool?) ?? false;
      darkNotifier.value = (j['dark'] as bool?) ?? false;
      wallet = ((j['wallet'] as num?) ?? 150000).toDouble();
      if (j['profile'] != null) {
        profile = UserProfile.fromJson(j['profile'] as Map<String, dynamic>);
      }
      trips = ((j['trips'] as List?) ?? [])
          .map((e) => Trip.fromJson(e as Map<String, dynamic>))
          .toList();
      txs = ((j['txs'] as List?) ?? [])
          .map((e) => WalletTx.fromJson(e as Map<String, dynamic>))
          .toList();
      recents = ((j['recents'] as List?) ?? [])
          .map((e) => Place.fromJson(e as Map<String, dynamic>))
          .toList();
      notes = ((j['notes'] as List?) ?? [])
          .map((e) => AppNote.fromJson(e as Map<String, dynamic>))
          .toList();
      favDrivers = ((j['favs'] as List?) ?? []).map((e) => e as String).toSet();
      referralRedeemed = (j['ref'] as bool?) ?? false;
      scheduled = ((j['sched'] as List?) ?? [])
          .map((e) => ScheduledRide.fromJson(e as Map<String, dynamic>))
          .toList();
      clubPoints = (j['pts'] as num?)?.toInt() ?? 0;
      lifetimePoints = (j['ltp'] as num?)?.toInt() ?? 0;
      lastSpinDay = (j['spin'] as String?) ?? '';
    } catch (_) {
      // corrupted storage – start fresh
    }
  }

  Future<void> save() async {
    try {
      final sp = await SharedPreferences.getInstance();
      await sp.setString(
        'safaro_state_v1',
        jsonEncode({
          'loggedIn': loggedIn,
          'seeded': seeded,
          'dark': darkMode,
          'wallet': wallet,
          'profile': profile.toJson(),
          'trips': trips.take(40).map((t) => t.toJson()).toList(),
          'txs': txs.take(60).map((t) => t.toJson()).toList(),
          'recents': recents.take(8).map((p) => p.toJson()).toList(),
          'notes': notes.take(30).map((n) => n.toJson()).toList(),
          'favs': favDrivers.toList(),
          'ref': referralRedeemed,
          'sched': scheduled.take(20).map((e) => e.toJson()).toList(),
          'pts': clubPoints,
          'ltp': lifetimePoints,
          'spin': lastSpinDay,
        }),
      );
    } catch (_) {}
  }

  void touch() {
    notifyListeners();
    save();
  }

  // ═════════════════ location ═════════════════
  bool hasRealLocation = false;
  bool locating = false;

  /// Asks for location permission if not granted yet.
  /// Call after the main screen is shown, and again on the location button.
  /// Returns null if allowed, otherwise a short Persian message.
  Future<String?> ensureLocationPermission({bool openSettingsIfBlocked = true}) async {
    try {
      var perm = await Geolocator.checkPermission();
      // Re-prompt while the OS still shows the system dialog.
      if (perm == LocationPermission.denied ||
          perm == LocationPermission.unableToDetermine) {
        perm = await Geolocator.requestPermission();
      }
      if (perm == LocationPermission.whileInUse ||
          perm == LocationPermission.always) {
        return null;
      }
      if (perm == LocationPermission.deniedForever) {
        if (openSettingsIfBlocked) {
          await Geolocator.openAppSettings();
        }
        return 'دسترسی موقعیت بسته شده. در تنظیمات گوشی برای «سفرو» موقعیت مکانی را روشن کنید و دوباره دکمه لوکیشن را بزنید';
      }
      return 'برای نمایش موقعیت شما روی نقشه، اجازه دسترسی لازم است. دوباره دکمه لوکیشن را بزنید';
    } catch (e) {
      final msg = e.toString().toLowerCase();
      if (msg.contains('permissions check failed') ||
          msg.contains('no permissions found') ||
          msg.contains('permission_denied') ||
          msg.contains('invalid') ||
          msg.contains('نامعتبر')) {
        return 'درخواست مجوز ناموفق بود. اپ را کامل ببندید، از تنظیمات موقعیت را برای سفرو روشن کنید و دوباره دکمه لوکیشن را بزنید';
      }
      return 'خطا در درخواست مجوز موقعیت';
    }
  }

  /// Reads the device GPS. Returns an error message, or null on success.
  /// Always re-requests permission when the user taps the location button.
  Future<String?> locate() async {
    if (locating) return null;
    locating = true;
    try {
      final permErr = await ensureLocationPermission(openSettingsIfBlocked: true);
      if (permErr != null) return permErr;

      if (!await Geolocator.isLocationServiceEnabled()) {
        await Geolocator.openLocationSettings();
        return 'GPS گوشی خاموش است؛ آن را روشن کنید و دوباره دکمه لوکیشن را بزنید';
      }

      Position? pos;
      // 1) fused provider, high accuracy
      try {
        pos = await Geolocator.getCurrentPosition(
          locationSettings: _settings(LocationAccuracy.high, 15),
        );
      } catch (_) {}
      // 2) Android LocationManager / lower accuracy (no Play services / indoors)
      if (pos == null) {
        try {
          pos = await Geolocator.getCurrentPosition(
            locationSettings: _settings(LocationAccuracy.low, 20, forceManager: true),
          );
        } catch (_) {}
      }
      // 3) last known fix
      if (pos == null && !kIsWeb) {
        try {
          pos = await Geolocator.getLastKnownPosition();
        } catch (_) {}
      }
      if (pos == null) {
        return 'موقعیت دریافت نشد؛ به فضای باز بروید یا GPS را روشن کنید و دوباره بزنید';
      }

      final here = LatLng(pos.latitude, pos.longitude);
      final old = myPlace;
      var addr = 'تهران';
      try {
        final geo = await GeoService.reverse(here);
        if (geo.name != 'نقطه انتخابی روی نقشه') addr = geo.name;
      } catch (_) {}
      myPlace = Place(name: 'موقعیت فعلی شما', address: addr, pos: here);
      if (pickup == null || identical(pickup, old)) pickup = myPlace;
      hasRealLocation = true;
      notifyListeners();
      return null;
    } catch (_) {
      return 'دریافت موقعیت ناموفق بود. دوباره دکمه لوکیشن را بزنید';
    } finally {
      locating = false;
      notifyListeners();
    }
  }

  LocationSettings _settings(LocationAccuracy acc, int seconds, {bool forceManager = false}) {
    final limit = Duration(seconds: seconds);
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      return AndroidSettings(
        accuracy: acc,
        timeLimit: limit,
        forceLocationManager: forceManager,
      );
    }
    return LocationSettings(accuracy: acc, timeLimit: limit);
  }

  // ═════════════════ notifications / referral / favourites ═════════════════
  int get unreadCount => notes.where((n) => !n.read).length;

  void addNote(String title, String body, {int kind = 0}) {
    notes.insert(0, AppNote(title, body, DateTime.now(), kind: kind));
    if (notes.length > 30) notes.removeLast();
  }

  void markAllRead() {
    var changed = false;
    for (final n in notes) {
      if (!n.read) {
        n.read = true;
        changed = true;
      }
    }
    if (changed) touch();
  }

  void clearNotes() {
    notes.clear();
    touch();
  }

  String get referralCode {
    final ph = profile.phone;
    final tail = ph.length >= 4 ? ph.substring(ph.length - 4) : '0000';
    return 'SAFARO-$tail';
  }

  /// Returns an error message or null on success.
  String? redeemReferral(String code) {
    if (referralRedeemed) return 'قبلاً از کد دعوت استفاده کرده‌اید';
    final c = Fa.toEn(code.trim()).toUpperCase();
    if (!RegExp(r'^SAFARO-\d{4}$').hasMatch(c)) return 'کد دعوت معتبر نیست';
    if (c == referralCode) return 'نمی‌توانید از کد خودتان استفاده کنید';
    referralRedeemed = true;
    wallet += 20000;
    txs.insert(0, WalletTx('tx${DateTime.now().microsecondsSinceEpoch}', 'هدیه کد دعوت', 20000, DateTime.now()));
    addNote('هدیه دعوت دریافت شد', '${Fa.toman(20000)} به کیف پول شما اضافه شد', kind: 4);
    touch();
    return null;
  }

  void toggleFavDriver(String name) {
    if (!favDrivers.remove(name)) favDrivers.add(name);
    touch();
  }

  // ═════════════════ account ═════════════════
  void login(String phone, String name) {
    profile.phone = phone;
    profile.name = name.trim().isEmpty ? 'کاربر سفرو' : name.trim();
    loggedIn = true;
    if (!seeded) {
      _seedDemo();
      seeded = true;
    }
    touch();
  }

  void logout() {
    loggedIn = false;
    _reset();
    touch();
  }

  void setDark(bool v) {
    darkNotifier.value = v;
    touch();
  }

  void topUp(int amount) {
    wallet += amount;
    addNote('اعتبار کیف پول افزایش یافت', Fa.toman(amount), kind: 4);
    txs.insert(0, WalletTx('tx${DateTime.now().microsecondsSinceEpoch}', 'افزایش اعتبار', amount.toDouble(), DateTime.now()));
    touch();
  }

  /// Pays a store order. Returns an error message or null on success.
  String? payShopOrder(double total, String storeName, {required bool fromWallet}) {
    if (fromWallet) {
      if (wallet < total) return 'موجودی کیف پول کافی نیست';
      wallet -= total;
      txs.insert(0, WalletTx('tx${DateTime.now().microsecondsSinceEpoch}', 'خرید از $storeName', -total, DateTime.now()));
    }
    addNote('سفارش فروشگاه ثبت شد', '$storeName • ${Fa.toman(total)}', kind: 1);
    awardPoints(5);
    touch();
    return null;
  }

  // ═════════════════ club (points, lucky wheel) ═════════════════
  void awardPoints(int n) {
    clubPoints += n;
    lifetimePoints += n;
  }

  String get _today {
    final d = DateTime.now();
    return '${d.year}-${d.month}-${d.day}';
  }

  bool get canSpin => lastSpinDay != _today;

  /// Index of the club level for [lifetimePoints].
  int get clubLevelIndex {
    var idx = 0;
    for (var i = 0; i < kClubLevels.length; i++) {
      if (lifetimePoints >= kClubLevels[i].$2) idx = i;
    }
    return idx;
  }

  /// Chooses the wheel result (small prizes are more likely).
  int pickWheelIndex() {
    final w = <int>[22, 18, 14, 22, 6, 3, 10, 5]; // weights per slice
    final total = w.fold<int>(0, (a, b) => a + b);
    var r = Random().nextInt(total);
    for (var i = 0; i < w.length; i++) {
      if (r < w[i]) return i;
      r -= w[i];
    }
    return 0;
  }

  /// Applies the prize of slice [i] and marks today's spin as used.
  void applyWheelPrize(int i) {
    final pz = kWheelPrizes[i];
    lastSpinDay = _today;
    if (pz.credit > 0) {
      wallet += pz.credit;
      txs.insert(0, WalletTx('tx${DateTime.now().microsecondsSinceEpoch}', 'جایزه گردونه شانس',
          pz.credit.toDouble(), DateTime.now()));
    }
    if (pz.points > 0) awardPoints(pz.points);
    addNote('جایزه گردونه شانس 🎁', 'برنده شدید: ${pz.label}', kind: 4);
    touch();
  }

  /// Spends club points for wallet credit. Returns an error or null.
  String? redeemPoints(int cost, int credit) {
    if (clubPoints < cost) return 'امتیاز شما کافی نیست';
    clubPoints -= cost;
    wallet += credit;
    txs.insert(0, WalletTx('tx${DateTime.now().microsecondsSinceEpoch}', 'تبدیل امتیاز باشگاه',
        credit.toDouble(), DateTime.now()));
    addNote('امتیاز باشگاه تبدیل شد', '${Fa.toman(credit)} به کیف پول اضافه شد', kind: 4);
    touch();
    return null;
  }

  // ═════════════════ scheduled rides ═════════════════
  /// Books the ride currently being planned for [when]. Returns an error or null.
  String? scheduleCurrentRide(DateTime when) {
    final a = pickup, b = dest, r = route;
    if (a == null || b == null || r == null) return 'ابتدا مقصد را مشخص کنید';
    if (when.isBefore(DateTime.now().add(const Duration(minutes: 10)))) {
      return 'زمان رزرو باید حداقل ۱۰ دقیقه بعد باشد';
    }
    scheduled.add(ScheduledRide(
      id: 'sc${DateTime.now().microsecondsSinceEpoch}',
      from: a,
      to: b,
      vehicle: vehicle,
      when: when,
      fare: quote(vehicle).total,
    ));
    scheduled.sort((x, y) => x.when.compareTo(y.when));
    addNote('سفر رزرو شد ⏰', '${b.name} • ${Fa.dayLabel(when)} ${Fa.clock(when)}', kind: 1);
    cancelPlanning();
    touch();
    return null;
  }

  void cancelScheduled(String id) {
    scheduled.removeWhere((e) => e.id == id);
    touch();
  }

  /// Opens the planning screen for a booked ride right now.
  Future<void> startScheduled(String id) async {
    final i = scheduled.indexWhere((e) => e.id == id);
    if (i < 0 || !canSwitchMode) return;
    final s = scheduled.removeAt(i);
    modeNotifier.value = ServiceMode.ride;
    tabNotifier.value = 0;
    vehicle = s.vehicle;
    pickup = s.from;
    save();
    await setDestination(s.to);
  }

  /// Returns an error message or null on success.
  String? applyPromo(String code) {
    final c = code.trim().toUpperCase();
    switch (c) {
      case 'SAFARO20':
        promo = const Promo('SAFARO20', '۲۰٪ تخفیف (حداکثر ۴۰ هزار تومان)', percent: .2, maxOff: 40000);
      case 'WELCOME':
        promo = const Promo('WELCOME', '۱۵ هزار تومان تخفیف', flat: 15000);
      case 'FRIDAY':
        promo = const Promo('FRIDAY', '۱۰٪ تخفیف جمعه‌ها', percent: .1, maxOff: 25000);
      default:
        return 'کد تخفیف معتبر نیست';
    }
    notifyListeners();
    return null;
  }

  void clearPromo() {
    promo = null;
    notifyListeners();
  }

  void addRecent(Place p) {
    recents.removeWhere((r) => r.name == p.name);
    recents.insert(0, p);
    if (recents.length > 8) recents.removeLast();
  }

  // ═════════════════ planning ═════════════════
  Future<void> setDestination(Place p) async {
    dest = p;
    pickup ??= myPlace;
    phase = RidePhase.planning;
    notifyListeners();
    await _loadRoutes();
  }

  Future<void> setPickup(Place p) async {
    pickup = p;
    notifyListeners();
    if (dest != null) await _loadRoutes();
  }

  Future<void> _loadRoutes() async {
    final a = pickup, b = dest;
    if (a == null || b == null) return;
    final token = ++_routeToken;
    loadingRoutes = true;
    notifyListeners();
    final res = await GeoService.routes(a.pos, b.pos);
    if (token != _routeToken) return;
    routeOptions = res;
    routeIndex = 0;
    surge = Traffic.surge(DateTime.now());
    loadingRoutes = false;
    routesVersion++;
    notifyListeners();
  }

  void selectRoute(int i) {
    routeIndex = i;
    routesVersion++;
    notifyListeners();
  }

  void selectVehicle(VehicleType v) {
    vehicle = v;
    notifyListeners();
  }

  void setPay(PayMethod m) {
    pay = m;
    notifyListeners();
  }

  void toggleWomen(bool v) {
    womenDriver = v;
    notifyListeners();
  }

  void toggleQuiet(bool v) {
    quiet = v;
    notifyListeners();
  }

  void cancelPlanning() {
    _routeToken++;
    phase = RidePhase.idle;
    dest = null;
    routeOptions = [];
    loadingRoutes = false;
    promo = null;
    notifyListeners();
  }

  double durationFor(VehicleType v) => (route?.durationMin ?? 0) * v.timeFactor;

  FareQuote quote(VehicleType v) {
    final r = route;
    if (r == null) return const FareQuote(0, 0, 0, 1);
    final fare = v.fareFor(r.distanceKm, durationFor(v), surge).round();
    final disc = promo?.discountFor(fare) ?? 0;
    return FareQuote(fare, disc, max(0, fare - disc), surge);
  }

  int nearbyEta(VehicleType v) {
    final seed = ((pickup?.pos.latitude ?? 35) * 1000).round().abs() % 3;
    return v.nearbyEtaMin + seed;
  }

  // ═════════════════ ride lifecycle ═════════════════
  String? requestRide() {
    if (pickup == null || dest == null || route == null) return 'مسیر آماده نیست';
    final q = quote(vehicle);
    if (pay == PayMethod.wallet && wallet < q.total) {
      return 'موجودی کیف پول کافی نیست. روش پرداخت را تغییر دهید یا اعتبار اضافه کنید.';
    }
    _locked = q;
    events = [];
    sosActive = false;
    deviationActive = false;
    tripShared = false;
    progress = 0;
    speedKmh = 0;
    distanceDone = 0;
    phase = RidePhase.searching;
    phaseStart = DateTime.now();
    _log(EventKind.requested, 'درخواست سفر ثبت شد',
        '${vehicle.title} • ${pickup!.name} ← ${dest!.name}');
    notifyListeners();
    _searchTimer = Timer(const Duration(seconds: 4), _assignDriver);
    return null;
  }

  Future<void> _assignDriver() async {
    if (phase != RidePhase.searching || pickup == null) return;
    // The car meets the passenger on the road the route starts on.
    final target = route?.points.first ?? pickup!.pos;
    final ang = _rng.nextDouble() * 2 * pi;
    final rawStart = LatLng(
      target.latitude + 0.011 * sin(ang),
      target.longitude + 0.013 * cos(ang),
    );
    final sn = await GeoService.snap(rawStart);
    final start = sn?.pos ?? rawStart;
    final leg = await GeoService.roadPath(start, target);
    // The ride may have been cancelled while we were waiting for the network.
    if (phase != RidePhase.searching || pickup == null) return;
    driver = Driver.random(vehicle, _rng, woman: womenDriver);
    tripPin = '${1000 + _rng.nextInt(9000)}';
    _path = leg != null
        ? GeoService.resample(leg, 40)
        : GeoService.curve(start, target, 0.05, n: 28);
    approachPath = List<LatLng>.of(_path);
    approachSegs = GeoService.colorize(approachPath);
    _idx = 0;
    driverPos = _path.first;
    _initialEta = nearbyEta(vehicle) * 60;
    etaSeconds = _initialEta;
    progress = 0;
    phase = RidePhase.arriving;
    phaseStart = DateTime.now();
    _log(EventKind.assigned, 'راننده تخصیص داده شد',
        '${driver!.name} • ${driver!.car} • پلاک تایید شد',
        severity: 1);
    addNote('راننده تخصیص داده شد', '${driver!.name} با ${driver!.car} در راه است', kind: 1);
    if (profile.shareAuto) {
      tripShared = true;
      _log(EventKind.shared, 'اشتراک‌گذاری خودکار فعال شد',
          'مشخصات سفر برای مخاطب اضطراری ارسال شد');
    }
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(milliseconds: 300), (_) => _tick());
    notifyListeners();
  }

  int _n = 0;

  /// Part of the route already driven (for the live trail on the map).
  List<LatLng> get traveledPath => (phase == RidePhase.onTrip && _path.isNotEmpty)
      ? _path.sublist(0, min(_idx + 1, _path.length))
      : <LatLng>[];

  void _tick() {
    _n++;
    if (phase == RidePhase.arriving) {
      if (_n.isEven) _tickArriving();
    } else if (phase == RidePhase.waiting) {
      _waitTicks++;
      etaSeconds = 0;
      if (_waitTicks > 48) boardNow();
    } else if (phase == RidePhase.onTrip) {
      _tickTrip();
    }
  }

  void _tickArriving() {
    _idx = min(_idx + 1, _path.length - 1);
    driverPos = _path[_idx];
    progress = _idx / (_path.length - 1);
    etaSeconds = ((1 - progress) * _initialEta).round();
    speedKmh = 24 + _rng.nextInt(14).toDouble();
    if (_idx >= _path.length - 1) {
      phase = RidePhase.waiting;
      _waitTicks = 0;
      speedKmh = 0;
      addNote('راننده رسید', 'کد سفر $tripPin را هنگام سوار شدن اعلام کنید', kind: 1);
      _log(EventKind.arrived, 'راننده به مبدا رسید',
          'کد سفر $tripPin برای تایید ورود به خودرو',
          severity: 1);
    }
    notifyListeners();
  }

  void boardNow() {
    if (phase != RidePhase.waiting) return;
    _log(EventKind.boarded, 'ورود مسافر به خودرو تایید شد',
        'کد سفر توسط راننده وارد شد • صندلی عقب/سرنشین ثبت شد',
        severity: 1);
    final r = route!;
    approachPath = [];
    approachSegs = [];
    _path = GeoService.resample(r.points, 240);
    _idx = 0;
    driverPos = _path.first;
    progress = 0;
    distanceDone = 0;
    _lastLevel = r.levelAt(0);
    _doneMarks.clear();
    phase = RidePhase.onTrip;
    phaseStart = DateTime.now();
    _log(EventKind.started, 'سفر آغاز شد',
        'مسیر «${r.title}» • ${r.distanceKm.toStringAsFixed(1)} کیلومتر • پایش لحظه‌ای فعال');
    notifyListeners();
  }

  void _tickTrip() {
    final r = route!;
    if (_stopTicks > 0) {
      _stopTicks--;
      speedKmh = 0;
      if (_stopTicks == 0) {
        _log(EventKind.resumed, 'خودرو دوباره حرکت کرد', 'توقف غیرعادی پایان یافت', severity: 1);
      }
      notifyListeners();
      return;
    }
    _idx = min(_idx + 1, _path.length - 1);
    progress = _idx / (_path.length - 1);
    var pos = _path[_idx];
    if (_devTicks > 0) {
      _devTicks--;
      pos = LatLng(pos.latitude + 0.0016, pos.longitude - 0.0012);
      if (_devTicks == 0) {
        deviationActive = false;
        _log(EventKind.checkpoint, 'بازگشت به مسیر', 'خودرو دوباره روی مسیر اصلی قرار گرفت', severity: 1);
      }
    }
    driverPos = pos;
    final level = r.levelAt(progress);
    const base = [46, 30, 13];
    speedKmh = (base[level] + _rng.nextInt(9) - 4).toDouble();
    distanceDone = r.distanceKm * progress;
    etaSeconds = ((1 - progress) * durationFor(vehicle) * 60).round();
    gpsAccuracy = 4 + _rng.nextInt(5);
    if (_rng.nextInt(40) == 0 && battery > 20) battery--;

    if (level != _lastLevel) {
      if (level == 2) {
        _log(EventKind.traffic, 'ورود به ترافیک سنگین', 'زمان رسیدن بازمحاسبه شد', severity: 2);
      } else if (level < _lastLevel && _lastLevel == 2) {
        _log(EventKind.traffic, 'خروج از ترافیک سنگین', 'سرعت جریان عادی شد', severity: 1);
      }
      _lastLevel = level;
    }
    for (final m in [0.25, 0.5, 0.75]) {
      if (progress >= m && !_doneMarks.contains(m)) {
        _doneMarks.add(m);
        _log(EventKind.checkpoint, 'کنترل مسیر: ${(m * 100).round()}٪ طی شد',
            'روی مسیر • سرعت ${speedKmh.round()} کیلومتر بر ساعت • GPS ±$gpsAccuracy متر',
            severity: 1);
      }
    }
    if (progress >= .9 && !_doneMarks.contains(.9)) {
      _doneMarks.add(.9);
      _log(EventKind.destination, 'نزدیک مقصد هستید', 'کمتر از ۳۰۰ متر تا مقصد');
    }
    if (_idx >= _path.length - 1) {
      _complete();
      return;
    }
    notifyListeners();
  }

  void _complete() {
    _timer?.cancel();
    final r = route!;
    final q = _locked ?? quote(vehicle);
    _log(EventKind.destination, 'رسیدن به مقصد', dest!.name, severity: 1);
    _log(EventKind.payment, 'پرداخت ${pay.title}', '${q.total} تومان', severity: 1);
    final trip = Trip(
      id: 'T${DateTime.now().millisecondsSinceEpoch}',
      from: pickup!,
      to: dest!,
      vehicle: vehicle,
      fare: q.total.toDouble(),
      discount: q.discount.toDouble(),
      distanceKm: r.distanceKm,
      durationMin: durationFor(vehicle),
      date: DateTime.now(),
      completed: true,
      driver: driver!,
      pay: pay,
      route: GeoService.resample(r.points, 50),
      events: List.of(events),
      routeLabel: r.title,
    );
    trips.insert(0, trip);
    if (pay == PayMethod.wallet) {
      wallet -= q.total;
      txs.insert(0, WalletTx('tx${DateTime.now().microsecondsSinceEpoch}',
          'سفر به ${dest!.name}', -q.total.toDouble(), DateTime.now()));
    }
    addRecent(dest!);
    addNote('سفر به ${dest!.name} تمام شد', 'مبلغ ${Fa.toman(q.total)} • لطفاً به راننده امتیاز دهید', kind: 1);
    awardPoints(10);
    lastCompleted = trip;
    phase = RidePhase.completed;
    speedKmh = 0;
    progress = 1;
    touch();
  }

  void cancelRide() {
    _timer?.cancel();
    _searchTimer?.cancel();
    if (phase == RidePhase.arriving || phase == RidePhase.waiting) {
      _log(EventKind.cancelled, 'سفر توسط مسافر لغو شد', 'قبل از ورود به خودرو', severity: 2);
      trips.insert(
        0,
        Trip(
          id: 'T${DateTime.now().millisecondsSinceEpoch}',
          from: pickup!,
          to: dest!,
          vehicle: vehicle,
          fare: 0,
          distanceKm: route?.distanceKm ?? 0,
          durationMin: 0,
          date: DateTime.now(),
          completed: false,
          driver: driver!,
          pay: pay,
          route: [],
          events: List.of(events),
        ),
      );
    }
    _reset(keepDestination: true);
    phase = RidePhase.planning;
    touch();
  }

  Future<void> submitRating(int stars, List<String> tags, String review, int tip) async {
    final t = lastCompleted;
    if (t != null) {
      t.rating = stars;
      t.tags = tags;
      t.review = review;
      t.tip = tip;
      if (tip > 0) {
        if (t.pay == PayMethod.wallet) {
          wallet = max(0, wallet - tip);
          txs.insert(0, WalletTx('tx${DateTime.now().microsecondsSinceEpoch}',
              'انعام به ${t.driver.name}', -tip.toDouble(), DateTime.now()));
        }
      }
    }
    touch();
  }

  void finishAndReset() {
    _reset();
    notifyListeners();
  }

  void _reset({bool keepDestination = false}) {
    _timer?.cancel();
    _searchTimer?.cancel();
    driver = null;
    driverPos = null;
    approachPath = [];
    approachSegs = [];
    progress = 0;
    etaSeconds = 0;
    speedKmh = 0;
    distanceDone = 0;
    sosActive = false;
    deviationActive = false;
    tripShared = false;
    _stopTicks = 0;
    _devTicks = 0;
    if (!keepDestination) {
      phase = RidePhase.idle;
      dest = null;
      routeOptions = [];
      promo = null;
      events = [];
      lastCompleted = null;
      _locked = null;
      pickup = myPlace;
    }
  }

  // ═════════════════ monitoring / safety ═════════════════
  void _log(EventKind k, String title, String detail, {int severity = 0}) {
    events.add(TripEvent(DateTime.now(), k, title, detail, severity: severity));
  }

  void toggleShare() {
    tripShared = !tripShared;
    _log(EventKind.shared, tripShared ? 'لینک سفر اشتراک‌گذاری شد' : 'اشتراک‌گذاری متوقف شد',
        tripShared ? 'مخاطبان می‌توانند مسیر را زنده ببینند' : '');
    notifyListeners();
  }

  void triggerSos() {
    if (sosActive) return;
    sosActive = true;
    addNote('هشدار SOS ارسال شد', 'اپراتور پشتیبانی در حال پیگیری سفر شماست', kind: 3);
    _log(EventKind.sos, 'دکمه SOS فعال شد', 'موقعیت دقیق و صدا برای اپراتور ارسال شد', severity: 3);
    notifyListeners();
    Timer(const Duration(seconds: 4), () {
      if (!sosActive) return;
      _log(EventKind.support, 'اپراتور پشتیبانی متصل شد',
          'اپراتور در حال بررسی وضعیت سفر شما است', severity: 2);
      notifyListeners();
    });
  }

  void cancelSos() {
    if (!sosActive) return;
    sosActive = false;
    _log(EventKind.support, 'وضعیت اضطراری پایان یافت', 'توسط مسافر تایید شد', severity: 1);
    notifyListeners();
  }

  void simulateDeviation() {
    if (phase != RidePhase.onTrip || _devTicks > 0) return;
    _devTicks = 16;
    deviationActive = true;
    _log(EventKind.deviation, 'انحراف از مسیر شناسایی شد',
        'فاصله از مسیر ۲۸۰ متر • اپراتور مطلع شد', severity: 2);
    notifyListeners();
  }

  void simulateStop() {
    if (phase != RidePhase.onTrip || _stopTicks > 0) return;
    _stopTicks = 14;
    _log(EventKind.stop, 'توقف غیرعادی خودرو',
        'بیش از ۳۰ ثانیه بدون حرکت در مسیر • بررسی خودکار', severity: 2);
    notifyListeners();
  }

  void contactSupportLog() {
    _log(EventKind.support, 'تماس با پشتیبانی', 'مسافر با اپراتور تماس گرفت');
    notifyListeners();
  }

  // ═════════════════ demo data ═════════════════
  void _seedDemo() {
    final g = Gazetteer.places;
    Place by(String n) => g.firstWhere((p) => p.name == n);
    final defs = <List<dynamic>>[
      ['میدان ونک', 'برج میلاد', VehicleType.economy, 1, 9, 5],
      ['دانشگاه تهران', 'میدان تجریش', VehicleType.bike, 3, 17, 5],
      ['برج آزادی', 'فرودگاه مهرآباد', VehicleType.comfort, 6, 6, 4],
      ['میدان ولیعصر', 'پل طبیعت', VehicleType.economy, 11, 20, 5],
      ['راه‌آهن تهران', 'بازار بزرگ تهران', VehicleType.premium, 19, 12, 3],
    ];
    final now = DateTime.now();
    for (var i = 0; i < defs.length; i++) {
      final d = defs[i];
      final from = by(d[0] as String);
      final to = by(d[1] as String);
      final v = d[2] as VehicleType;
      final date = DateTime(now.year, now.month, now.day, d[4] as int, 10 + i * 7)
          .subtract(Duration(days: d[3] as int));
      final pts = GeoService.curve(from.pos, to.pos, 0.06, n: 40);
      final km = GeoService.pathKm(pts) * 1.2;
      final min = km / 28 * 60;
      final fare = v.fareFor(km, min, 1.0);
      final drv = Driver.random(v, _rng);
      trips.add(Trip(
        id: 'seed$i',
        from: from,
        to: to,
        vehicle: v,
        fare: fare,
        distanceKm: km,
        durationMin: min,
        date: date,
        completed: true,
        driver: drv,
        pay: i.isEven ? PayMethod.wallet : PayMethod.cash,
        route: pts,
        events: _standardEvents(date, from, to, min, drv),
        rating: d[5] as int,
        tags: (d[5] as int) >= 4 ? ['رانندگی ایمن', 'مودب'] : [],
      ));
      if (i.isEven) {
        txs.add(WalletTx('seedtx$i', 'سفر به ${to.name}', -fare, date));
      }
    }
    txs.add(WalletTx('seedtx_top', 'افزایش اعتبار', 300000, now.subtract(const Duration(days: 20))));
    txs.sort((a, b) => b.date.compareTo(a.date));
    recents = [by('میدان ونک'), by('برج میلاد'), by('پل طبیعت')];
    addNote('به سفرو خوش آمدید 👋', 'اولین سفرتان را درخواست کنید؛ با کد SAFARO20 تخفیف ۲۰٪ بگیرید.', kind: 2);
    addNote('نکته ایمنی', 'کد ۴ رقمی سفر را فقط هنگام سوار شدن به راننده بگویید.', kind: 3);
    addNote('دعوت از دوستان', 'برای هر دعوت ۲۰ هزار تومان اعتبار هدیه بگیرید.', kind: 2);
  }

  List<TripEvent> _standardEvents(DateTime t, Place from, Place to, double min, Driver d) {
    TripEvent e(int sec, EventKind k, String title, String det, [int sev = 0]) =>
        TripEvent(t.add(Duration(seconds: sec)), k, title, det, severity: sev);
    final total = (min * 60).round();
    return [
      e(0, EventKind.requested, 'درخواست سفر ثبت شد', '${from.name} ← ${to.name}'),
      e(22, EventKind.assigned, 'راننده تخصیص داده شد', '${d.name} • ${d.car}', 1),
      e(250, EventKind.arrived, 'راننده به مبدا رسید', 'در انتظار تایید ورود', 1),
      e(300, EventKind.boarded, 'ورود مسافر به خودرو تایید شد', 'کد سفر تایید شد', 1),
      e(305, EventKind.started, 'سفر آغاز شد', 'پایش لحظه‌ای فعال'),
      e(305 + total ~/ 2, EventKind.checkpoint, 'کنترل مسیر: ۵۰٪ طی شد', 'روی مسیر', 1),
      e(305 + total, EventKind.destination, 'رسیدن به مقصد', to.name, 1),
      e(320 + total, EventKind.payment, 'پرداخت انجام شد', '', 1),
    ];
  }

  @override
  void dispose() {
    _timer?.cancel();
    _searchTimer?.cancel();
    super.dispose();
  }
}
