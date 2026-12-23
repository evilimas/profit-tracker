import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

/// The app is laid out as a repair bench: a blue soldering mat, paper tags
/// held on with coloured tape, and a multimeter showing the profit.
class Tones extends ThemeExtension<Tones> {
  const Tones({
    required this.mat,
    required this.matInset,
    required this.onMat,
    required this.onMatSoft,
    required this.paper,
    required this.holster,
    required this.lcd,
    required this.gainText,
    required this.lossText,
    required this.gainBar,
    required this.lossBar,
    required this.itemBar,
    required this.partBar,
    required this.tapes,
  });

  final Color mat, matInset, onMat, onMatSoft;
  final Color paper;
  final Color holster, lcd;
  final Color gainText, lossText;
  final Color gainBar, lossBar, itemBar, partBar;

  /// One per trade. None is the green or red that means profit or loss.
  final List<Color> tapes;

  Color tape(int index) => tapes[index % tapes.length];

  static Tones of(BuildContext context) =>
      Theme.of(context).extension<Tones>()!;

  Color text(int cents, Color neutral) =>
      cents > 0 ? gainText : (cents < 0 ? lossText : neutral);

  @override
  Tones copyWith() => this;
  @override
  Tones lerp(Tones? other, double t) => t < 0.5 ? this : other ?? this;
}

const tapeInk = Color(0xFF17191A);
const lcdInk = Color(0xFF1B2018);
const meterBody = Color(0xFF26292C);
const _yellow = Color(0xFFF4B81C);

const _lightTones = Tones(
  mat: Color(0xFF1D6A96),
  matInset: Color(0xFF17587D),
  onMat: Color(0xFFFFFFFF),
  onMatSoft: Color(0xFFD3E7F2),
  paper: Color(0xFFFCFCFA),
  holster: _yellow,
  lcd: Color(0xFFC3CDB2),
  gainText: Color(0xFF0A6B52),
  lossText: Color(0xFFB03A22),
  gainBar: Color(0xFF0B7A5E),
  lossBar: Color(0xFFC2452D),
  itemBar: Color(0xFF2F6FD6),
  partBar: Color(0xFFC9651B),
  tapes: [
    Color(0xFF7DB4F2),
    Color(0xFFF59E54),
    Color(0xFFBFA0EE),
    Color(0xFFF0D348),
    Color(0xFFF295BD),
  ],
);

const _darkTones = Tones(
  mat: Color(0xFF11303F),
  matInset: Color(0xFF0B232F),
  onMat: Color(0xFFEAF3F8),
  onMatSoft: Color(0xFFA9C3D0),
  paper: Color(0xFF2E373C),
  holster: Color(0xFFD9A215),
  lcd: Color(0xFFA5B192),
  gainText: Color(0xFF6BD0AE),
  lossText: Color(0xFFF2937C),
  gainBar: Color(0xFF2FA37F),
  lossBar: Color(0xFFE0694F),
  itemBar: Color(0xFF4F80EC),
  partBar: Color(0xFFD9782F),
  tapes: [
    Color(0xFF6FA6E4),
    Color(0xFFE8924A),
    Color(0xFFB294E2),
    Color(0xFFE0C43E),
    Color(0xFFE387B0),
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
  final tones = light ? _lightTones : _darkTones;
  final onSurface = light ? const Color(0xFF1A1E20) : const Color(0xFFECEFEF);
  final scheme =
      ColorScheme.fromSeed(
        seedColor: const Color(0xFF1D6A96),
        brightness: brightness,
      ).copyWith(
        primary: light ? const Color(0xFF17587D) : const Color(0xFF8CC8EA),
        surface: tones.paper,
        surfaceContainer: tones.paper,
        surfaceContainerHigh: tones.paper,
        surfaceContainerLow: tones.paper,
        onSurface: onSurface,
        onSurfaceVariant: light
            ? const Color(0xFF565E62)
            : const Color(0xFFB9C2C6),
        outline: light ? const Color(0xFF8B9499) : const Color(0xFF6E7A80),
        outlineVariant: light
            ? const Color(0xFFDADEDD)
            : const Color(0xFF465157),
      );
  final base = ThemeData(
    colorScheme: scheme,
    fontFamily: 'Barlow',
    extensions: [tones],
  );
  const buttonText = TextStyle(
    fontFamily: 'Barlow',
    fontSize: 17,
    fontWeight: FontWeight.w700,
  );
  final corner = RoundedRectangleBorder(borderRadius: BorderRadius.circular(6));
  return base.copyWith(
    scaffoldBackgroundColor: tones.mat,
    textTheme: base.textTheme.copyWith(
      titleMedium: base.textTheme.titleMedium?.copyWith(
        fontSize: 17,
        fontWeight: FontWeight.w600,
        letterSpacing: 0,
      ),
      titleLarge: base.textTheme.titleLarge?.copyWith(
        fontSize: 22,
        fontWeight: FontWeight.w700,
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
      backgroundColor: tones.mat,
      foregroundColor: tones.onMat,
      surfaceTintColor: Colors.transparent,
      scrolledUnderElevation: 0,
      systemOverlayStyle: SystemUiOverlayStyle.light,
      titleTextStyle: TextStyle(
        fontFamily: 'Barlow',
        fontSize: 24,
        fontWeight: FontWeight.w700,
        color: tones.onMat,
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: tones.holster,
        foregroundColor: tapeInk,
        minimumSize: const Size(64, 52),
        textStyle: buttonText,
        shape: corner,
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: onSurface,
        side: BorderSide(color: scheme.outline, width: 1.5),
        minimumSize: const Size(64, 52),
        textStyle: buttonText,
        shape: corner,
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: light ? Colors.white : const Color(0xFF1A2023),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(6)),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(6),
        borderSide: BorderSide(color: scheme.outline),
      ),
    ),
    chipTheme: ChipThemeData(
      showCheckmark: false,
      selectedColor: tones.holster,
      backgroundColor: tones.paper,
      side: BorderSide(color: scheme.outlineVariant),
      shape: corner,
      labelStyle: TextStyle(
        fontFamily: 'Barlow',
        fontSize: 15,
        fontWeight: FontWeight.w600,
        color: WidgetStateColor.resolveWith(
          (states) =>
              states.contains(WidgetState.selected) ? tapeInk : onSurface,
        ),
      ),
    ),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: tones.paper,
      showDragHandle: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(10)),
      ),
    ),
    // Without these the date range calendar takes the mat as its background.
    datePickerTheme: DatePickerThemeData(
      rangePickerBackgroundColor: tones.paper,
      rangePickerHeaderBackgroundColor: tones.mat,
      rangePickerHeaderForegroundColor: tones.onMat,
    ),
    dialogTheme: DialogThemeData(shape: corner),
    popupMenuTheme: PopupMenuThemeData(shape: corner),
    dividerTheme: DividerThemeData(
      color: scheme.outlineVariant,
      space: 1,
      thickness: 1,
    ),
  );
}
