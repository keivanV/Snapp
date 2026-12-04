import 'dart:math' as math;
import 'dart:ui' show MaskFilter, BlurStyle;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../legacy/theme.dart';
import '../core/utils.dart';
import '../models/shop_models.dart';
import '../state/app_state.dart';
import '../widgets/chain_style.dart';
import '../legacy/common.dart';
import '../widgets/store_3d_view.dart';
import 'order_tracking_screen.dart';

Color _zoneColor(Zone z, Color chain) => switch (z) {
      Zone.shelf => chain,
      Zone.fridge => Brand.cyan,
      Zone.freezer => const Color(0xFF60A5FA),
    };

/// Step 2: live view of the store — shelves, fridges and freezer. Items are
/// added to the cart in real time while stock changes under the user's eyes.
class StoreLiveScreen extends StatefulWidget {
  final Store store;
  const StoreLiveScreen({super.key, required this.store});

  @override
  State<StoreLiveScreen> createState() => _StoreLiveScreenState();
}

class _StoreLiveScreenState extends State<StoreLiveScreen> {
  late final LiveStore _live = LiveStore(widget.store);
  int _sec = 0;
  bool _view3d = true;

  @override
  void dispose() {
    _live.dispose();
    super.dispose();
  }

  bool _add(Product p) {
    if (_live.add(p)) {
      HapticFeedback.selectionClick();
      return true;
    }
    toast(context, 'موجودی «${p.name}» تمام شد', error: true);
    return false;
  }

