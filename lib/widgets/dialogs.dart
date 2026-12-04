import 'package:flutter/material.dart';
import '../core/theme.dart';
import '../state/app_state.dart';
import 'common.dart';
import 'fx.dart';

Future<bool> confirmDialog(
  BuildContext context, {
  required String title,
  required String message,
  String confirm = 'تایید',
  String cancel = 'انصراف',
  bool danger = false,
  IconData icon = Icons.help_rounded,
}) async {
  final res = await showDialog<bool>(
    context: context,
    builder: (ctx) {
      final p = ctx.p;
      final c = danger ? Brand.danger : Brand.primary;
      return Dialog(
        backgroundColor: p.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 24,
        shadowColor: alpha(c, .4),
        insetPadding: const EdgeInsets.symmetric(horizontal: 28, vertical: 24),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(32),
          side: BorderSide(color: alpha(c, .28)),
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(22, 26, 22, 22),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              PopIn(child: IconCircle(icon: danger ? Icons.warning_amber_rounded : icon, color: c, size: 68)),
              const SizedBox(height: 16),
              Text(title,
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900)),
              const SizedBox(height: 10),
              Text(message,
                  textAlign: TextAlign.center,
                  style: TextStyle(color: p.sub, height: 1.8, fontSize: 14)),
              const SizedBox(height: 22),
              Row(
                children: [
                  Expanded(
                    child: SoftButton(label: cancel, onTap: () => Navigator.of(ctx).pop(false)),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    flex: 2,
                    child: GradientButton(
                      label: confirm,
                      height: 48,
                      gradient: danger ? Brand.gradientDanger : Brand.gradient,
                      onPressed: () => Navigator.of(ctx).pop(true),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      );
    },
  );
  return res ?? false;
}

/// Emergency flow – available in-trip and from the support tab.
Future<void> sosFlow(BuildContext context) async {
  final app = AppScope.read(context);
  if (!app.hasActiveTrip) {
    toast(context, 'SOS فقط در طول سفر فعال است. در شرایط اضطراری با ۱۱۰ تماس بگیرید.', error: true);
    return;
  }
  if (app.sosActive) {
    final end = await confirmDialog(
      context,
      title: 'وضعیت اضطراری فعال است',
      message: 'اپراتور پشتیبانی در حال پیگیری سفر شماست. آیا مشکل برطرف شده است؟',
      confirm: 'مشکل برطرف شد',
      cancel: 'بستن',
    );
    if (end) app.cancelSos();
    return;
  }
  final ok = await confirmDialog(
    context,
    title: 'ارسال هشدار اضطراری؟',
    message:
        'موقعیت لحظه‌ای، مشخصات راننده و خودرو برای اپراتور پشتیبانی و مخاطب اضطراری شما ارسال می‌شود.',
    confirm: 'ارسال SOS',
    danger: true,
  );
  if (ok && context.mounted) {
    app.triggerSos();
    toast(context, 'هشدار ارسال شد؛ اپراتور به‌زودی تماس می‌گیرد');
  }
}
