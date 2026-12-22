import 'package:material_ui/material_ui.dart';

/// The app's two colours and the greys mixed from them.
class Shades extends ThemeExtension<Shades> {
  const Shades._(this.ink, this.paper);

  static const _black = Color(0xFF1C1C20), _white = Color(0xFFF7F7F7);
  static const light = Shades._(_black, _white),
      dark = Shades._(_white, _black);

  static Shades of(BuildContext context) =>
      Theme.of(context).extension<Shades>() ?? light;

  final Color ink, paper;

  /// Secondary text: 4.5:1 on both paper and tiles.
  Color get mid => mix(midTone);

  /// Marks that still need to be seen, such as night rays: 3:1.
  Color get faint => mix(faintTone);

  /// Hours already past.
  Color get ghost => mix(ghostTone);
  Color get track => mix(0.14);
  Color get tile => mix(0.06);

  static const midTone = 0.72, faintTone = 0.52, ghostTone = 0.28;

  /// Ink at strength [t] on paper.
  Color mix(double t) => Color.lerp(paper, ink, t)!;

  @override
  Shades copyWith() => this;

  @override
  Shades lerp(Shades? other, double t) => other == null
      ? this
      : Shades._(
          Color.lerp(ink, other.ink, t)!, Color.lerp(paper, other.paper, t)!);
}

abstract final class Space {
  static const double xs = 4, s = 8, m = 12, l = 16, xl = 24, xxl = 32;
  static const tileRadius = BorderRadius.all(Radius.circular(24));
}

abstract final class Motion {
  static const quick = Duration(milliseconds: 120);
  static const turn = Duration(milliseconds: 280);
  static const curve = Curves.easeOutQuart;

  static bool reduced(BuildContext context) =>
      MediaQuery.disableAnimationsOf(context);
}

ThemeData appTheme(Brightness brightness) {
  final c = brightness == Brightness.light ? Shades.light : Shades.dark;
  final base = ThemeData(brightness: brightness, fontFamily: 'ClashDisplay');
  TextStyle style(double size, FontWeight weight,
          {double? height, Color? color}) =>
      TextStyle(
        fontFamily: 'ClashDisplay',
        fontSize: size,
        fontWeight: weight,
        height: height,
        color: color ?? c.ink,
        fontFeatures: const [FontFeature.tabularFigures()],
      );
  return base.copyWith(
    scaffoldBackgroundColor: c.paper,
    extensions: [c],
    splashFactory: NoSplash.splashFactory,
    highlightColor: Colors.transparent,
    colorScheme:
        ColorScheme.fromSeed(seedColor: c.ink, brightness: brightness).copyWith(
      primary: c.ink,
      onPrimary: c.paper,
      surface: c.paper,
      onSurface: c.ink,
      error: c.ink,
      onError: c.paper,
      surfaceTint: Colors.transparent,
    ),
    textTheme: TextTheme(
      displayLarge: style(48, FontWeight.w700, height: 1.05),
      headlineMedium: style(26, FontWeight.w700, height: 1.15),
      titleLarge: style(20, FontWeight.w600, height: 1.2),
      titleMedium: style(17, FontWeight.w600, height: 1.25),
      bodyLarge: style(16, FontWeight.w500, height: 1.4),
      bodyMedium: style(15, FontWeight.w500, height: 1.4),
      labelLarge: style(16, FontWeight.w600),
      labelMedium: style(13, FontWeight.w500, height: 1.3, color: c.mid),
    ),
    iconTheme: IconThemeData(color: c.ink),
    textSelectionTheme: TextSelectionThemeData(
      cursorColor: c.ink,
      selectionColor: c.track,
      selectionHandleColor: c.ink,
    ),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: c.paper,
      surfaceTintColor: Colors.transparent,
      dragHandleColor: c.faint,
      showDragHandle: true,
      constraints: const BoxConstraints(maxWidth: 640),
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(32))),
    ),
    snackBarTheme: SnackBarThemeData(
      backgroundColor: c.ink,
      contentTextStyle: style(15, FontWeight.w500, color: c.paper),
      actionTextColor: c.paper,
      behavior: SnackBarBehavior.floating,
      shape: const StadiumBorder(),
    ),
  );
}