  Future<void> _openCart() async {
      final raw = await showModalBottomSheet(
        context: context,
        isScrollControlled: true,
        backgroundColor: Colors.transparent,
        builder: (_) => _CartSheet(live: _live),
      );
      final res = raw is Map<String, int>
          ? raw
          : (raw is Map ? raw.cast<String, int>() : null);
      if (res == null || !mounted) return;
    await showDialog<void>(
      context: context,
      builder: (ctx) => Dialog(
        child: Padding(
          padding: const EdgeInsets.all(22),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const IconCircle(icon: Icons.check_rounded, color: Brand.ok, size: 68),
              const SizedBox(height: 16),
              const Text('سفارش شما ثبت شد 🎉',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900)),
              const SizedBox(height: 8),
              Text(
                'پیک سفرو در حال جمع‌آوری کالاها از ${widget.store.title} است '
                'و حدود ${Fa.mins((res['eta'] ?? 30).toDouble())} دیگر به شما می‌رسد.\n'
                'مبلغ پرداختی: ${Fa.toman(res['total'] ?? 0)}',
                textAlign: TextAlign.center,
                style: TextStyle(color: ctx.p.sub, height: 1.7),
              ),
              const SizedBox(height: 18),
              GradientButton(
                  label: 'پیگیری زنده سفارش',
                  icon: Icons.delivery_dining_rounded,
                  onPressed: () => Navigator.of(ctx).pop()),
            ],
          ),
        ),
      ),
    );
    if (!mounted) return;
    final nav = Navigator.of(context);
    nav.pop(); // leave the store, back to the shops map
    nav.push(fadeRoute(OrderTrackingScreen(
      store: widget.store,
      total: res['total'] ?? 0,
      items: res['items'] ?? 1,
      etaMin: res['eta'] ?? 30,
    )));
  }

  @override
  Widget build(BuildContext context) {
    final ch = widget.store.chain;
    final p = context.p;
    return Scaffold(
      backgroundColor: p.dark ? Color.lerp(p.bg, ch.color, .14) : chainPageBg(ch),
      body: AnimatedBuilder(
        animation: _live,
        builder: (context, _) {
          _live.watchSection(_sec);
          final sec = _live.sections[_sec];
          return Column(
            children: [
              _header(context),
              _sectionBar(context),
              Expanded(
                child: Stack(
                  children: [
                    if (!_view3d)
                      Positioned.fill(child: ChainPattern(chain: ch, onLight: true)),
                    Positioned.fill(child: _body(sec, ch)),
                  ],
                ),
              ),
              _cartBar(context),
            ],
          );
        },
      ),
    );
  }

  Widget _body(Section sec, Chain ch) {
    return _view3d
                    ? Store3DView(
                        key: ValueKey('3d-${widget.store.id}'),
                        live: _live,
                        chain: ch,
                        sectionIndex: _sec,
                        onSectionChanged: (i) {
                          _live.watchSection(i);
                          setState(() => _sec = i);
                        },
                        onAdd: _add,
                      )
                    : AnimatedSwitcher(
                        duration: const Duration(milliseconds: 280),
                        child: SingleChildScrollView(
                          key: ValueKey(sec.id),
                          padding: const EdgeInsets.fromLTRB(14, 6, 14, 18),
                          child: _Aisle(
                            live: _live,
                            section: sec,
                            chain: ch,
                            onAdd: (p) => _add(p),
                          ),
                        ),
                      );
  }

  // ───────────── header ─────────────
  Widget _header(BuildContext context) {
    final ch = widget.store.chain;
    final t = chainTheme(ch);
    final cut = t.style == ChainStyle.hyper || t.style == ChainStyle.jumbo;
    // every chain has its own header silhouette
    final radius = t.style == ChainStyle.fresh
        ? const BorderRadius.vertical(bottom: Radius.circular(42))
        : (cut || t.style == ChainStyle.local
            ? BorderRadius.zero
            : const BorderRadius.vertical(bottom: Radius.circular(30)));
    final box = Container(
      decoration: BoxDecoration(
        gradient: t.gradient,
        borderRadius: radius,
        boxShadow: cut
            ? null
            : [BoxShadow(color: alpha(ch.color, .35), blurRadius: 24, offset: const Offset(0, 8))],
      ),
      child: Stack(
        children: [
          Positioned.fill(
            child: ClipRRect(
              borderRadius: radius,
              child: ChainPattern(chain: ch),
            ),
          ),
          SafeArea(
            bottom: false,
            child: Padding(
              padding: EdgeInsets.fromLTRB(14, 8, 14, cut ? 26 : 14),
              child: Column(
                children: [
                  Row(
                    children: [
                      Pressable(
                        onTap: () => Navigator.of(context).pop(),
                        child: Container(
                          width: 42,
                          height: 42,
                          decoration:
                              const BoxDecoration(color: Colors.white24, shape: BoxShape.circle),
                          child: const Icon(Icons.arrow_forward_rounded, color: Colors.white),
                        ),
                      ),
                      const SizedBox(width: 12),
                      ChainLogo(chain: ch, size: 48, ring: true),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(ch.name,
                                style: const TextStyle(
                                    color: Colors.white, fontWeight: FontWeight.w900, fontSize: 18)),
                            Text(t.slogan,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                    color: t.accent, fontWeight: FontWeight.w700, fontSize: 12)),
                            Text('${widget.store.branch} • ${Fa.km(widget.store.km)} تا شما',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(color: Colors.white70, fontSize: 11.5)),
                          ],
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.fromLTRB(8, 0, 12, 0),
                        decoration: BoxDecoration(
                          color: Colors.black26,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: const Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            PulseDot(color: Brand.danger, size: 5),
                            Text('پخش زنده',
                                style: TextStyle(
                                    color: Colors.white, fontWeight: FontWeight.w800, fontSize: 12)),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      Pressable(
                        onTap: () => setState(() => _view3d = !_view3d),
                        child: Container(
                          height: 42,
                          padding: const EdgeInsets.symmetric(horizontal: 11),
                          decoration: BoxDecoration(
                            color: Colors.white24,
                            borderRadius: BorderRadius.circular(21),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                _view3d ? Icons.view_list_rounded : Icons.view_in_ar_rounded,
                                color: Colors.white,
                                size: 20,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                _view3d ? 'قفسه' : 'تور ۳D',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w800,
                                  fontSize: 11.5,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                    decoration: BoxDecoration(
                      color: Colors.white.withAlpha(34),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Row(
                      children: [
                        Icon(_live.tickerIcon, color: Colors.white, size: 18),
                        const SizedBox(width: 8),
                        Expanded(
                          child: AnimatedSwitcher(
                            duration: const Duration(milliseconds: 300),
                            transitionBuilder: (c, a) => FadeTransition(
                              opacity: a,
                              child: SlideTransition(
                                position:
                                    Tween<Offset>(begin: const Offset(0, .5), end: Offset.zero)
                                        .animate(a),
                                child: c,
                              ),
                            ),
                            child: Align(
                              key: ValueKey(_live.ticker),
                              alignment: AlignmentDirectional.centerStart,
                              child: Text(_live.ticker,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.w700,
                                      fontSize: 12.5)),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        const Icon(Icons.people_alt_rounded, color: Colors.white70, size: 16),
                        const SizedBox(width: 4),
                        Text(Fa.digits(_live.viewers),
                            style: const TextStyle(
                                color: Colors.white, fontWeight: FontWeight.w800, fontSize: 12.5)),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
    if (cut) {
      return ClipPath(clipper: ChainHeaderClipper(t.style), child: box);
    }
    if (t.style == ChainStyle.local) {
      return Column(
        mainAxisSize: MainAxisSize.min,
        children: [box, ChainAwning(a: t.primary, b: t.accent)],
      );
    }
    return box;
  }

  // ───────────── section tabs ─────────────
  Widget _sectionBar(BuildContext context) {
    final p = context.p;
    final t = chainTheme(widget.store.chain);
    return SizedBox(
      height: 62,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        itemCount: _live.sections.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (_, i) {
          final s = _live.sections[i];
          final on = i == _sec;
          final c = _zoneColor(s.zone, widget.store.chain.color);
          final n = _live.inCartFor(s);
          return Pressable(
            onTap: () {
              _live.watchSection(i);
              setState(() => _sec = i);
            },
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 220),
              padding: const EdgeInsets.symmetric(horizontal: 14),
              decoration: BoxDecoration(
                color: on ? c : (p.dark ? const Color(0x14FFFFFF) : const Color(0xFFEAEDF6)),
                borderRadius: BorderRadius.circular(t.chipRadius),
                boxShadow: on
                    ? [BoxShadow(color: alpha(c, .4), blurRadius: 12, offset: const Offset(0, 4))]
                    : null,
              ),
              child: Row(
                children: [
                  Icon(s.icon, size: 18, color: on ? Colors.white : c),
                  const SizedBox(width: 6),
                  Text(s.title,
                      style: TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 12.5,
                          color: on ? Colors.white : p.text)),
                  if (n > 0) ...[
                    const SizedBox(width: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                      decoration: BoxDecoration(
                        color: on ? Colors.white : Brand.danger,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(Fa.digits(n),
                          style: TextStyle(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w900,
                              color: on ? c : Colors.white)),
                    ),
                  ],
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  // ───────────── cart bar ─────────────
  Widget _cartBar(BuildContext context) {
    final p = context.p;
    final ch = widget.store.chain;
    final n = _live.itemCount;
    return SafeArea(
      top: false,
      child: AnimatedSize(
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOutCubic,
        child: n == 0
            ? Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.touch_app_rounded, size: 18, color: p.sub),
                    const SizedBox(width: 6),
                    Text('کالاها را از قفسه‌ها انتخاب کنید',
                        style: TextStyle(color: p.sub, fontSize: 12.5)),
                  ],
                ),
              )
            : Padding(
                padding: const EdgeInsets.fromLTRB(14, 8, 14, 12),
                child: Pressable(
                  onTap: _openCart,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    decoration: BoxDecoration(
                      gradient: chainTheme(ch).gradient,
                      borderRadius: BorderRadius.circular(chainTheme(ch).chipRadius + 4),
                      boxShadow: [
                        BoxShadow(color: alpha(ch.color, .45), blurRadius: 18, offset: const Offset(0, 6))
                      ],
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 38,
                          height: 38,
                          decoration: const BoxDecoration(color: Colors.white24, shape: BoxShape.circle),
                          child: Center(
                            child: Text(Fa.digits(n),
                                style: const TextStyle(
                                    color: Colors.white, fontWeight: FontWeight.w900, fontSize: 16)),
                          ),
                        ),
                        const SizedBox(width: 12),
                        const Expanded(
                          child: Text('مشاهده سبد خرید',
                              style: TextStyle(
                                  color: Colors.white, fontWeight: FontWeight.w900, fontSize: 15)),
                        ),
                        Text(Fa.toman(_live.subtotal),
                            style: const TextStyle(
                                color: Colors.white, fontWeight: FontWeight.w900, fontSize: 13.5)),
                        const SizedBox(width: 8),
                        const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.white, size: 16),
                      ],
                    ),
                  ),
                ),
              ),
      ),
    );
  }
}

// ═════════════════════ aisle (shelf / fridge / freezer) ═════════════════════

class _Aisle extends StatelessWidget {
  final LiveStore live;
  final Section section;
  final Chain chain;
  final void Function(Product) onAdd;
  const _Aisle({
    required this.live,
    required this.section,
    required this.chain,
    required this.onAdd,
  });

  Color get chainColor => chain.color;

  List<List<Product>> get _rows {
    final out = <List<Product>>[];
    final ps = section.products;
    for (var i = 0; i < ps.length; i += 3) {
      out.add(ps.sublist(i, math.min(i + 3, ps.length)));
    }
    return out;
  }

  Widget _row(BuildContext context, List<Product> items, Color accent,
      Color boardTop, Color boardBottom,
      {BoxDecoration? board, double boardH = 15, bool isCold = false}) {
    final p = context.p;
    final dividerC = isCold
        ? Colors.white.withAlpha(p.dark ? 28 : 95)
        : (p.dark ? Colors.white10 : Colors.black.withAlpha(16));

    return Column(
      children: [
        Container(
          height: 5,
          margin: const EdgeInsets.symmetric(horizontal: 6),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                (isCold ? const Color(0xFFBDF4FF) : Colors.white).withAlpha(p.dark ? 45 : 150),
                Colors.transparent,
              ],
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.only(top: 4),
          child: IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                for (var i = 0; i < 3; i++) ...[
                  if (i > 0)
                    Container(
                      width: 1.5,
                      margin: const EdgeInsets.symmetric(vertical: 8),
                      color: dividerC,
                    ),
                  Expanded(
                    child: i < items.length
                        ? Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 3),
                            child: _ProductTile(
                              live: live,
                              product: items[i],
                              color: accent,
                              theme: chainTheme(chain),
                              isCrate: section.id == 'veg' || section.id == 'bakery',
                              onAdd: onAdd,
                            ),
                          )
                        : const SizedBox.shrink(),
                  ),
                ],
              ],
            ),
          ),
        ),
        Container(
          height: boardH,
          margin: const EdgeInsets.only(top: 3),
          decoration: board ??
              BoxDecoration(
                gradient: LinearGradient(
                  colors: [boardTop, boardBottom],
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                ),
                borderRadius: BorderRadius.circular(5),
                border: Border(
                  top: BorderSide(color: Colors.white.withAlpha(p.dark ? 45 : 170), width: 1.4),
                  bottom: BorderSide(color: Colors.black.withAlpha(65), width: 1.6),
                ),
                boxShadow: const [
                  BoxShadow(color: Color(0x4D000000), blurRadius: 8, offset: Offset(0, 5)),
                ],
              ),
        ),
        const SizedBox(height: 6),
      ],
    );
  }

  Widget _shelfUnit(BuildContext context, List<List<Product>> rows) {
    final p = context.p;
    final t = chainTheme(chain);
    final dark = p.dark;
    const shadow = BoxShadow(color: Color(0x4D000000), blurRadius: 8, offset: Offset(0, 5));
    List<Color> bg = dark
        ? const [Color(0xFF241E2E), Color(0xFF17141F)]
        : const [Color(0xFFF8F0E7), Color(0xFFEBDCCB)];
    Color borderC = dark ? const Color(0xFF4A3B33) : const Color(0xFFB88C66);
    double radius = 26;
    double bw = 5;
    Color boardTop = dark ? const Color(0xFF8A6F5C) : const Color(0xFFC49A74);
    Color boardBottom = dark ? const Color(0xFF5E4838) : const Color(0xFF9C7550);
    BoxDecoration? board;
    double boardH = 15;
    Widget sign;

    switch (t.style) {
      case ChainStyle.hyper:
        bg = dark
            ? const [Color(0xFF262B38), Color(0xFF181C27)]
            : const [Color(0xFFEEF1F6), Color(0xFFD9DEE8)];
        borderC = t.primary;
        radius = 12;
        boardTop = dark ? const Color(0xFF9AA3B5) : const Color(0xFFCBD2DE);
        boardBottom = dark ? const Color(0xFF626B7D) : const Color(0xFF8E98AB);
        board = BoxDecoration(
          gradient: LinearGradient(
            colors: [boardTop, boardBottom],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ),
          borderRadius: BorderRadius.circular(3),
          border: Border(top: BorderSide(color: t.primary, width: 2.5)),
          boxShadow: const [shadow],
        );
        boardH = 16;
        sign = Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            gradient: t.gradient,
            borderRadius: BorderRadius.circular(5),
            border: Border(bottom: BorderSide(color: t.accent, width: 3)),
          ),
          child: Row(
            children: [
              Icon(section.icon, color: Colors.white, size: 18),
              const SizedBox(width: 8),
              Text(section.title,
                  style: const TextStyle(
                      color: Colors.white, fontWeight: FontWeight.w900, fontSize: 14)),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                decoration:
                    BoxDecoration(color: t.accent, borderRadius: BorderRadius.circular(3)),
                child: const Text('قیمت ویژه',
                    style: TextStyle(
                        color: Color(0xFF1A1A1A), fontWeight: FontWeight.w900, fontSize: 10)),
              ),
            ],
          ),
        );
      case ChainStyle.jumbo:
        bg = dark
            ? const [Color(0xFF2B2412), Color(0xFF1E1A0D)]
            : const [Color(0xFFFFF8E1), Color(0xFFFFECB3)];
        borderC = t.accent;
        radius = 32;
        board = BoxDecoration(
          gradient: LinearGradient(
            begin: const Alignment(-1, 0),
            end: const Alignment(-.86, 0),
            tileMode: TileMode.repeated,
            colors: [t.primary, t.primary, Colors.white, Colors.white],
            stops: const [0, .5, .5, 1],
          ),
          borderRadius: BorderRadius.circular(7),
          boxShadow: const [shadow],
        );
        boardH = 15;
        sign = Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          decoration: BoxDecoration(
            gradient: t.gradient,
            borderRadius: BorderRadius.circular(30),
          ),
          child: Row(
            children: [
              Icon(Icons.star_rounded, color: t.accent, size: 20),
              const SizedBox(width: 6),
              Text(section.title,
                  style: const TextStyle(
                      color: Colors.white, fontWeight: FontWeight.w900, fontSize: 14)),
              const Spacer(),
              Text('تخفیف بزرگ',
                  style: TextStyle(color: t.accent, fontWeight: FontWeight.w900, fontSize: 11)),
            ],
          ),
        );
      case ChainStyle.local:
        sign = Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            gradient: LinearGradient(colors: [t.primary, t.secondary]),
            borderRadius: BorderRadius.circular(14),
          ),
          child: Row(
            children: [
              Icon(section.icon, color: Colors.white, size: 18),
              const SizedBox(width: 8),
              Text(section.title,
                  style: const TextStyle(
                      color: Colors.white, fontWeight: FontWeight.w900, fontSize: 14)),
              const Spacer(),
              Text('تازه و محلی',
                  style: TextStyle(color: t.accent, fontSize: 11, fontWeight: FontWeight.w700)),
            ],
          ),
        );
      case ChainStyle.fresh:
        bg = dark
            ? const [Color(0xFF111B2E), Color(0xFF0C1424)]
            : const [Colors.white, Color(0xFFEEF7F2)];
        borderC = alpha(t.primary, dark ? .55 : .35);
        bw = 1.8;
        radius = 28;
        board = BoxDecoration(
          gradient: LinearGradient(
            colors: [Colors.white.withAlpha(dark ? 110 : 240), alpha(t.primary, .35)],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ),
          borderRadius: BorderRadius.circular(4),
          boxShadow: [BoxShadow(color: alpha(t.primary, .4), blurRadius: 12, offset: const Offset(0, 4))],
        );
        boardH = 9;
        sign = Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          decoration: BoxDecoration(
            color: alpha(t.primary, .1),
            borderRadius: BorderRadius.circular(18),
          ),
          child: Row(
            children: [
              IconCircle(icon: section.icon, color: t.primary, size: 30),
              const SizedBox(width: 10),
              Text(section.title,
                  style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 14)),
              const Spacer(),
              Tag('تازه امروز', color: t.primary, icon: Icons.bolt_rounded),
            ],
          ),
        );
    }

    final frame = Container(
      padding: const EdgeInsets.fromLTRB(10, 10, 10, 8),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: bg,
        ),
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: borderC, width: bw),
        boxShadow: [
          BoxShadow(
              color: Colors.black.withAlpha(dark ? 100 : 30),
              blurRadius: 22,
              offset: const Offset(0, 10)),
        ],
      ),
      child: Column(
        children: [
          sign,
          for (final r in rows)
            _row(context, r, chain.color, boardTop, boardBottom, board: board, boardH: boardH),
        ],
      ),
    );

    if (t.style == ChainStyle.local) {
      return Column(
        children: [
          ChainAwning(a: t.primary, b: t.accent),
          const SizedBox(height: 6),
          frame,
        ],
      );
    }
    return frame;
  }

  @override
  Widget build(BuildContext context) {
    final p = context.p;
    final rows = _rows;
    if (section.zone == Zone.shelf) return _shelfUnit(context, rows);

    final freezer = section.zone == Zone.freezer;
    final temp = freezer ? live.freezerTemp : live.fridgeTemp;
    final accent = _zoneColor(section.zone, chainColor);
    final steel = Color.lerp(
        p.dark ? const Color(0xFF39425A) : const Color(0xFFB9C3D6), chainColor, .22)!;
    final glass = freezer
        ? (p.dark
            ? const [Color(0xFF0B2545), Color(0xFF13315C)]
            : const [Color(0xFFE3EEFF), Color(0xFFC7DBFF)])
        : (p.dark
            ? const [Color(0xFF0C2D3F), Color(0xFF123B57)]
            : const [Color(0xFFDDF4FF), Color(0xFFBFE6F8)]);
    final tempText = Fa.digits(temp.toStringAsFixed(1).replaceAll('.', '٫'));
    return Container(
      padding: const EdgeInsets.all(7),
      decoration: BoxDecoration(
        color: steel,
        borderRadius: BorderRadius.circular(28),
        boxShadow: [
          BoxShadow(
              color: alpha(accent, p.dark ? .25 : .3),
              blurRadius: 24,
              offset: const Offset(0, 10)),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(22),
        child: Stack(
          children: [
            Container(
              padding: const EdgeInsets.fromLTRB(8, 0, 8, 6),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: glass,
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                ),
              ),
              child: Column(
                children: [
                  Container(
                    margin: const EdgeInsets.fromLTRB(2, 8, 2, 4),
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    decoration: BoxDecoration(
                      color: const Color(0xFF05121C),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: alpha(const Color(0xFF5CE1FF), .4)),
                    ),
                    child: Row(
                      children: [
                        Icon(freezer ? Icons.ac_unit_rounded : Icons.thermostat_rounded,
                            color: const Color(0xFF5CE1FF), size: 18),
                        const SizedBox(width: 8),
                        Text(section.title,
                            style: const TextStyle(
                                color: Colors.white70, fontWeight: FontWeight.w700, fontSize: 12)),
                        const Spacer(),
                        Directionality(
                          textDirection: TextDirection.ltr,
                          child: Text('$tempText°C',
                              style: const TextStyle(
                                  color: Color(0xFF5CE1FF),
                                  fontWeight: FontWeight.w900,
                                  fontSize: 15)),
                        ),
                      ],
                    ),
                  ),
                  for (final r in rows)
                    _row(
                      context,
                      r,
                      accent,
                      p.dark ? const Color(0xAA9BD8F0) : const Color(0xCCFFFFFF),
                      p.dark ? const Color(0x665CA9C9) : const Color(0x998FC3DC),
                      isCold: true,
                    ),
                ],
              ),
            ),
            Positioned.fill(child: IgnorePointer(child: _ColdMist(freezer: freezer))),
            Positioned.fill(
              child: IgnorePointer(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: const Alignment(-1, -1),
                      end: const Alignment(1, 1),
                      colors: [
                        Colors.white.withAlpha(p.dark ? 28 : 70),
                        Colors.transparent,
                        Colors.transparent,
                        Colors.white.withAlpha(p.dark ? 14 : 40),
                      ],
                      stops: const [0, .28, .72, 1],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ═════════════════════ product tile ═════════════════════

class _ProductTile extends StatelessWidget {
  final LiveStore live;
  final Product product;
  final Color color;
  final ChainTheme theme;
  final bool isCrate;
  final void Function(Product) onAdd;
  const _ProductTile({
    required this.live,
    required this.product,
    required this.color,
    required this.theme,
    required this.isCrate,
    required this.onAdd,
  });

  Widget _price(Palette p) {
    final txt = Fa.money(product.price);
    switch (theme.style) {
      case ChainStyle.hyper:
        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 1.5),
          decoration: BoxDecoration(
            color: theme.accent,
            borderRadius: BorderRadius.circular(4),
            border: Border.all(color: theme.primary, width: 1),
          ),
          child: Text(txt,
              style: const TextStyle(
                  fontSize: 12, fontWeight: FontWeight.w900, color: Color(0xFF1A1A1A))),
        );
      case ChainStyle.jumbo:
        return Text(txt,
            style: TextStyle(fontSize: 13, fontWeight: FontWeight.w900, color: theme.primary));
      case ChainStyle.local:
        return Text(txt, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w900));
      case ChainStyle.fresh:
        return Text(txt,
            style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w800,
                color: p.dark ? Colors.white : theme.primary));
    }
  }

  Widget _mini(IconData icon, Color c, VoidCallback? onTap) {
    return Opacity(
      opacity: onTap == null ? .35 : 1,
      child: Pressable(
        onTap: onTap,
        child: Container(
          width: 32,
          height: 32,
          decoration: BoxDecoration(
            color: alpha(c, .2),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, size: 18, color: c),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = context.p;
    final left = live.shelf[product.id] ?? 0;
    final qty = live.cart[product.id] ?? 0;
    final amt = live.flashAmounts[product.id] ?? 0;
    final seq = live.flashSeq[product.id] ?? 0;
    final flash = amt != 0;
    final out = left == 0 && qty == 0;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 250),
      padding: const EdgeInsets.fromLTRB(4, 8, 4, 8),
      decoration: BoxDecoration(
        color: qty > 0
            ? alpha(color, .16)
            : (flash ? alpha(amt > 0 ? Brand.ok : Brand.warn, .16) : Colors.transparent),
        borderRadius: BorderRadius.circular(theme.tileRadius),
        border: Border.all(
          color: qty > 0 ? color : (flash ? (amt > 0 ? Brand.ok : Brand.warn) : Colors.transparent),
          width: 1.5,
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          _StockBadge(left: left, unit: product.unit, amount: amt, out: out),
          const SizedBox(height: 5),
          SizedBox(
            height: 66,
            child: Stack(
              clipBehavior: Clip.none,
              alignment: Alignment.bottomCenter,
              children: [
                Container(
                  width: 54,
                  height: 10,
                  decoration: BoxDecoration(
                    color: Colors.black.withAlpha(p.dark ? 110 : 48),
                    borderRadius: const BorderRadius.all(Radius.elliptical(54, 10)),
                  ),
                ),
                if (left > 1)
                  Positioned(
                    bottom: 8,
                    right: 12,
                    child: Opacity(
                      opacity: 0.35,
                      child: Text(product.emoji, style: const TextStyle(fontSize: 32, height: 1.0)),
                    ),
                  ),
                if (isCrate)
                  Container(
                    width: 62,
                    height: 22,
                    margin: const EdgeInsets.only(bottom: 3),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          theme.style == ChainStyle.local
                              ? const Color(0xFFD9B26F)
                              : const Color(0xFF94A3B8),
                          theme.style == ChainStyle.local
                              ? const Color(0xFF8A6440)
                              : const Color(0xFF475569),
                        ],
                      ),
                      borderRadius: BorderRadius.circular(6),
                    ),
                  ),
                Padding(
                  padding: EdgeInsets.only(bottom: isCrate ? 8 : 5),
                  child: AnimatedScale(
                    scale: qty > 0 ? 1.12 : 1.0,
                    duration: const Duration(milliseconds: 220),
                    curve: Curves.easeOutBack,
                    child: Opacity(
                      opacity: out ? .3 : 1,
                      child: Text(product.emoji,
                          style: const TextStyle(fontSize: 42, height: 1.08)),
                    ),
                  ),
                ),
                if (flash)
                  Positioned(
                    top: -4,
                    left: 0,
                    right: 0,
                    child: IgnorePointer(
                      child: _ShelfDelta(key: ValueKey('$seq'), amount: amt),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 4),
          Text(product.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800)),
          const SizedBox(height: 2),
          _price(p),
          Text('تومان / ${product.unit}',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 9.5, color: p.sub)),
          const SizedBox(height: 8),
          if (qty == 0)
            Pressable(
              onTap: out ? null : () => onAdd(product),
              child: Container(
                height: 32,
                width: double.infinity,
                decoration: BoxDecoration(
                  gradient: out
                      ? null
                      : LinearGradient(colors: [color, Color.lerp(color, Brand.primary, .5)!]),
                  color: out ? alpha(p.sub, .25) : null,
                  borderRadius: BorderRadius.circular(theme.addRadius),
                ),
                child: Icon(Icons.add_rounded, color: out ? p.sub : Colors.white, size: 20),
              ),
            )
          else
            Row(
              children: [
                _mini(Icons.remove_rounded, Brand.danger, () => live.remove(product)),
                Expanded(
                  child: Center(
                    child: Text(Fa.digits(qty),
                        style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 15)),
                  ),
                ),
                _mini(Icons.add_rounded, color, left > 0 ? () => onAdd(product) : null),
              ],
            ),
        ],
      ),
    );
  }
}

