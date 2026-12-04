import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../core/theme.dart';
import '../core/utils.dart';
import '../models/models.dart';
import '../state/app_state.dart';
import '../widgets/common.dart';

// ═════════════════════ Notification centre ═════════════════════
IconData noteIcon(int kind) => switch (kind) {
      1 => Icons.directions_car_rounded,
      2 => Icons.local_offer_rounded,
      3 => Icons.shield_rounded,
      4 => Icons.account_balance_wallet_rounded,
      _ => Icons.notifications_rounded,
    };

Color noteColor(int kind) => switch (kind) {
      1 => Brand.cyan,
      2 => Brand.warn,
      3 => Brand.ok,
      4 => Brand.accent,
      _ => Brand.primary,
    };

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  @override
  void initState() {
    super.initState();
    // Mark as read after the first frame so the unread styling is visible once.
    Future.delayed(const Duration(milliseconds: 1200), () {
      if (mounted) AppScope.read(context).markAllRead();
    });
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final p = context.p;
    return Scaffold(
      appBar: AppBar(
        title: const Text('اعلان‌ها'),
        actions: [
          if (app.notes.isNotEmpty)
            TextButton(onPressed: app.clearNotes, child: const Text('پاک کردن')),
        ],
      ),
      body: GlowBackground(
        child: app.notes.isEmpty
            ? Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.notifications_off_outlined, size: 64, color: p.sub),
                    const SizedBox(height: 12),
                    Text('اعلانی وجود ندارد', style: TextStyle(color: p.sub)),
                  ],
                ),
              )
            : ListView.builder(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                itemCount: app.notes.length,
                itemBuilder: (_, i) {
                  final n = app.notes[i];
                  return FadeSlide(
                    delayMs: i * 40,
                    dy: 10,
                    child: Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: GlassCard(
                        radius: 20,
                        padding: const EdgeInsets.all(14),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            IconCircle(icon: noteIcon(n.kind), color: noteColor(n.kind), size: 44),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Expanded(
                                        child: Text(n.title,
                                            style: const TextStyle(
                                                fontWeight: FontWeight.w800, fontSize: 14.5)),
                                      ),
                                      if (!n.read)
                                        Container(
                                          width: 9,
                                          height: 9,
                                          decoration: const BoxDecoration(
                                              color: Brand.danger, shape: BoxShape.circle),
                                        ),
                                    ],
                                  ),
                                  const SizedBox(height: 3),
                                  Text(n.body,
                                      style: TextStyle(color: p.sub, fontSize: 12.5, height: 1.7)),
                                  const SizedBox(height: 4),
                                  Text('${Fa.dayLabel(n.time)} • ${Fa.clock(n.time)}',
                                      style: TextStyle(color: p.sub, fontSize: 11)),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
      ),
    );
  }
}

// ═════════════════════ Invite friends ═════════════════════
class ReferralScreen extends StatefulWidget {
  const ReferralScreen({super.key});

  @override
  State<ReferralScreen> createState() => _ReferralScreenState();
}

