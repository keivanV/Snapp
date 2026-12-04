import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:latlong2/latlong.dart';
import '../services/geo_service.dart';

// ───────────────────────── chains & stores ─────────────────────────

class Chain {
  final String id;
  final String name;
  final String tagline;
  final Color color;
  final IconData icon;
  final double priceFactor;
  const Chain(this.id, this.name, this.tagline, this.color, this.icon, this.priceFactor);
}

const kChains = <Chain>[
  Chain('ofogh', 'افق کوروش', 'هایپرمارکت زنجیره‌ای', Color(0xFFE53935),
      Icons.storefront_rounded, 1.0),
  Chain('jumbo', 'جانبو', 'سوپرمارکت بزرگ', Color(0xFFFF8F00),
      Icons.shopping_basket_rounded, 0.97),
  Chain('haft', 'هفت', 'فروشگاه محلی', Color(0xFF2E9E5B),
      Icons.local_grocery_store_rounded, 1.03),
  Chain('daily', 'دیلی', 'خرید روزانه', Color(0xFF1E88E5),
      Icons.shopping_cart_rounded, 1.05),
];

class Store {
  final String id;
  final Chain chain;
  final String branch;
  final LatLng pos;
  final double km;
  final double rating;
  final int pickMin;
  const Store(this.id, this.chain, this.branch, this.pos, this.km, this.rating, this.pickMin);

  String get title => '${chain.name} • $branch';
}

/// Builds demo branches around [c]. Replace with a real stores API later.
List<Store> generateStores(LatLng c) {
  final rng = Random((c.latitude * 1000).round() * 31 + (c.longitude * 1000).round());
  const branches = [
    'شعبه مرکزی',
    'شعبه شمالی',
    'شعبه شرقی',
    'شعبه غربی',
    'شعبه جنوبی',
    'شعبه بلوار',
  ];
  final out = <Store>[];
  for (final ch in kChains) {
    final names = List<String>.of(branches)..shuffle(rng);
    for (var i = 0; i < 3; i++) {
      final ang = rng.nextDouble() * 2 * pi;
      final r = 0.4 + rng.nextDouble() * 2.6;
      final dLat = r * cos(ang) / 111.0;
      final dLng = r * sin(ang) / (111.0 * cos(c.latitude * pi / 180));
      final pos = LatLng(c.latitude + dLat, c.longitude + dLng);
      final km = GeoService.km(c, pos);
      final rating = 4.0 + rng.nextInt(10) / 10.0;
      final pick = (8 + km * 6).round();
      out.add(Store('${ch.id}$i', ch, names[i], pos, km, rating, pick));
    }
  }
  out.sort((a, b) => a.km.compareTo(b.km));
  return out;
}

// ───────────────────────── catalog ─────────────────────────

enum Zone { shelf, fridge, freezer }

class Product {
  final String id;
  final String name;
  final String emoji;
  final String unit;
  final int price;
  final int stock;
  const Product(this.id, this.name, this.emoji, this.unit, this.price, this.stock);
}

class Section {
  final String id;
  final String title;
  final IconData icon;
  final Zone zone;
  final List<Product> products;
  const Section(this.id, this.title, this.icon, this.zone, this.products);
}