// ═════════════════════ live stock badge ═════════════════════
class _StockBadge extends StatelessWidget {
  final int left;
  final String unit;
  final int amount;
  final bool out;
  const _StockBadge({
    required this.left,
    required this.unit,
    required this.amount,
    required this.out,
  });

  @override
  Widget build(BuildContext context) {
    final low = left > 0 && left <= 3;
    final base = out ? Brand.danger : (low ? Brand.warn : Brand.ok);
    final flash = amount != 0;
    final up = amount > 0;
    final c = flash ? (up ? Brand.ok : Brand.warn) : base;
    final text = out
        ? 'ناموجود'
        : (low ? 'فقط ${Fa.digits(left)} $unit' : '${Fa.digits(left)} $unit');
    final delta = '${up ? '+' : '−'}${Fa.digits(amount.abs())}';

    return AnimatedScale(
      scale: flash ? 1.1 : 1.0,
      duration: const Duration(milliseconds: 320),
      curve: Curves.easeOutBack,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3.5),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [alpha(c, flash ? .42 : .26), alpha(c, flash ? .22 : .10)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: alpha(c, flash ? .95 : .45), width: flash ? 1.4 : 1),
          boxShadow: flash ? glow(c, o: .55, blur: 14, dy: 2) : const [],
        ),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                out ? Icons.remove_shopping_cart_rounded : Icons.inventory_2_rounded,
                size: 13,
                color: c,
              ),
              const SizedBox(width: 4),
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 320),
                transitionBuilder: (w, a) => FadeTransition(
                  opacity: a,
                  child: SlideTransition(
                    position: Tween<Offset>(begin: Offset(0, up ? .9 : -.9), end: Offset.zero)
                        .animate(a),
                    child: w,
                  ),
                ),
                child: Text(
                  text,
                  key: ValueKey('$left-$out'),
                  maxLines: 1,
                  style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w900, color: c),
                ),
              ),
              AnimatedSize(
                duration: const Duration(milliseconds: 260),
                curve: Curves.easeOutBack,
                child: flash
                    ? Container(
                        margin: const EdgeInsetsDirectional.only(start: 5),
                        padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                        decoration: BoxDecoration(
                          color: c,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(up ? Icons.arrow_upward_rounded : Icons.arrow_downward_rounded,
                                size: 10, color: Colors.white),
                            Text(delta,
                                style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w900)),
                          ],
                        ),
                      )
                    : const SizedBox.shrink(),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Floating +1 / −1 that rises off the product the moment stock changes.
