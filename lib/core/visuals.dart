import 'package:flutter/material.dart';
import '../models/models.dart';
import 'theme.dart';

/// Route colour — refined indigo (travel map). Never green.
const routeGreen = Color(0xFF4F46E5);

Color trafficColor(int level) => switch (level) {
      0 => const Color(0xFF6366F1), // free → indigo (not green)
      1 => const Color(0xFFF5A623),
      _ => const Color(0xFFE5484D),
    };

String trafficLabel(int level) => switch (level) {
      0 => 'روان',
      1 => 'نیمه‌سنگین',
      _ => 'سنگین',
    };

IconData eventIcon(EventKind k) => switch (k) {
      EventKind.requested => Icons.touch_app_rounded,
      EventKind.assigned => Icons.person_pin_circle_rounded,
      EventKind.arrived => Icons.flag_circle_rounded,
      EventKind.boarded => Icons.verified_user_rounded,
      EventKind.started => Icons.play_circle_rounded,
      EventKind.checkpoint => Icons.my_location_rounded,
      EventKind.traffic => Icons.traffic_rounded,
      EventKind.deviation => Icons.alt_route_rounded,
      EventKind.stop => Icons.pause_circle_rounded,
      EventKind.resumed => Icons.play_arrow_rounded,
      EventKind.sos => Icons.sos_rounded,
      EventKind.support => Icons.headset_mic_rounded,
      EventKind.shared => Icons.share_location_rounded,
      EventKind.destination => Icons.place_rounded,
      EventKind.payment => Icons.receipt_long_rounded,
      EventKind.cancelled => Icons.cancel_rounded,
    };

Color severityColor(int s) => switch (s) {
      1 => Brand.ok,
      2 => Brand.warn,
      3 => Brand.danger,
      _ => Brand.cyan,
    };

const avatarGradients = <List<Color>>[
  [Color(0xFF6366F1), Color(0xFF4F46E5)],
  [Color(0xFF818CF8), Color(0xFF6366F1)],
  [Color(0xFFA78BFA), Color(0xFF7C3AED)],
  [Color(0xFFF59E0B), Color(0xFFD97706)],
  [Color(0xFFEC4899), Color(0xFFDB2777)],
  [Color(0xFF14B8A6), Color(0xFF0D9488)],
];