const _base = <Section>[
  Section('veg', 'میوه و سبزی', Icons.eco_rounded, Zone.shelf, [
    Product('v1', 'سیب قرمز', '🍎', 'کیلو', 62000, 14),
    Product('v2', 'موز', '🍌', 'کیلو', 85000, 9),
    Product('v3', 'انگور', '🍇', 'کیلو', 120000, 6),
    Product('v4', 'هویج', '🥕', 'کیلو', 28000, 18),
    Product('v5', 'گوجه‌فرنگی', '🍅', 'کیلو', 45000, 16),
    Product('v6', 'خیار', '🥒', 'کیلو', 38000, 12),
    Product('v7', 'لیمو ترش', '🍋', 'کیلو', 70000, 8),
    Product('v8', 'کاهو', '🥬', 'عدد', 35000, 10),
    Product('v9', 'هلو', '🍑', 'کیلو', 98000, 7),
    Product('v10', 'پرتقال', '🍊', 'کیلو', 58000, 15),
    Product('v11', 'هندوانه', '🍉', 'کیلو', 22000, 11),
    Product('v12', 'توت‌فرنگی', '🍓', 'بسته', 110000, 6),
  ]),
  Section('bakery', 'نان و شیرینی', Icons.bakery_dining_rounded, Zone.shelf, [
    Product('b1', 'نان بربری', '🍞', 'عدد', 12000, 20),
    Product('b2', 'باگت', '🥖', 'عدد', 25000, 11),
    Product('b3', 'کروسان', '🥐', 'عدد', 32000, 9),
    Product('b4', 'کلوچه', '🍪', 'بسته', 48000, 14),
    Product('b5', 'دونات', '🍩', 'عدد', 28000, 8),
    Product('b6', 'کیک یزدی', '🧁', 'عدد', 22000, 12),
    Product('b7', 'نان سنگک', '🫓', 'عدد', 18000, 12),
    Product('b8', 'کیک شکلاتی', '🍰', 'عدد', 65000, 7),
    Product('b9', 'پیراشکی', '🥟', 'عدد', 20000, 10),
    Product('b10', 'شیرینی دانمارکی', '🥮', 'عدد', 30000, 9),
    Product('b11', 'نان تست', '🍞', 'بسته', 42000, 13),
    Product('b12', 'بیسکویت', '🍪', 'بسته', 26000, 16),
  ]),
  Section('snack', 'تنقلات', Icons.cookie_rounded, Zone.shelf, [
    Product('s1', 'پاپ‌کورن', '🍿', 'بسته', 35000, 15),
    Product('s2', 'شکلات', '🍫', 'عدد', 55000, 17),
    Product('s3', 'بادام‌زمینی', '🥜', 'بسته', 42000, 12),
    Product('s4', 'پرتزل نمکی', '🥨', 'بسته', 38000, 10),
    Product('s5', 'آبنبات', '🍬', 'بسته', 18000, 20),
    Product('s6', 'ذرت مکزیکی', '🌽', 'بسته', 44000, 9),
    Product('s7', 'چیپس', '🥔', 'بسته', 32000, 18),
    Product('s8', 'پفک', '🧀', 'بسته', 20000, 22),
    Product('s9', 'فندق', '🌰', 'بسته', 90000, 8),
    Product('s10', 'بستنی چوبی', '🍦', 'عدد', 30000, 12),
    Product('s11', 'ویفر', '🍫', 'بسته', 24000, 19),
    Product('s12', 'آدامس', '🫧', 'بسته', 15000, 25),
  ]),
  Section('pantry', 'کنسرو و خشکبار', Icons.inventory_2_rounded, Zone.shelf, [
    Product('p1', 'برنج', '🍚', 'کیسه', 390000, 6),
    Product('p2', 'ماکارونی', '🍝', 'بسته', 38000, 18),
    Product('p3', 'کنسرو ماهی', '🥫', 'قوطی', 62000, 13),
    Product('p4', 'عسل', '🍯', 'شیشه', 280000, 5),
    Product('p5', 'نودل', '🍜', 'بسته', 28000, 14),
    Product('p6', 'روغن آفتابگردان', '🌻', 'بطری', 185000, 7),
    Product('p7', 'رب گوجه', '🥫', 'قوطی', 45000, 14),
    Product('p8', 'چای', '🍵', 'بسته', 210000, 9),
    Product('p9', 'شکر', '🧂', 'کیسه', 60000, 15),
    Product('p10', 'نمک', '🧂', 'بسته', 12000, 24),
    Product('p11', 'عدس', '🫘', 'بسته', 58000, 13),
    Product('p12', 'حبوبات مخلوط', '🫘', 'بسته', 72000, 10),
  ]),
  Section('dairy', 'یخچال لبنیات', Icons.kitchen_rounded, Zone.fridge, [
    Product('d1', 'شیر', '🥛', 'بطری', 38000, 16),
    Product('d2', 'پنیر', '🧀', 'بسته', 95000, 10),
    Product('d3', 'تخم‌مرغ', '🥚', 'شانه', 160000, 8),
    Product('d4', 'کره', '🧈', 'بسته', 78000, 9),
    Product('d5', 'ماست', '🥣', 'ظرف', 42000, 13),
    Product('d6', 'دسر شیری', '🍮', 'عدد', 25000, 12),
    Product('d7', 'دوغ', '🥛', 'بطری', 28000, 14),
    Product('d8', 'خامه', '🍶', 'بسته', 36000, 9),
    Product('d9', 'پنیر پیتزا', '🧀', 'بسته', 120000, 8),
    Product('d10', 'شیر کاکائو', '🥛', 'عدد', 22000, 17),
    Product('d11', 'کشک', '🥣', 'ظرف', 48000, 7),
    Product('d12', 'ماست یونانی', '🥣', 'ظرف', 55000, 10),
  ]),
  Section('drinks', 'یخچال نوشیدنی', Icons.local_drink_rounded, Zone.fridge, [
    Product('k1', 'نوشابه', '🥤', 'بطری', 38000, 20),
    Product('k2', 'آبمیوه', '🧃', 'پاکت', 32000, 15),
    Product('k3', 'آب معدنی', '💧', 'بطری', 12000, 25),
    Product('k4', 'چای سرد', '🍵', 'بطری', 28000, 11),
    Product('k5', 'آب پرتقال', '🍊', 'بطری', 45000, 9),
    Product('k6', 'قهوه سرد', '☕', 'قوطی', 60000, 7),
    Product('k7', 'دلستر', '🥤', 'بطری', 30000, 13),
    Product('k8', 'شربت آلبالو', '🍒', 'بطری', 52000, 8),
    Product('k9', 'نوشابه رژیمی', '🥤', 'قوطی', 34000, 12),
  ]),
  Section('meat', 'یخچال پروتئین', Icons.set_meal_rounded, Zone.fridge, [
    Product('m1', 'مرغ', '🍗', 'بسته', 210000, 8),
    Product('m2', 'گوشت قرمز', '🥩', 'بسته', 480000, 5),
    Product('m3', 'ماهی', '🐟', 'بسته', 350000, 6),
    Product('m4', 'سوسیس', '🌭', 'بسته', 120000, 10),
    Product('m5', 'ژامبون', '🥓', 'بسته', 135000, 9),
    Product('m6', 'میگو', '🦐', 'بسته', 520000, 4),
    Product('m7', 'کالباس', '🥓', 'بسته', 98000, 11),
    Product('m8', 'همبرگر', '🍔', 'بسته', 160000, 9),
    Product('m9', 'ناگت مرغ', '🍗', 'بسته', 185000, 8),
  ]),
  Section('freezer', 'فریزر', Icons.ac_unit_rounded, Zone.freezer, [
    Product('f1', 'بستنی', '🍦', 'عدد', 45000, 14),
    Product('f2', 'پیتزا یخ‌زده', '🍕', 'عدد', 140000, 7),
    Product('f3', 'سیب‌زمینی سرخ‌شده', '🍟', 'بسته', 95000, 9),
    Product('f4', 'دامپلینگ', '🥟', 'بسته', 110000, 8),
    Product('f5', 'یخ', '🧊', 'کیسه', 30000, 10),
    Product('f6', 'مخلوط سبزی', '🥦', 'بسته', 70000, 11),
  ]),
];

