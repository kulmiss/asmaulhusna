import 'package:material_ui/material_ui.dart';

/// "Lantern & Paper" colours. Light = warm paper and gold.
/// Dark = night sky with a soft lantern glow. Both are designed on purpose.
@immutable
class LanternPalette extends ThemeExtension<LanternPalette> {
  const LanternPalette({
    required this.background,
    required this.backgroundGlow,
    required this.surface,
    required this.surfaceStrong,
    required this.ink,
    required this.inkMuted,
    required this.gold,
    required this.goldText,
    required this.arabic,
    required this.line,
    required this.pattern,
    required this.patternOpacity,
  });

  static const light = LanternPalette(
    background: Color(0xFFF6EFE2),
    backgroundGlow: Color(0xFFFBF6EC),
    surface: Color(0xFFFBF5EA),
    surfaceStrong: Color(0xFFEFE5D1),
    ink: Color(0xFF2A2118),
    inkMuted: Color(0xFF65584A),
    gold: Color(0xFFA8803C),
    goldText: Color(0xFF7A5A22),
    arabic: Color(0xFF2A2118),
    line: Color(0xFFE2D3B5),
    pattern: Color(0xFFA8803C),
    patternOpacity: 0.13,
  );

  static const dark = LanternPalette(
    background: Color(0xFF0B1626),
    backgroundGlow: Color(0xFF1E3350),
    surface: Color(0xFF14243A),
    surfaceStrong: Color(0xFF1A2D47),
    ink: Color(0xFFEDE6D6),
    inkMuted: Color(0xFFC4BBA8),
    gold: Color(0xFFD9B46C),
    goldText: Color(0xFFE3C27E),
    arabic: Color(0xFFF3E3B8),
    line: Color(0x40D9B46C),
    pattern: Color(0xFFD9B46C),
    patternOpacity: 0.07,
  );

  final Color background;
  final Color backgroundGlow;
  final Color surface;
  final Color surfaceStrong;
  final Color ink;
  final Color inkMuted;

  /// Decorative gold (lines, rings). Not for small text on light paper.
  final Color gold;

  /// Gold that passes contrast for small text.
  final Color goldText;
  final Color arabic;
  final Color line;
  final Color pattern;
  final double patternOpacity;

  /// Filled buttons: gold that keeps 4.5:1 with [onButton] text.
  Color get buttonFill => background.computeLuminance() > 0.5 ? goldText : gold;
  Color get onButton =>
      background.computeLuminance() > 0.5 ? const Color(0xFFFFFFFF) : const Color(0xFF1A1206);

  static LanternPalette of(BuildContext context) => Theme.of(context).extension<LanternPalette>()!;

  @override
  LanternPalette copyWith() => this;

  @override
  LanternPalette lerp(LanternPalette? other, double t) {
    if (other == null) return this;
    Color c(Color a, Color b) => Color.lerp(a, b, t)!;
    return LanternPalette(
      background: c(background, other.background),
      backgroundGlow: c(backgroundGlow, other.backgroundGlow),
      surface: c(surface, other.surface),
      surfaceStrong: c(surfaceStrong, other.surfaceStrong),
      ink: c(ink, other.ink),
      inkMuted: c(inkMuted, other.inkMuted),
      gold: c(gold, other.gold),
      goldText: c(goldText, other.goldText),
      arabic: c(arabic, other.arabic),
      line: c(line, other.line),
      pattern: c(pattern, other.pattern),
      patternOpacity: patternOpacity + (other.patternOpacity - patternOpacity) * t,
    );
  }
}

/// Font family names, as declared in pubspec.yaml.
abstract final class AppFonts {
  static const arabic = 'Amiri';
  static const display = 'CormorantGaramond';
  static const ui = 'Manrope';
}