class _ShelfDelta extends StatelessWidget {
  final int amount;
  const _ShelfDelta({super.key, required this.amount});

  @override
  Widget build(BuildContext context) {
    final up = amount > 0;
    final c = up ? const Color(0xFF16A34A) : const Color(0xFFDC2626);
    final label = '${up ? '+' : '−'}${Fa.digits(amount.abs())}';
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 900),
      curve: Curves.easeOutCubic,
      builder: (context, t, _) {
        final fade = t < 0.2 ? t / 0.2 : (1 - t) / 0.8;
        return Opacity(
          opacity: fade.clamp(0.0, 1.0),
          child: Transform.translate(
            offset: Offset(0, -26 * t),
            child: Transform.scale(
              scale: 0.85 + 0.25 * (t < 0.25 ? t / 0.25 : 1),
              child: Center(
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: c,
                    borderRadius: BorderRadius.circular(12),
                    boxShadow: [
                      BoxShadow(color: c.withAlpha(90), blurRadius: 10, offset: const Offset(0, 3)),
                    ],
                  ),
                  child: Text(
                    label,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 15,
                      fontWeight: FontWeight.w900,
                      height: 1.1,
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

// ═════════════════════ cold mist animation ═════════════════════

class _ColdMist extends StatefulWidget {
  final bool freezer;
  const _ColdMist({required this.freezer});

  @override
  State<_ColdMist> createState() => _ColdMistState();
}

class _ColdMistState extends State<_ColdMist> with SingleTickerProviderStateMixin {
  late final AnimationController _c =
      AnimationController(vsync: this, duration: const Duration(seconds: 9))..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return CustomPaint(painter: _MistPainter(_c, widget.freezer));
  }
}

class _MistPainter extends CustomPainter {
  final Animation<double> t;
  final bool freezer;
  _MistPainter(this.t, this.freezer) : super(repaint: t);

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..maskFilter = const MaskFilter.blur(BlurStyle.normal, 26);
    for (var i = 0; i < 6; i++) {
      final phase = (t.value + i / 6) % 1.0;
      final x = size.width * ((0.12 + i * 0.17 + 0.05 * math.sin(2 * math.pi * phase)) % 1.0);
      final y = size.height * (1.0 - phase);
      final r = 34.0 + (i % 3) * 14.0;
      final fade = math.sin(math.pi * phase);
      paint.color = Colors.white.withAlpha(((freezer ? 46 : 30) * fade).round());
      canvas.drawCircle(Offset(x, y), r, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _MistPainter old) => old.freezer != freezer;
}

// ═════════════════════ cart sheet ═════════════════════

class _CartSheet extends StatefulWidget {
  final LiveStore live;
  const _CartSheet({required this.live});

  @override
  State<_CartSheet> createState() => _CartSheetState();
}

class _CartSheetState extends State<_CartSheet> {
  bool _wallet = true;

  Widget _stepper(Product pr, Color c) {
    final live = widget.live;
    final left = live.shelf[pr.id] ?? 0;
    Widget btn(IconData ic, VoidCallback? f) => Opacity(
          opacity: f == null ? .35 : 1,
          child: Pressable(
            onTap: f,
            child: Container(
              width: 30,
              height: 30,
              decoration: BoxDecoration(color: alpha(c, .18), borderRadius: BorderRadius.circular(10)),
              child: Icon(ic, size: 17, color: c),
            ),
          ),
        );
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        btn(Icons.remove_rounded, () => live.remove(pr)),
        SizedBox(
          width: 28,
          child: Center(
            child: Text(Fa.digits(live.cart[pr.id] ?? 0),
                style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 14)),
          ),
        ),
        btn(Icons.add_rounded, left > 0 ? () => live.add(pr) : null),
      ],
    );
  }

  Widget _sumRow(String a, String b, {bool bold = false, Color? color}) {
    final p = context.p;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Text(a,
              style: TextStyle(
                  color: bold ? p.text : p.sub,
                  fontWeight: bold ? FontWeight.w900 : FontWeight.w600,
                  fontSize: bold ? 15 : 13)),
          const Spacer(),
          Text(b,
              style: TextStyle(
                  color: color,
                  fontWeight: bold ? FontWeight.w900 : FontWeight.w700,
                  fontSize: bold ? 16 : 13)),
        ],
      ),
    );
  }

