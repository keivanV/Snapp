import 'package:flutter/material.dart';
import '../core/theme.dart';
import '../core/utils.dart';
import '../models/models.dart';
import '../state/app_state.dart';
import '../widgets/common.dart';

const positiveTags = [
  'رانندگی ایمن', 'مودب و خوش‌برخورد', 'خودروی تمیز', 'مسیر عالی', 'به‌موقع', 'موسیقی دلپذیر'
];
const negativeTags = [
  'رانندگی خطرناک', 'رفتار نامناسب', 'خودروی کثیف', 'مسیر طولانی', 'تأخیر', 'تخلف از مسیر'
];

class RatingScreen extends StatefulWidget {
  const RatingScreen({super.key});

  @override
  State<RatingScreen> createState() => _RatingScreenState();
}

class _RatingScreenState extends State<RatingScreen> {
  int _stars = 5;
  final Set<String> _tags = {};
  final _comment = TextEditingController();
  int _tip = 0;
  bool _busy = false;

  @override
  void dispose() {
    _comment.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final app = AppScope.read(context);
    setState(() => _busy = true);
    await app.submitRating(_stars, _tags.toList(), _comment.text.trim(), _tip);
    if (!mounted) return;
    toast(context, 'ممنون از بازخورد شما 💜');
    app.finishAndReset();
    Navigator.of(context).pop();
  }

  void _skip() {
    AppScope.read(context).finishAndReset();
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final p = context.p;
    final trip = app.lastCompleted;
    if (trip == null) {
      return Scaffold(
        body: Center(
          child: GradientButton(label: 'بازگشت', onPressed: () => Navigator.of(context).pop()),
        ),
      );
    }
    final d = trip.driver;
    final tagList = _stars >= 4 ? positiveTags : negativeTags;
    final labels = ['', 'خیلی بد', 'ضعیف', 'متوسط', 'خوب', 'عالی!'];

    return PopScope(
      canPop: false,
      child: Scaffold(
        body: GlowBackground(
          child: SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
              child: Column(
                children: [
                  Align(
                    alignment: Alignment.centerLeft,
                    child: TextButton(onPressed: _skip, child: const Text('رد کردن')),
                  ),
                  FadeSlide(
                    child: Container(
                      width: 92,
                      height: 92,
                      decoration: BoxDecoration(
                        gradient: Brand.gradientGreen,
                        shape: BoxShape.circle,
                        boxShadow: [BoxShadow(color: alpha(Brand.ok, .5), blurRadius: 30)],
                      ),
                      child: const Icon(Icons.check_rounded, color: Colors.white, size: 54),
                    ),
                  ),
                  const SizedBox(height: 16),
                  const Text('به مقصد رسیدید',
                      style: TextStyle(fontSize: 24, fontWeight: FontWeight.w900)),
                  const SizedBox(height: 4),
                  Text(trip.to.name, style: TextStyle(color: p.sub)),
                  const SizedBox(height: 20),
                  FadeSlide(
                    delayMs: 100,
                    child: GlassCard(
                      child: Column(
                        children: [
                          _line('کرایه', Fa.toman(trip.fare + trip.discount)),
                          if (trip.discount > 0)
                            _line('تخفیف', '- ${Fa.toman(trip.discount)}', color: Brand.ok),
                          Divider(color: p.border),
                          _line('مبلغ پرداختی', Fa.toman(trip.fare), bold: true),
                          const SizedBox(height: 6),
                          Row(
                            children: [
                              Tag(trip.pay.title, color: Brand.primary, icon: trip.pay.icon),
                              const SizedBox(width: 8),
                              Tag(Fa.km(trip.distanceKm), color: Brand.cyan, icon: Icons.route_rounded),
                              const SizedBox(width: 8),
                              Tag(Fa.mins(trip.durationMin), color: Brand.warn, icon: Icons.timer_rounded),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 22),
                  FadeSlide(
                    delayMs: 200,
                    child: GlassCard(
                      child: Column(
                        children: [
                          Row(
                            children: [
                              AvatarCircle(name: d.name, seed: d.name.length, size: 52),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text('سفر با ${d.name} چطور بود؟',
                                        style: const TextStyle(
                                            fontWeight: FontWeight.w900, fontSize: 16)),
                                    Text('${d.car} • ${d.color}',
                                        style: TextStyle(color: p.sub, fontSize: 12.5)),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 18),
                          StarPicker(
                            value: _stars,
                            onChanged: (v) => setState(() {
                              _stars = v;
                              _tags.clear();
                            }),
                          ),
                          const SizedBox(height: 6),
                          AnimatedSwitcher(
                            duration: const Duration(milliseconds: 200),
                            child: Text(labels[_stars],
                                key: ValueKey(_stars),
                                style: TextStyle(
                                    fontWeight: FontWeight.w800,
                                    color: _stars >= 4 ? Brand.ok : (_stars == 3 ? Brand.warn : Brand.danger))),
                          ),
                          const SizedBox(height: 16),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            alignment: WrapAlignment.center,
                            children: [
                              for (final t in tagList)
                                _chip(t, _tags.contains(t), _stars >= 4 ? Brand.ok : Brand.danger, () {
                                  setState(() {
                                    _tags.contains(t) ? _tags.remove(t) : _tags.add(t);
                                  });
                                }),
                            ],
                          ),
                          const SizedBox(height: 16),
                          TextField(
                            controller: _comment,
                            maxLines: 3,
                            decoration: const InputDecoration(
                                hintText: 'نظر شما درباره راننده و سفر (اختیاری)…'),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),
                  FadeSlide(
                    delayMs: 300,
                    child: GlassCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('انعام به راننده',
                              style: TextStyle(fontWeight: FontWeight.w800)),
                          const SizedBox(height: 10),
                          Row(
                            children: [
                              for (final t in [0, 5000, 10000, 20000])
                                Expanded(
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(horizontal: 3),
                                    child: _chip(t == 0 ? 'بدون انعام' : Fa.money(t), _tip == t, Brand.warn,
                                        () => setState(() => _tip = t)),
                                  ),
                                ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 22),
                  GradientButton(
                    label: 'ثبت امتیاز',
                    icon: Icons.send_rounded,
                    loading: _busy,
                    onPressed: _submit,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _line(String a, String b, {bool bold = false, Color? color}) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 5),
        child: Row(
          children: [
            Text(a, style: TextStyle(color: bold ? null : context.p.sub)),
            const Spacer(),
            Text(b,
                style: TextStyle(
                    fontWeight: bold ? FontWeight.w900 : FontWeight.w700,
                    fontSize: bold ? 18 : 14,
                    color: color)),
          ],
        ),
      );

  Widget _chip(String t, bool on, Color c, VoidCallback onTap) => Pressable(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: on ? alpha(c, .18) : alpha(context.p.sub, .1),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: on ? c : Colors.transparent, width: 1.4),
          ),
          child: Text(t,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: on ? c : context.p.text)),
        ),
      );
}