ThemeData buildLanternTheme(Brightness brightness) {
  final p = brightness == Brightness.dark ? LanternPalette.dark : LanternPalette.light;
  final scheme = ColorScheme(
    brightness: brightness,
    primary: p.goldText,
    onPrimary: brightness == Brightness.dark ? const Color(0xFF1A1206) : Colors.white,
    secondary: p.gold,
    onSecondary: brightness == Brightness.dark ? const Color(0xFF1A1206) : Colors.white,
    error: brightness == Brightness.dark ? const Color(0xFFF2A08C) : const Color(0xFF9C3F2B),
    onError: brightness == Brightness.dark ? const Color(0xFF2B0E06) : Colors.white,
    surface: p.surface,
    onSurface: p.ink,
    onSurfaceVariant: p.inkMuted,
    surfaceContainerHighest: p.surfaceStrong,
    // Selected toggles: dark text on soft gold (light), light text on deep gold (dark).
    secondaryContainer: brightness == Brightness.dark
        ? const Color(0xFF4A3B1E)
        : const Color(0xFFEAD9B0),
    onSecondaryContainer: p.ink,
    outline: p.gold,
    outlineVariant: p.line,
  );

  final base = ThemeData(
    useMaterial3: true,
    brightness: brightness,
    colorScheme: scheme,
    fontFamily: AppFonts.ui,
    // Manrope has no ʿ ʾ ī ḥ: those letters come from Cormorant instead.
    fontFamilyFallback: const [AppFonts.display],
    scaffoldBackgroundColor: p.background,
    extensions: [p],
  );

  TextStyle display(double size, FontWeight w) => TextStyle(
    fontFamily: AppFonts.display,
    fontSize: size,
    fontWeight: w,
    color: p.ink,
    height: 1.15,
  );

  return base.copyWith(
    textTheme: base.textTheme.copyWith(
      displaySmall: display(34, FontWeight.w600),
      headlineMedium: display(30, FontWeight.w600),
      headlineSmall: display(24, FontWeight.w600),
      titleLarge: display(21, FontWeight.w600),
      titleMedium: display(18, FontWeight.w600),
      bodyLarge: base.textTheme.bodyLarge?.copyWith(color: p.ink, height: 1.5),
      bodyMedium: base.textTheme.bodyMedium?.copyWith(color: p.ink, height: 1.5),
      bodySmall: base.textTheme.bodySmall?.copyWith(color: p.inkMuted),
      labelSmall: base.textTheme.labelSmall?.copyWith(
        color: p.goldText,
        letterSpacing: 1.4,
        fontWeight: FontWeight.w700,
      ),
    ),
    appBarTheme: AppBarTheme(
      backgroundColor: Colors.transparent,
      surfaceTintColor: Colors.transparent,
      foregroundColor: p.ink,
      elevation: 0,
      centerTitle: false,
      titleTextStyle: display(24, FontWeight.w600),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: p.surfaceStrong,
      indicatorColor: p.gold.withValues(alpha: 0.22),
      surfaceTintColor: Colors.transparent,
      iconTheme: WidgetStateProperty.resolveWith(
        (s) => IconThemeData(color: s.contains(WidgetState.selected) ? p.goldText : p.inkMuted),
      ),
      labelTextStyle: WidgetStateProperty.resolveWith(
        (s) => TextStyle(
          fontFamily: AppFonts.ui,
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: s.contains(WidgetState.selected) ? p.goldText : p.inkMuted,
        ),
      ),
    ),
    dividerTheme: DividerThemeData(color: p.line, space: 1, thickness: 1),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      elevation: 1,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      backgroundColor: brightness == Brightness.dark ? p.surfaceStrong : p.ink,
      contentTextStyle: TextStyle(
        fontFamily: AppFonts.ui,
        fontSize: 14,
        color: brightness == Brightness.dark ? p.ink : p.background,
      ),
      actionTextColor: brightness == Brightness.dark ? p.gold : const Color(0xFFE3C27E),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: p.surface,
      hintStyle: TextStyle(color: p.inkMuted),
      prefixIconColor: p.inkMuted,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: p.line),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: p.line),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: p.gold, width: 1.4),
      ),
    ),
    pageTransitionsTheme: const PageTransitionsTheme(
      builders: {
        TargetPlatform.android: GentlePageTransitionsBuilder(),
        TargetPlatform.iOS: GentlePageTransitionsBuilder(),
      },
    ),
  );
}

/// Soft fade between screens; no motion at all when the phone asks to
/// reduce motion.
class GentlePageTransitionsBuilder extends PageTransitionsBuilder {
  const GentlePageTransitionsBuilder();

  static const _fade = FadeForwardsPageTransitionsBuilder();

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    if (MediaQuery.maybeDisableAnimationsOf(context) ?? false) return child;
    return _fade.buildTransitions(route, context, animation, secondaryAnimation, child);
  }
}
