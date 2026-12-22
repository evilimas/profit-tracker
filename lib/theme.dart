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
    required this.paper,
  });

  final Color gainText, lossText;
  final Color gainBar, lossBar;
  final Color banner, onBanner, onBannerSoft;
  final Color paper;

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
  banner: Color(0xFF0D4F40),
  onBanner: Color(0xFFFFFFFF),
  onBannerSoft: Color(0xFFBFDCD2),
  paper: Color(0xFFFFFFFF),
);

const _darkTones = Tones(
  gainText: Color(0xFF6BD0AE),
  lossText: Color(0xFFF2937C),
  gainBar: Color(0xFF2FA37F),
  lossBar: Color(0xFFE0694F),
  banner: Color(0xFF123B31),
  onBanner: Color(0xFFF2F7F4),
  onBannerSoft: Color(0xFFA9C9BE),
  paper: Color(0xFF19211D),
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
        seedColor: const Color(0xFF0B7A5E),
        brightness: brightness,
      ).copyWith(
        primary: light ? const Color(0xFF0A6B52) : const Color(0xFF6BD0AE),
        onPrimary: light ? Colors.white : const Color(0xFF05261C),
        surface: light ? const Color(0xFFF2F5F2) : const Color(0xFF101613),
        onSurface: light ? const Color(0xFF17211D) : const Color(0xFFE6ECE8),
        onSurfaceVariant: light
            ? const Color(0xFF54625C)
            : const Color(0xFFA3B1AA),
        outlineVariant: light
            ? const Color(0xFFD5DDD8)
            : const Color(0xFF2E3934),
        surfaceContainer: light ? Colors.white : const Color(0xFF19211D),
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