List<Section> buildCatalog(Chain ch) => [
      for (final s in _base)
        Section(s.id, s.title, s.icon, s.zone, [
          for (final p in s.products)
            Product(p.id, p.name, p.emoji, p.unit,
                ((p.price * ch.priceFactor) / 500).round() * 500, p.stock),
        ]),
    ];

// ───────────────────────── shared inventory ─────────────────────────

/// One shelf-stock table per store, shared by everyone who opens that store
/// during this app session. Cart reservations are taken from it immediately and
/// handed back when the shopper removes an item or leaves without ordering.
/// (With a real backend this class is where the server/websocket would plug in.)
class StockHub {
  static final Map<String, Map<String, int>> _stores = {};

  static Map<String, int> shelfFor(Store store, List<Section> sections) {
    return _stores.putIfAbsent(store.id, () {
      final m = <String, int>{};
      for (final sec in sections) {
        for (final p in sec.products) {
          m[p.id] = p.stock;
        }
      }
      return m;
    });
  }
}

// ───────────────────────── live store ─────────────────────────

/// Simulates a live feed of one store: other shoppers take items, shelves are
/// restocked, fridge temperatures fluctuate. Items added to the cart are taken
/// off the shelf (reserved) so they can't be "stolen" by the simulation.
class LiveStore extends ChangeNotifier {
  final Store store;
  final List<Section> sections;
  final Map<String, Product> byId = {};
  late final Map<String, int> shelf;
  final Map<String, int> cart = {};
  final Random _rng = Random();
  Timer? _timer;
  bool _dead = false;

  String ticker = 'اتصال زنده به فروشگاه برقرار شد';
  IconData tickerIcon = Icons.wifi_tethering_rounded;
  String? flashId;
  int flashDelta = 0; // +1 stock went up, -1 went down
  /// Latest signed change shown on the shelf (+1 or -1). Cleared after ~1.1s.
  final Map<String, int> flashAmounts = {};
  /// Bumps every time a product flashes, so the +1/−1 animation restarts.
  final Map<String, int> flashSeq = {};
  final Map<String, int> _flashTok = {};
  /// Aisle the shopper is standing in front of. Live ±1 events prefer it.
  int watchedSection = 0;