class _ReferralScreenState extends State<ReferralScreen> {
  final _ctrl = TextEditingController();
  String? _err;

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final p = context.p;
    final code = app.referralCode;
    return Scaffold(
      appBar: AppBar(title: const Text('دعوت از دوستان')),
      body: GlowBackground(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
          children: [
            FadeSlide(
              child: Container(
                padding: const EdgeInsets.all(22),
                decoration: BoxDecoration(
                  gradient: Brand.gradientWarm,
                  borderRadius: BorderRadius.circular(30),
                  boxShadow: [BoxShadow(color: alpha(const Color(0xFF00D26A), .4), blurRadius: 28, offset: const Offset(0, 10))],
                ),
                child: Column(
                  children: [
                    const Icon(Icons.card_giftcard_rounded, color: Colors.white, size: 56),
                    const SizedBox(height: 12),
                    const Text('هر دعوت، ۲۰ هزار تومان هدیه',
                        style: TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w900)),
                    const SizedBox(height: 6),
                    const Text('دوستانتان با وارد کردن کد شما، اعتبار هدیه می‌گیرند',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: Colors.white70, height: 1.7)),
                    const SizedBox(height: 18),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
                      decoration: BoxDecoration(
                        color: Colors.white24,
                        borderRadius: BorderRadius.circular(18),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(Fa.digits(code),
                              textDirection: TextDirection.ltr,
                              style: const TextStyle(
                                  color: Colors.white, fontSize: 24, fontWeight: FontWeight.w900, letterSpacing: 2)),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: GradientButton(
                    label: 'کپی کد',
                    icon: Icons.copy_rounded,
                    height: 50,
                    onPressed: () {
                      Clipboard.setData(ClipboardData(text: code));
                      toast(context, 'کد دعوت کپی شد');
                    },
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: SoftButton(
                    label: 'کپی پیام دعوت',
                    icon: Icons.share_rounded,
                    color: Brand.primary,
                    onTap: () {
                      Clipboard.setData(ClipboardData(
                          text: 'با سفرو سفر کن و هدیه بگیر! کد دعوت من: $code'));
                      toast(context, 'پیام دعوت کپی شد');
                    },
                  ),
                ),
              ],
            ),
            const SectionTitle('کد دعوت دوستتان را دارید؟'),
            GlassCard(
              child: app.referralRedeemed
                  ? Row(
                      children: [
                        const IconCircle(icon: Icons.check_circle_rounded, color: Brand.ok),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text('هدیه ۲۰ هزار تومانی قبلاً به کیف پول شما اضافه شده است.',
                              style: TextStyle(color: p.sub, height: 1.7)),
                        ),
                      ],
                    )
                  : Column(
                      children: [
                        TextField(
                          controller: _ctrl,
                          textDirection: TextDirection.ltr,
                          textCapitalization: TextCapitalization.characters,
                          decoration: InputDecoration(hintText: 'SAFARO-1234', errorText: _err),
                        ),
                        const SizedBox(height: 12),
                        GradientButton(
                          label: 'دریافت هدیه',
                          icon: Icons.redeem_rounded,
                          height: 50,
                          onPressed: () {
                            final e = app.redeemReferral(_ctrl.text);
                            setState(() => _err = e);
                            if (e == null) toast(context, '۲۰ هزار تومان به کیف پول اضافه شد 🎁');
                          },
                        ),
                      ],
                    ),
            ),
            const SizedBox(height: 10),
            Padding(
              padding: const EdgeInsets.all(4),
              child: Text('در نسخه دمو هر کدی با الگوی SAFARO-xxxx (غیر از کد خودتان) پذیرفته می‌شود.',
                  style: TextStyle(color: p.sub, fontSize: 11.5)),
            ),
          ],
        ),
      ),
    );
  }
}

// ═════════════════════ Chat with driver ═════════════════════
class _ChatMsg {
  final bool mine;
  final String text;
  final DateTime time = DateTime.now();
  _ChatMsg(this.mine, this.text);
}

class DriverChatScreen extends StatefulWidget {
  const DriverChatScreen({super.key});

  @override
  State<DriverChatScreen> createState() => _DriverChatScreenState();
}

class _DriverChatScreenState extends State<DriverChatScreen> {
  final _ctrl = TextEditingController();
  final _scroll = ScrollController();
  final List<_ChatMsg> _msgs = [];
  bool _typing = false;
  Timer? _t;

  static const _quick = [
    'کجا هستید؟',
    'چند دقیقه دیگه می‌رسید؟',
    'من رسیدم',
    'لطفاً چند لحظه صبر کنید',
    'تشکر',
  ];

  @override
  void dispose() {
    _t?.cancel();
    _ctrl.dispose();
    _scroll.dispose();
    super.dispose();
  }

  String _reply(String q, AppState app) {
    final eta = (app.etaSeconds / 60).ceil();
    if (q.contains('کجا')) return 'در مسیر هستم، نزدیک شدم. موقعیتم را روی نقشه ببینید 🙏';
    if (q.contains('دقیقه') || q.contains('می‌رسید')) {
      return eta > 0 ? 'حدود ${Fa.digits(eta)} دقیقه دیگر می‌رسم.' : 'رسیدم، منتظرتان هستم.';
    }
    if (q.contains('رسیدم')) return 'باشه، من همین‌جا هستم. کد سفر را هنگام سوار شدن بگویید.';
    if (q.contains('صبر')) return 'حتماً، مشکلی نیست.';
    if (q.contains('تشکر') || q.contains('ممنون')) return 'خواهش می‌کنم، سفر خوبی داشته باشید 🌹';
    return 'متوجه شدم 👍';
  }

