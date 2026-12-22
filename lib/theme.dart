import 'package:material_ui/material_ui.dart';

/// Colours the Material scheme has no name for.
class Tones extends ThemeExtension<Tones> {
  const Tones({
    required this.gainText,
    required this.lossText,
    required this.gainBar,
    required this.lossBar,
    required this.banner,
    required this.onBanner,
    required this.onBannerSoft,
    required this.bannerInset,
    required this.paper,
    required this.lines,
  });

  final Color gainText, lossText;
  final Color gainBar, lossBar;
  final Color banner, onBanner, onBannerSoft;
  final Color bannerInset;
  final Color paper;

  /// Coloured lines under the trades in the list. They only keep neighbours
  /// apart, so none of them is the green or red used for profit and loss.
  final List<Color> lines;

  Color line(int position) => lines[position % lines.length];

  static Tones of(BuildContext context) =>
      Theme.of(context).extension<Tones>()!;

  Color text(int cents, Color neutral) =>
      cents > 0 ? gainText : (cents < 0 ? lossText : neutral);

  @override
  Tones copyWith() => this;
  @override
  Tones lerp(Tones? other, double t) => t < 0.5 ? this : other ?? this;
}

const _lightTones = Tones(
  gainText: Color(0xFF0A6B52),
  lossText: Color(0xFFB03A22),
  gainBar: Color(0xFF0B7A5E),
  lossBar: Color(0xFFC2452D),
  banner: Color(0xFF1D2B72),
  onBanner: Color(0xFFFFFFFF),
  onBannerSoft: Color(0xFFC3CBF0),
  bannerInset: Color(0xFF2B3A8A),
  paper: Color(0xFFFFFFFF),
  lines: [
    Color(0xFF3B6FE0),
    Color(0xFFD9702A),
    Color(0xFF8A5BD6),
    Color(0xFFB98A0E),
    Color(0xFFD9508F),
  ],
);

const _darkTones = Tones(
  gainText: Color(0xFF6BD0AE),
  lossText: Color(0xFFF2937C),
  gainBar: Color(0xFF2FA37F),
  lossBar: Color(0xFFE0694F),
  banner: Color(0xFF1A2456),
  onBanner: Color(0xFFF3F5FF),
  onBannerSoft: Color(0xFFB4BEE8),
  bannerInset: Color(0xFF27336F),
  paper: Color(0xFF1A1F33),
  lines: [
    Color(0xFF4F80EC),
    Color(0xFFD9782F),
    Color(0xFF9A70E0),
    Color(0xFFB98E14),
    Color(0xFFDB5C97),
  ],
);

/// Large money figures.
const figureStyle = TextStyle(
  fontFamily: 'BarlowSemi',
  fontWeight: FontWeight.w600,
  height: 1.05,
);

/// Money in a column, so the digits line up.
const columnFigures = [FontFeature.tabularFigures()];

ThemeData buildTheme(Brightness brightness) {
  final light = brightness == Brightness.light;
  final scheme =
      ColorScheme.fromSeed(
        seedColor: const Color(0xFF3148B5),
        brightness: brightness,
      ).copyWith(
        primary: light ? const Color(0xFF3148B5) : const Color(0xFFAAB8FF),
        onPrimary: light ? Colors.white : const Color(0xFF111A48),
        surface: light ? const Color(0xFFEEF0F7) : const Color(0xFF0F1220),
        onSurface: light ? const Color(0xFF171A2B) : const Color(0xFFE8EAF5),
        onSurfaceVariant: light
            ? const Color(0xFF565C75)
            : const Color(0xFFA9AFC8),
        outlineVariant: light
            ? const Color(0xFFDDE0EC)
            : const Color(0xFF2E3550),
        surfaceContainer: light ? Colors.white : const Color(0xFF1A1F33),
      );
  final base = ThemeData(
    colorScheme: scheme,
    fontFamily: 'Barlow',
    extensions: [light ? _lightTones : _darkTones],
  );
  const buttonText = TextStyle(
    fontFamily: 'Barlow',
    fontSize: 17,
    fontWeight: FontWeight.w600,
  );
  final buttonShape = RoundedRectangleBorder(
    borderRadius: BorderRadius.circular(12),
  );
  return base.copyWith(
    textTheme: base.textTheme.copyWith(
      titleMedium: base.textTheme.titleMedium?.copyWith(
        fontSize: 17,
        fontWeight: FontWeight.w600,
        letterSpacing: 0,
      ),
      titleLarge: base.textTheme.titleLarge?.copyWith(
        fontSize: 22,
        fontWeight: FontWeight.w600,
      ),
      bodyLarge: base.textTheme.bodyLarge?.copyWith(
        fontSize: 17,
        letterSpacing: 0,
      ),
      bodyMedium: base.textTheme.bodyMedium?.copyWith(
        fontSize: 15,
        letterSpacing: 0,
      ),
    ),
    appBarTheme: AppBarTheme(
      backgroundColor: scheme.surface,
      scrolledUnderElevation: 0,
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size(64, 52),
        textStyle: buttonText,
        shape: buttonShape,
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(64, 52),
        textStyle: buttonText,
        shape: buttonShape,
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: scheme.surfaceContainer,
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: scheme.outline),
      ),
    ),
    floatingActionButtonTheme: FloatingActionButtonThemeData(
      backgroundColor: scheme.primary,
      foregroundColor: scheme.onPrimary,
      extendedTextStyle: buttonText,
    ),
    chipTheme: ChipThemeData(
      showCheckmark: false,
      selectedColor: scheme.primary,
      backgroundColor: scheme.surfaceContainer,
      side: BorderSide(color: scheme.outlineVariant),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      labelStyle: TextStyle(
        fontFamily: 'Barlow',
        fontSize: 15,
        fontWeight: FontWeight.w500,
        color: WidgetStateColor.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? scheme.onPrimary
              : scheme.onSurface,
        ),
      ),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: scheme.surfaceContainer,
    ),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: scheme.surface,
      showDragHandle: true,
    ),
    dividerTheme: DividerThemeData(
      color: scheme.outlineVariant,
      space: 1,
      thickness: 1,
    ),
  );
}