  int viewers = 4;
  double fridgeTemp = 4.0;
  double freezerTemp = -18.0;

  LiveStore(this.store) : sections = buildCatalog(store.chain) {
    for (final s in sections) {
      for (final p in s.products) {
        byId[p.id] = p;
      }
    }
    shelf = StockHub.shelfFor(store, sections);
    viewers = 3 + _rng.nextInt(5);
    _timer = Timer.periodic(const Duration(milliseconds: 1400), (_) => _tick());
  }

  void watchSection(int index) {
    if (index < 0 || index >= sections.length) return;
    watchedSection = index;
  }

  void _tick() {
    if (_dead) return;
    final focused = sections[watchedSection].products;
    final onThisShelf = focused.isNotEmpty && _rng.nextDouble() < 0.88;
    final pool = onThisShelf ? focused : byId.values.toList();
    if (pool.isEmpty) return;
    final p = pool[_rng.nextInt(pool.length)];
    final left = shelf[p.id] ?? 0;
    final takeBias = left <= 0 ? 0.0 : (left >= p.stock ? 0.82 : 0.52);
    final take = _rng.nextDouble() < takeBias;
    if (take) {
      shelf[p.id] = left - 1;
      ticker = 'یک مشتری «${p.name}» را برداشت';
      tickerIcon = Icons.remove_rounded;
      _flash(p.id, -1);
    } else {
      shelf[p.id] = left + 1;
      ticker = 'یک مشتری از خرید «${p.name}» منصرف شد';
      tickerIcon = Icons.add_rounded;
      _flash(p.id, 1);
    }
    viewers = (viewers + (_rng.nextBool() ? 1 : -1)).clamp(2, 11).toInt();
    fridgeTemp = 4.0 + (_rng.nextDouble() - .5) * 1.4;
    freezerTemp = -18.0 + (_rng.nextDouble() - .5) * 1.6;
    notifyListeners();
  }

  void _flash(String id, int delta) {
    flashId = id;
    flashDelta = delta;
    flashAmounts[id] = delta;
    final tok = (_flashTok[id] ?? 0) + 1;
    _flashTok[id] = tok;
    flashSeq[id] = tok;
    Timer(const Duration(milliseconds: 1100), () {
      if (_dead || _flashTok[id] != tok) return;
      flashAmounts.remove(id);
      if (flashId == id) flashId = null;
      notifyListeners();
    });
  }

  bool add(Product p) {
    final left = shelf[p.id] ?? 0;
    if (left <= 0) return false;
    shelf[p.id] = left - 1;
    cart[p.id] = (cart[p.id] ?? 0) + 1;
    ticker = '«${p.name}» به سبد شما اضافه شد';
    tickerIcon = Icons.add_shopping_cart_rounded;
    _flash(p.id, -1);
    notifyListeners();
    return true;
  }

  void remove(Product p) {
    final q = cart[p.id] ?? 0;
    if (q <= 0) return;
    if (q == 1) {
      cart.remove(p.id);
    } else {
      cart[p.id] = q - 1;
    }
    shelf[p.id] = (shelf[p.id] ?? 0) + 1;
    ticker = '«${p.name}» از سبد برگشت؛ موجودی افزوده شد';
    tickerIcon = Icons.undo_rounded;
    _flash(p.id, 1);
    notifyListeners();
  }

  /// Called after a successful order (items are bought, not returned).
  void clearCart() {
    cart.clear();
    notifyListeners();
  }

  int get itemCount => cart.values.fold(0, (a, b) => a + b);

  int get subtotal {
    var t = 0;
    cart.forEach((id, q) => t += (byId[id]?.price ?? 0) * q);
    return t;
  }

  int get deliveryFee => ((12000 + store.km * 4000) / 500).round() * 500;

  int get total => subtotal + (cart.isEmpty ? 0 : deliveryFee);

  int inCartFor(Section s) {
    var n = 0;
    for (final p in s.products) {
      n += cart[p.id] ?? 0;
    }
    return n;
  }

  @override
  void dispose() {
    _dead = true;
    _timer?.cancel();
    // shopper left without ordering → reserved items go back on the shelf
    cart.forEach((id, q) => shelf[id] = (shelf[id] ?? 0) + q);
    cart.clear();
    super.dispose();
  }
}
