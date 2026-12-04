import 'dart:async';
import 'package:flutter/material.dart';
import '../core/theme.dart';
import '../core/utils.dart';
import '../widgets/common.dart';

class _Msg {
  final bool mine;
  final String text;
  final DateTime time;
  _Msg(this.mine, this.text) : time = DateTime.now();
}

class SupportChatScreen extends StatefulWidget {
  final String? initialTopic;
  const SupportChatScreen({super.key, this.initialTopic});

  @override
  State<SupportChatScreen> createState() => _SupportChatScreenState();
}

class _SupportChatScreenState extends State<SupportChatScreen> {
  final _ctrl = TextEditingController();
  final _scroll = ScrollController();
  final List<_Msg> _msgs = [];
  bool _typing = false;
  Timer? _t;

  static const _quick = [
    'مشکل در کرایه سفر',
    'راننده رفتار نامناسب داشت',
    'وسیله‌ام جا مانده',
    'مسیر اشتباه رفت',
  ];

  @override
  void initState() {
    super.initState();
    _msgs.add(_Msg(false, 'سلام 👋 من آیدا از پشتیبانی سفرو هستم. چطور می‌توانم کمک کنم؟'));
    if (widget.initialTopic != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _send(widget.initialTopic!));
    }
  }

  @override
  void dispose() {
    _t?.cancel();
    _ctrl.dispose();
    _scroll.dispose();
    super.dispose();
  }

  String _reply(String q) {
    if (q.contains('کرایه') || q.contains('پول') || q.contains('هزینه')) {
      return 'متوجه شدم. جزئیات کرایه هر سفر در «تاریخچه سفرها» قابل مشاهده است. اگر مبلغ را اشتباه می‌دانید، شماره سفر را بفرستید تا بررسی و در صورت نیاز به کیف پول شما بازگردانده شود.';
    }
    if (q.contains('رفتار') || q.contains('راننده') || q.contains('خطرناک')) {
      return 'متاسفیم که این تجربه را داشتید. گزارش شما با اولویت بالا برای تیم ایمنی ثبت شد و گزارش پایش لحظه‌ای سفر نیز بررسی می‌شود. اگر در خطر هستید همین حالا دکمه SOS را بزنید.';
    }
    if (q.contains('جا') || q.contains('گم')) {
      return 'برای وسیله جاافتاده، اطلاعات راننده را از جزئیات سفر پیدا کنید؛ ما هم همزمان با راننده تماس می‌گیریم و نتیجه را اطلاع می‌دهیم.';
    }
    if (q.contains('مسیر') || q.contains('ترافیک')) {
      return 'مسیر هر سفر با نقشه و رویدادهای پایش در جزئیات سفر ثبت می‌شود. اگر انحراف غیرمنطقی دیدید، گزارش شما بررسی و اختلاف کرایه جبران خواهد شد.';
    }
    return 'ممنون از پیام شما. موضوع را ثبت کردم و یکی از همکاران ما ظرف چند دقیقه پاسخ می‌دهد. اگر ممکن است جزئیات بیشتری بنویسید.';
  }

  void _send(String text) {
    final t = text.trim();
    if (t.isEmpty) return;
    setState(() {
      _msgs.add(_Msg(true, t));
      _typing = true;
    });
    _ctrl.clear();
    _scrollDown();
    _t?.cancel();
    _t = Timer(const Duration(milliseconds: 1400), () {
      if (!mounted) return;
      setState(() {
        _typing = false;
        _msgs.add(_Msg(false, _reply(t)));
      });
      _scrollDown();
    });
  }

  void _scrollDown() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scroll.hasClients) {
        _scroll.animateTo(_scroll.position.maxScrollExtent + 120,
            duration: const Duration(milliseconds: 300), curve: Curves.easeOut);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final p = context.p;
    return Scaffold(
      appBar: AppBar(
        title: Column(
          children: [
            const Text('چت با پشتیبانی'),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(width: 7, height: 7, decoration: const BoxDecoration(color: Brand.ok, shape: BoxShape.circle)),
                const SizedBox(width: 5),
                Text('آنلاین', style: TextStyle(fontSize: 11.5, color: p.sub)),
              ],
            ),
          ],
        ),
      ),
      body: GlowBackground(
        child: Column(
          children: [
            Expanded(
              child: ListView.builder(
                controller: _scroll,
                padding: const EdgeInsets.fromLTRB(14, 8, 14, 12),
                itemCount: _msgs.length + (_typing ? 1 : 0),
                itemBuilder: (_, i) {
                  if (i == _msgs.length) return _typingBubble(p);
                  final m = _msgs[i];
                  return Align(
                    alignment: m.mine ? Alignment.centerRight : Alignment.centerLeft,
                    child: Container(
                      constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * .78),
                      margin: const EdgeInsets.symmetric(vertical: 5),
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
                      decoration: BoxDecoration(
                        gradient: m.mine ? Brand.gradient : null,
                        color: m.mine ? null : p.card,
                        borderRadius: BorderRadius.only(
                          topLeft: const Radius.circular(20),
                          topRight: const Radius.circular(20),
                          bottomRight: Radius.circular(m.mine ? 4 : 20),
                          bottomLeft: Radius.circular(m.mine ? 20 : 4),
                        ),
                        border: m.mine ? null : Border.all(color: p.border),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(m.text,
                              style: TextStyle(
                                  color: m.mine ? Colors.white : p.text, height: 1.7, fontSize: 14)),
                          const SizedBox(height: 3),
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
                        decoration: const InputDecoration(hintText: 'پیام خود را بنویسید…'),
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

  Widget _typingBubble(Palette p) => Align(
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
            child: LinearProgressIndicator(minHeight: 3, backgroundColor: alpha(p.sub, .2)),
          ),
        ),
      );
}
