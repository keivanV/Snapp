import 'package:flutter/material.dart';
import '../models/models.dart';
import 'theme.dart';

/// Route colour — brand green.
const routeGreen = Color(0xFF00D26A);

Color trafficColor(int level) => switch (level) {
      0 => const Color(0xFF22C55E),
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
  [Color(0xFF2EDB93), Color(0xFF00D26A)],
  [Color(0xFF38D996), Color(0xFF00A859)],
  [Color(0xFF4ADE80), Color(0xFF16A34A)],
  [Color(0xFFF5A623), Color(0xFFE08E0B)],
  [Color(0xFFEC5B8A), Color(0xFFD64575)],
  [Color(0xFF14B8A6), Color(0xFF0E9486)],
];