  Widget _payChip(String label, IconData icon, bool on, VoidCallback onTap) {
    final p = context.p;
    return Expanded(
      child: Pressable(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 10),
          decoration: BoxDecoration(
            color: on ? alpha(Brand.primary, .14) : (p.dark ? const Color(0x0FFFFFFF) : const Color(0xFFF1F6F3)),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: on ? Brand.primary : Colors.transparent, width: 1.6),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 18, color: on ? Brand.primary : p.sub),
              const SizedBox(width: 6),
              Flexible(
                child: Text(label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 12.5,
                        color: on ? Brand.primary : p.text)),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _order() {
    final live = widget.live;
    final app = AppScope.read(context);
    final total = live.total;
    final err = app.payShopOrder(total.toDouble(), live.store.title, fromWallet: _wallet);
    if (err != null) {
      toast(context, err, error: true);
      return;
    }
    final eta = live.store.pickMin + 12;
    final items = live.cart.values.fold<int>(0, (a, b) => a + b);
    live.clearCart();
    Navigator.of(context).pop(<String, int>{'total': total, 'eta': eta, 'items': items});
  }

  @override
  Widget build(BuildContext context) {
    final p = context.p;
    final live = widget.live;
    final app = AppScope.of(context);
    final chainColor = live.store.chain.color;
    return AnimatedBuilder(
      animation: live,
      builder: (context, _) {
        final entries = live.cart.entries.toList();
        final empty = entries.isEmpty;
        return Container(
          constraints: BoxConstraints(maxHeight: MediaQuery.of(context).size.height * .88),
          decoration: BoxDecoration(
            color: p.surface,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(30)),
          ),
          child: SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(18, 10, 18, 14),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 42,
                      height: 4,
                      decoration: BoxDecoration(color: p.border, borderRadius: BorderRadius.circular(4)),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      ChainLogo(chain: live.store.chain, size: 44),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text('سبد خرید',
                                style: TextStyle(fontWeight: FontWeight.w900, fontSize: 18)),
                            Text(live.store.title, style: TextStyle(color: p.sub, fontSize: 12)),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  if (empty)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 28),
                      child: Center(
                        child: Text('سبد خرید خالی است',
                            style: TextStyle(color: p.sub, fontWeight: FontWeight.w700)),
                      ),
                    )
                  else
                    Flexible(
                      child: ListView(
                        shrinkWrap: true,
                        children: [
                          for (final e in entries)
                            Builder(builder: (_) {
                              final pr = live.byId[e.key]!;
                              return Padding(
                                padding: const EdgeInsets.symmetric(vertical: 6),
                                child: Row(
                                  children: [
                                    Container(
                                      width: 46,
                                      height: 46,
                                      alignment: Alignment.center,
                                      decoration: BoxDecoration(
                                        color: alpha(chainColor, .12),
                                        borderRadius: BorderRadius.circular(14),
                                      ),
                                      child: Text(pr.emoji, style: const TextStyle(fontSize: 26)),
                                    ),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(pr.name,
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: const TextStyle(
                                                  fontWeight: FontWeight.w800, fontSize: 14)),
                                          Text(Fa.toman(pr.price * e.value),
                                              style: TextStyle(color: p.sub, fontSize: 12)),
                                        ],
                                      ),
                                    ),
                                    _stepper(pr, chainColor),
                                  ],
                                ),
                              );
                            }),
                        ],
                      ),
                    ),
                  const Divider(height: 22),
                  _sumRow('جمع کالاها', Fa.toman(live.subtotal)),
                  _sumRow(
                    'هزینه پیک سفرو',
                    empty ? '—' : Fa.toman(live.deliveryFee),
                  ),
                  _sumRow('مبلغ قابل پرداخت', Fa.toman(live.total), bold: true, color: Brand.primary),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      _payChip('کیف پول (${Fa.money(app.wallet)})',
                          Icons.account_balance_wallet_rounded, _wallet,
                          () => setState(() => _wallet = true)),
                      const SizedBox(width: 10),
                      _payChip('پرداخت درب منزل', Icons.payments_rounded, !_wallet,
                          () => setState(() => _wallet = false)),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      Icon(Icons.location_on_rounded, size: 16, color: p.sub),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text('تحویل به: ${AppState.myPlace.name}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(color: p.sub, fontSize: 12)),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  GradientButton(
                    label: empty ? 'سبد خرید خالی است' : 'ثبت سفارش • ${Fa.toman(live.total)}',
                    icon: Icons.delivery_dining_rounded,
                    gradient: chainTheme(live.store.chain).gradient,
                    onPressed: empty ? null : _order,
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}