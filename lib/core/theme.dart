import 'package:flutter/material.dart';
import 'package:flutter/cupertino.dart' show CupertinoPageTransitionsBuilder;
import 'package:google_fonts/google_fonts.dart';

/// Brand — premium indigo + warm neutrals (travel app feel).
class Brand {
  static const ink = Color(0xFF0F172A);
  static const primary = Color(0xFF4F46E5); // indigo
  static const primaryDeep = Color(0xFF3730A3);
  static const primarySoft = Color(0xFFEEF2FF);
  static const cyan = Color(0xFF6366F1);
  static const accent = Color(0xFF4F46E5);
  static const warn = Color(0xFFF59E0B);
  static const danger = Color(0xFFEF4444);
  static const ok = Color(0xFF10B981);
  static const pink = Color(0xFFEC4899);
  static const gold = Color(0xFFF59E0B);
  static const violet = Color(0xFF7C3AED);
  static const coral = Color(0xFFF97316);

  static const gradient = LinearGradient(
    colors: [Color(0xFF6366F1), Color(0xFF4F46E5)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );
  static const gradientWarm = LinearGradient(
    colors: [Color(0xFF818CF8), Color(0xFF4F46E5)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );
  static const gradientNight = LinearGradient(
    colors: [Color(0xFF3730A3), Color(0xFF1E1B4B)],
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
  );
  static const gradientAurora = LinearGradient(
    colors: [Color(0xFF818CF8), Color(0xFFA78BFA)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );
  static const gradientGreen = gradient;
  static const gradientViolet = LinearGradient(
    colors: [Color(0xFF8B5CF6), Color(0xFF6D28D9)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );
  static const gradientDanger = LinearGradient(
    colors: [Color(0xFFF87171), Color(0xFFDC2626)],
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
  );
  static const gradientGold = LinearGradient(
    colors: [Color(0xFFFBBF24), Color(0xFFD97706)],
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
  );

  static LinearGradient forMode(bool shop) => shop ? gradientViolet : gradient;
  static Color tintForMode(bool shop) => shop ? violet : primary;
}

/// Colours that depend on light/dark mode. More premium and softer.
class Palette {
  final bool dark;
  final Color bg, surface, card, text, sub, border;
  const Palette({
    required this.dark,
    required this.bg,
    required this.surface,
    required this.card,
    required this.text,
    required this.sub,
    required this.border,
  });

  static const darkP = Palette(
    dark: true,
    bg: Color(0xFF0B0F1A),
    surface: Color(0xFF121826),
    card: Color(0xFF1A2234),
    text: Color(0xFFF1F5F9),
    sub: Color(0xFF94A3B8),
    border: Color(0x1AFFFFFF),
  );

  static const lightP = Palette(
    dark: false,
    bg: Color(0xFFF8FAFC),
    surface: Color(0xFFFFFFFF),
    card: Color(0xFFFFFFFF),
    text: Color(0xFF0F172A),
    sub: Color(0xFF64748B),
    border: Color(0xFFE2E8F0),
  );

  /// Neutral fill for inputs, chips and unselected tiles.
  Color get fill => dark ? const Color(0x14FFFFFF) : const Color(0xFFF1F5F9);

  /// Slightly stronger neutral (pressed / secondary buttons).
  Color get fillStrong => dark ? const Color(0x24FFFFFF) : const Color(0xFFE2E8F0);

  static Palette of(BuildContext c) =>
      Theme.of(c).brightness == Brightness.dark ? darkP : lightP;
}

extension PaletteX on BuildContext {
  Palette get p => Palette.of(this);
}

Color alpha(Color c, double o) => c.withAlpha((o.clamp(0.0, 1.0) * 255).round());

/// Coloured glow used under gradient buttons, cards and icons.
List<BoxShadow> glow(Color c, {double o = .16, double blur = 14, double dy = 5, double spread = 0}) =>
    [BoxShadow(color: alpha(c, o), blurRadius: blur, offset: Offset(0, dy), spreadRadius: spread)];

/// First colour of a gradient (used to tint shadows).
Color gradientTint(Gradient g, [Color fallback = Brand.primary]) =>
    g is LinearGradient && g.colors.isNotEmpty ? g.colors.first : fallback;

ThemeData buildTheme(bool dark) {
  final p = dark ? Palette.darkP : Palette.lightP;
  final brightness = dark ? Brightness.dark : Brightness.light;
  final scheme = ColorScheme.fromSeed(
    seedColor: Brand.primary,
    brightness: brightness,
  ).copyWith(
    primary: Brand.primary,
    secondary: Brand.cyan,
    surface: p.surface,
    error: Brand.danger,
  );
  final base = ThemeData(brightness: brightness, useMaterial3: true);
  final textTheme = GoogleFonts.vazirmatnTextTheme(base.textTheme)
      .apply(bodyColor: p.text, displayColor: p.text);
  return base.copyWith(
    colorScheme: scheme,
    scaffoldBackgroundColor: p.bg,
    textTheme: textTheme,
    primaryTextTheme: textTheme,
    appBarTheme: AppBarTheme(
      backgroundColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: true,
      foregroundColor: p.text,
      titleTextStyle: textTheme.titleMedium?.copyWith(
        fontWeight: FontWeight.w800,
        fontSize: 17,
        color: p.text,
      ),
    ),
    dividerColor: p.border,
    splashFactory: InkRipple.splashFactory,
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: dark ? const Color(0x14FFFFFF) : const Color(0xFFF2F4F8),
      contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
      hintStyle: TextStyle(color: p.sub),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide.none,
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide.none,
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: Brand.primary, width: 1.4),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: Brand.primary,
        foregroundColor: Colors.white,
        disabledForegroundColor: Colors.white70,
        disabledBackgroundColor: const Color(0xFFC7D2FE),
        minimumSize: const Size(64, 52),
        elevation: 0,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        textStyle: textTheme.labelLarge?.copyWith(fontWeight: FontWeight.w800, fontSize: 15, color: Colors.white),
      ),
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: Brand.primary,
        foregroundColor: Colors.white,
        disabledForegroundColor: Colors.white70,
        disabledBackgroundColor: const Color(0xFFC7D2FE),
        minimumSize: const Size(64, 52),
        elevation: 0,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        textStyle: textTheme.labelLarge?.copyWith(fontWeight: FontWeight.w800, fontSize: 15, color: Colors.white),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: p.text,
        backgroundColor: p.fill,
        minimumSize: const Size(64, 52),
        side: BorderSide.none,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        textStyle: textTheme.labelLarge?.copyWith(fontWeight: FontWeight.w800, fontSize: 15),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: p.text,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        textStyle: textTheme.labelLarge?.copyWith(fontWeight: FontWeight.w700),
      ),
    ),
    dividerTheme: DividerThemeData(color: p.border, thickness: 1, space: 1),
    popupMenuTheme: PopupMenuThemeData(
      color: p.surface,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
    ),
    chipTheme: ChipThemeData(
      backgroundColor: p.fill,
      selectedColor: Brand.primary,
      side: BorderSide.none,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      labelStyle: textTheme.labelLarge?.copyWith(fontWeight: FontWeight.w700),
    ),
    textSelectionTheme: TextSelectionThemeData(
      cursorColor: Brand.primary,
      selectionColor: alpha(Brand.primary, .3),
      selectionHandleColor: Brand.primary,
    ),
    sliderTheme: SliderThemeData(
      activeTrackColor: Brand.primary,
      inactiveTrackColor: alpha(Brand.primary, .18),
      thumbColor: Colors.white,
      overlayColor: alpha(Brand.primary, .16),
    ),
    pageTransitionsTheme: const PageTransitionsTheme(builders: {
      TargetPlatform.android: ZoomPageTransitionsBuilder(),
      TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
      TargetPlatform.windows: ZoomPageTransitionsBuilder(),
      TargetPlatform.linux: ZoomPageTransitionsBuilder(),
      TargetPlatform.macOS: CupertinoPageTransitionsBuilder(),
    }),
    progressIndicatorTheme: const ProgressIndicatorThemeData(
      color: Brand.primary,
      circularTrackColor: Colors.transparent,
    ),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: p.surface,
      surfaceTintColor: Colors.transparent,
      showDragHandle: false,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      elevation: 0,
      backgroundColor: dark ? const Color(0xFF1A2234) : const Color(0xFF0F172A),
      contentTextStyle: textTheme.bodyMedium?.copyWith(color: Colors.white),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
    ),
    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected) ? Colors.white : p.sub),
      trackColor: WidgetStateProperty.resolveWith((s) =>
          s.contains(WidgetState.selected) ? Brand.primary : alpha(p.sub, .3)),
      trackOutlineColor: WidgetStateProperty.all(Colors.transparent),
    ),
  );
}