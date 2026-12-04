import 'package:flutter/material.dart';
import 'package:flutter/cupertino.dart' show CupertinoPageTransitionsBuilder;
import 'package:google_fonts/google_fonts.dart';

/// Brand colours — neutral, minimal. Ink + white surfaces, one calm blue
/// accent used sparingly (map route, focus, links). Green is only used for
/// "success" semantics.
class Brand {
  static const ink = Color(0xFF14221C);
  static const primary = Color(0xFF00D26A); // main green
  static const primaryDeep = Color(0xFF00B35A);
  static const primarySoft = Color(0xFFE8F8F0);
  static const cyan = Color(0xFF2EDB93);
  static const accent = Color(0xFF00C46A);
  static const warn = Color(0xFFF5A623);
  static const danger = Color(0xFFE5484D);
  static const ok = Color(0xFF00D26A);
  static const pink = Color(0xFFEC5B8A);
  static const gold = Color(0xFFF5B83D);
  static const violet = Color(0xFF27C97F);
  static const coral = Color(0xFFFF7A59);

  /// Main button / accent gradient: fresh green (white text on top).
  static const gradient = LinearGradient(
    colors: [Color(0xFF00D26A), Color(0xFF00C463)],
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
  );
  static const gradientWarm = gradient;
  static const gradientNight = LinearGradient(
    colors: [Color(0xFF00B35A), Color(0xFF008F48)],
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
  );
  static const gradientAurora = LinearGradient(
    colors: [Color(0xFF00D26A), Color(0xFF2EDB93)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );
  static const gradientGreen = gradient;
  static const gradientDanger = LinearGradient(
    colors: [Color(0xFFEF5B60), Color(0xFFD93A40)],
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
  );
  static const gradientGold = LinearGradient(
    colors: [Color(0xFFF7C24F), Color(0xFFF0A92B)],
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
  );

  static LinearGradient forMode(bool shop) => gradient;
  static Color tintForMode(bool shop) => primary;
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
    bg: Color(0xFF08130F),
    surface: Color(0xFF0F1D17),
    card: Color(0xFF14261E),
    text: Color(0xFFF2FBF6),
    sub: Color(0xFF8FA89B),
    border: Color(0x1FFFFFFF),
  );

  static const lightP = Palette(
    dark: false,
    bg: Color(0xFFFFFFFF),
    surface: Color(0xFFFFFFFF),
    card: Color(0xFFFFFFFF),
    text: Color(0xFF14221C),
    sub: Color(0xFF5C6B64),
    border: Color(0xFFE5EBE7),
  );

  /// Neutral fill for inputs, chips and unselected tiles.
  Color get fill => dark ? const Color(0x14FFFFFF) : const Color(0xFFF4F6F5);

  /// Slightly stronger neutral (pressed / secondary buttons).
  Color get fillStrong => dark ? const Color(0x24FFFFFF) : const Color(0xFFE8EDEA);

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
    secondary: Brand.accent,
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
      fillColor: dark ? const Color(0x14FFFFFF) : const Color(0xFFF4F6F5),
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
        minimumSize: const Size(64, 52),
        elevation: 0,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        textStyle: textTheme.labelLarge?.copyWith(fontWeight: FontWeight.w800, fontSize: 15),
      ),
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: Brand.primary,
        foregroundColor: Colors.white,
        minimumSize: const Size(64, 52),
        elevation: 0,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        textStyle: textTheme.labelLarge?.copyWith(fontWeight: FontWeight.w800, fontSize: 15),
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
      backgroundColor: dark ? const Color(0xFF1A2F25) : const Color(0xFF12261D),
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