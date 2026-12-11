import 'package:material_ui/material_ui.dart';

import '../../domain/appearance.dart';
import 'palettes.dart';

/// One look in one mode: the colours, fonts and shapes every screen draws with.
/// Values come from the mockups in docs/design/themes/.
@immutable
class SipTheme extends ThemeExtension<SipTheme> {
  const SipTheme({
    required this.look,
    required this.brightness,
    required this.background,
    required this.card,
    required this.cardBorder,
    required this.text,
    required this.muted,
    required this.accent,
    required this.primary,
    required this.onPrimary,
    required this.chip,
    required this.onChip,
    required this.waterStops,
    required this.foam,
    required this.chartMet,
    required this.chartShort,
    required this.goalLine,
    required this.streakBg,
    required this.streakFg,
    required this.highlight,
    required this.navBg,
    required this.navActive,
    required this.navInactive,
    required this.displayFont,
    this.bodyFont = 'Inter',
    required this.cardRadius,
    this.borderWidth = 1,
  });

  final Look look;
  final Brightness brightness;

  /// The page behind everything, top to bottom.
  final LinearGradient background;
  final Color card, cardBorder;
  final Color text, muted;

  /// Links, "Custom amount", selected states.
  final Color accent;

  /// Filled buttons.
  final Color primary, onPrimary;

  /// Small pills (status line, segmented choices).
  final Color chip, onChip;

  /// Water body, top to bottom, and the paler back wave.
  final List<Color> waterStops;
  final Color foam;

  final Color chartMet, chartShort, goalLine;
  final Color streakBg, streakFg;

  /// Pool's yellow; the accent elsewhere.
  final Color highlight;
  final Color navBg, navActive, navInactive;
  final String displayFont, bodyFont;
  final double cardRadius, borderWidth;

  bool get isDark => brightness == Brightness.dark;

  /// One instance per look and mode, so an unrelated settings change hands
  /// MaterialApp the same theme and it doesn't animate.
  static SipTheme resolve(Look look, Brightness brightness) =>
      _resolved.putIfAbsent((look, brightness), () => palette(look, brightness));
  static final _resolved = <(Look, Brightness), SipTheme>{};

  static SipTheme of(BuildContext context) =>
      Theme.of(context).extension<SipTheme>() ?? palette(Look.deep, Theme.of(context).brightness);

  TextStyle display(double size, {FontWeight weight = FontWeight.w700, Color? color}) =>
      TextStyle(fontFamily: displayFont, fontSize: size, fontWeight: weight, color: color ?? text, height: 1.1);

  TextStyle body(double size, {FontWeight weight = FontWeight.w400, Color? color}) =>
      TextStyle(fontFamily: bodyFont, fontSize: size, fontWeight: weight, color: color ?? text);

  BoxDecoration cardDecoration({Color? color}) => BoxDecoration(
        color: color ?? card,
        borderRadius: BorderRadius.circular(cardRadius),
        border: Border.all(color: cardBorder, width: borderWidth),
      );

  /// [primary] where it reads as text on the card, else [accent]: Pool's
  /// yellow is a fill colour, not a text colour.
  Color get strong => _contrast(primary, card) >= 4.5 ? primary : accent;

  /// Undo on the banner after a drink. The banner is the inverse of the page
  /// (its colour is [text]), so this look's colours from the other mode are
  /// the ones made for that background: the first of them that reads at 4.5:1.
  Color get bannerAction {
    final other = resolve(look, isDark ? Brightness.light : Brightness.dark);
    for (final c in [other.primary, other.accent, other.text]) {
      if (_contrast(c, text) >= 4.5) return c;
    }
    return background.colors.first;
  }

  static double _contrast(Color a, Color b) {
    final la = a.computeLuminance(), lb = b.computeLuminance();
    return (la > lb ? la + .05 : lb + .05) / (la > lb ? lb + .05 : la + .05);
  }

  ThemeData toThemeData() => _themeData[this] ??= _buildThemeData();
  static final _themeData = Expando<ThemeData>();

  ThemeData _buildThemeData() {
    final scheme = ColorScheme.fromSeed(seedColor: primary, brightness: brightness).copyWith(
      primary: primary,
      onPrimary: onPrimary,
      secondary: accent,
      surface: card,
      onSurface: text,
      onSurfaceVariant: muted,
      outline: cardBorder,
      outlineVariant: cardBorder,
      surfaceContainerHighest: chip,
      surfaceContainerHigh: card,
      surfaceContainer: card,
      surfaceContainerLow: card,
      secondaryContainer: chip,
      onSecondaryContainer: onChip,
    );
    final base = ThemeData(colorScheme: scheme, useMaterial3: true, brightness: brightness, fontFamily: bodyFont);
    TextStyle? d(TextStyle? s) => s?.copyWith(fontFamily: displayFont, color: text, fontWeight: FontWeight.w700);
    final tt = base.textTheme.apply(bodyColor: text, displayColor: text, fontFamily: bodyFont);
    final shape = RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(cardRadius), side: BorderSide(color: cardBorder, width: borderWidth));
    return base.copyWith(
      scaffoldBackgroundColor: background.colors.first,
      canvasColor: background.colors.first,
      textTheme: tt.copyWith(
        displayLarge: d(tt.displayLarge),
        displayMedium: d(tt.displayMedium),
        displaySmall: d(tt.displaySmall),
        headlineLarge: d(tt.headlineLarge),
        headlineMedium: d(tt.headlineMedium),
        headlineSmall: d(tt.headlineSmall),
        titleLarge: d(tt.titleLarge),
      ),
      appBarTheme: AppBarTheme(
          backgroundColor: Colors.transparent,
          foregroundColor: text,
          elevation: 0,
          scrolledUnderElevation: 0,
          titleTextStyle: display(24)),
      dialogTheme: DialogThemeData(backgroundColor: card, surfaceTintColor: Colors.transparent, shape: shape),
      bottomSheetTheme: BottomSheetThemeData(backgroundColor: card, surfaceTintColor: Colors.transparent),
      snackBarTheme: SnackBarThemeData(
          backgroundColor: text,
          contentTextStyle: body(14, color: background.colors.first),
          actionTextColor: bannerAction,
          behavior: SnackBarBehavior.floating),
      cardTheme: CardThemeData(color: card, surfaceTintColor: Colors.transparent, shape: shape, elevation: 0),
      dividerTheme: DividerThemeData(color: cardBorder, thickness: 1),
      listTileTheme: ListTileThemeData(iconColor: accent, textColor: text),
      textButtonTheme: TextButtonThemeData(style: ButtonStyle(foregroundColor: WidgetStatePropertyAll(strong))),
      radioTheme: RadioThemeData(
          fillColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? strong : muted)),
      timePickerTheme: TimePickerThemeData(backgroundColor: card),
      datePickerTheme: DatePickerThemeData(backgroundColor: card, surfaceTintColor: Colors.transparent),
      extensions: [this],
    );
  }

  @override
  SipTheme copyWith() => this;

  @override
  SipTheme lerp(covariant SipTheme? other, double t) => t < 0.5 || other == null ? this : other;
}
