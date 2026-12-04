import 'package:flutter/material.dart';
import 'package:flutter/cupertino.dart' show CupertinoPageTransitionsBuilder;
import 'package:google_fonts/google_fonts.dart';

/// Brand colours — fresh green on clean white (Snapp-style).
class Brand {
  static const primary = Color(0xFF00A859);
  static const primarySoft = Color(0xFF8BE3B8);
  static const cyan = Color(0xFF38D996);
  static const accent = Color(0xFF00C46A);
  static const warn = Color(0xFFFFB020);
  static const danger = Color(0xFFFF4D6D);
  static const ok = Color(0xFF22C55E);
  static const pink = Color(0xFF4ADE80);
  static const gold = Color(0xFFFFC24B);
  static const violet = Color(0xFF27C97F);
  static const coral = Color(0xFF008F4B);

  /// Ride mode — green.
  static const gradient = LinearGradient(
    colors: [Color(0xFF1FC878), Color(0xFF00A152)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  /// Shop mode — green.
  static const gradientWarm = LinearGradient(
    colors: [Color(0xFF1FC878), Color(0xFF00A152)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );
  static const gradientGreen = LinearGradient(
    colors: [Color(0xFF2EDB93), Color(0xFF16C784)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );
  static const gradientDanger = LinearGradient(
    colors: [Color(0xFFFF4D7A), Color(0xFFD81E55)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );
  static const gradientAurora = LinearGradient(
    colors: [Color(0xFF1FC878), Color(0xFF00A152), Color(0xFF008C48)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );
  static const gradientGold = LinearGradient(
    colors: [Color(0xFFFFD166), Color(0xFFFF9F43)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );
  static const gradientNight = LinearGradient(
    colors: [Color(0xFF1FC878), Color(0xFF00A152), Color(0xFF008C48)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  /// Accent gradient of the currently selected service.
  static LinearGradient forMode(bool shop) => shop ? gradientWarm : gradient;
  static Color tintForMode(bool shop) => shop ? const Color(0xFF00A152) : primary;
}

/// Colours that depend on light/dark mode.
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
    border: Color(0x28FFFFFF),
  );

  static const lightP = Palette(
    dark: false,
    bg: Colors.white,
    surface: Colors.white,
    card: Colors.white,
    text: Color(0xFF14221C),
    sub: Color(0xFF6B7A73),
    border: Color(0xFFE7ECE9),
  );

  static Palette of(BuildContext c) =>
      Theme.of(c).brightness == Brightness.dark ? darkP : lightP;
}

extension PaletteX on BuildContext {
  Palette get p => Palette.of(this);
}

Color alpha(Color c, double o) => c.withAlpha((o.clamp(0.0, 1.0) * 255).round());

/// Coloured glow used under gradient buttons, cards and icons.
List<BoxShadow> glow(Color c, {double o = .26, double blur = 18, double dy = 7, double spread = 0}) =>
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
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(color: p.border),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(color: p.border),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: Brand.primary, width: 1.6),
      ),
    ),
    popupMenuTheme: PopupMenuThemeData(
      color: p.surface,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
    ),
    chipTheme: ChipThemeData(
      backgroundColor: alpha(Brand.primary, .08),
      selectedColor: alpha(Brand.primary, .22),
      side: BorderSide(color: alpha(Brand.primary, .22)),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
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
        borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
      ),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      elevation: 8,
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

/// Wraps a page in the original (pre-redesign) theme. The store section keeps
/// its look exactly as it was, so everything pushed from it is wrapped in this.
class LegacyThemed extends StatelessWidget {
  final Widget child;
  const LegacyThemed({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Theme(data: buildTheme(dark), child: child);
  }
}