  void _send(String text) {
    final t = text.trim();
    if (t.isEmpty) return;
    final app = AppScope.read(context);
    setState(() {
      _msgs.add(_ChatMsg(true, t));
      _typing = true;
    });
    _ctrl.clear();
    _down();
    _t?.cancel();
    _t = Timer(const Duration(milliseconds: 1100), () {
      if (!mounted) return;
      setState(() {
        _typing = false;
        _msgs.add(_ChatMsg(false, _reply(t, app)));
      });
      _down();
    });
  }

  void _down() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scroll.hasClients) {
        _scroll.animateTo(_scroll.position.maxScrollExtent + 100,
            duration: const Duration(milliseconds: 250), curve: Curves.easeOut);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final p = context.p;
    final d = app.driver;
    final name = d?.name ?? 'راننده';
    return Scaffold(
      appBar: AppBar(
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            AvatarCircle(name: name, seed: name.length, size: 34),
            const SizedBox(width: 10),
            Text(name, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
          ],
        ),
      ),
      body: GlowBackground(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 4),
              child: Row(
                children: [
                  Icon(Icons.lock_rounded, size: 14, color: p.sub),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text('گفتگو امن است و شماره تلفن شما نمایش داده نمی‌شود.',
                        style: TextStyle(color: p.sub, fontSize: 11.5)),
                  ),
                ],
              ),
            ),
            Expanded(
              child: _msgs.isEmpty
                  ? Center(
                      child: Text('پیام سریع بفرستید یا بنویسید',
                          style: TextStyle(color: p.sub)),
                    )
                  : ListView.builder(
                      controller: _scroll,
                      padding: const EdgeInsets.fromLTRB(14, 8, 14, 12),
                      itemCount: _msgs.length + (_typing ? 1 : 0),
                      itemBuilder: (_, i) {
                        if (i == _msgs.length) {
                          return Align(
                            alignment: Alignment.centerLeft,
                            child: Container(
                              margin: const EdgeInsets.symmetric(vertical: 5),
                              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
                              decoration: BoxDecoration(
                                color: p.card,
                                borderRadius: BorderRadius.circular(20),
                                border: Border.all(color: p.border),
                              ),
                              child: SizedBox(
                                width: 34,
                                child: LinearProgressIndicator(
                                    minHeight: 3, backgroundColor: alpha(p.sub, .2)),
                              ),
                            ),
                          );
                        }
                        final m = _msgs[i];
                        return Align(
                          alignment: m.mine ? Alignment.centerRight : Alignment.centerLeft,
                          child: Container(
                            constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * .76),
                            margin: const EdgeInsets.symmetric(vertical: 5),
                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                            decoration: BoxDecoration(
                              gradient: m.mine ? Brand.gradient : null,
                              color: m.mine ? null : p.card,
                              borderRadius: BorderRadius.circular(20),
                              border: m.mine ? null : Border.all(color: p.border),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(m.text,
                                    style: TextStyle(
                                        color: m.mine ? Colors.white : p.text, height: 1.6)),
                                Text(Fa.clock(m.time),
                                    style: TextStyle(
                                        fontSize: 10.5,
                                        color: m.mine ? Colors.white70 : p.sub)),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
            ),
            SizedBox(
              height: 44,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 12),
                children: [
                  for (final q in _quick)
                    Padding(
                      padding: const EdgeInsets.only(left: 8),
                      child: SoftButton(label: q, color: Brand.primary, onTap: () => _send(q)),
                    ),
                ],
              ),
            ),
            SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 8, 12, 10),
                child: Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _ctrl,
                        onSubmitted: _send,
                        textInputAction: TextInputAction.send,
                        decoration: const InputDecoration(hintText: 'پیام به راننده…'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Pressable(
                      onTap: () => _send(_ctrl.text),
                      child: Container(
                        width: 54,
                        height: 54,
                        decoration: const BoxDecoration(gradient: Brand.gradient, shape: BoxShape.circle),
                        child: const Icon(Icons.send_rounded, color: Colors.white),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
