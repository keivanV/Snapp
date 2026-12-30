import 'package:flutter/material.dart';
import '../models/models.dart';
import 'theme.dart';

/// Route colour — indigo (never green on the map).
const routeGreen = Color(0xFF4F46E5);

Color trafficColor(int level) => switch (level) {
      0 => const Color(0xFF6B7280),
      1 => const Color(0xFFFFB020),
      _ => const Color(0xFFFF4D6A),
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
  [Color(0xFF2FD287), Color(0xFF009E52)],
  [Color(0xFF9CA3AF), Color(0xFF1F2937)],
  [Color(0xFF6B7280), Color(0xFF374151)],
  [Color(0xFF4B5563), Color(0xFF9CA3AF)],
  [Color(0xFF6B7280), Color(0xFF4B5563)],
  [Color(0xFF1F2937), Color(0xFF12B879)],
];
