import 'dart:math';

import 'package:material_ui/material_ui.dart';

import 'money.dart';
import 'theme.dart';

/// The soldering mat everything lies on, with its printed grid.
class Mat extends StatelessWidget {
  const Mat({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final tones = Tones.of(context);
    return ColoredBox(
      color: tones.mat,
      child: RepaintBoundary(
        child: CustomPaint(
          painter: _GridPainter(tones.onMat, 14, 0.07, 0.16),
          child: RepaintBoundary(child: child),
        ),
      ),
    );
  }
}

/// Squared paper, for charts.
class GraphPaper extends StatelessWidget {
  const GraphPaper({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => Material(
    color: Tones.of(context).paper,
    borderRadius: BorderRadius.circular(3),
    clipBehavior: Clip.antiAlias,
    child: CustomPaint(
      painter: _GridPainter(Tones.of(context).tapes[0], 12, 0.14, 0.3),
      child: Padding(padding: const EdgeInsets.all(16), child: child),
    ),
  );
}

class _GridPainter extends CustomPainter {
  const _GridPainter(this.color, this.step, this.fine, this.strong);
  final Color color;
  final double step, fine, strong;

  @override
  void paint(Canvas canvas, Size size) {
    final thin = Paint()..color = color.withValues(alpha: fine);
    final thick = Paint()..color = color.withValues(alpha: strong);
    for (var i = 1; i * step < size.width; i++) {
      canvas.drawRect(
        Rect.fromLTWH(i * step, 0, 1, size.height),
        i % 5 == 0 ? thick : thin,
      );
    }
    for (var i = 1; i * step < size.height; i++) {
      canvas.drawRect(
        Rect.fromLTWH(0, i * step, size.width, 1),
        i % 5 == 0 ? thick : thin,
      );
    }
  }

  @override
  bool shouldRepaint(_GridPainter old) => old.color != color;
}

/// A strip of coloured tape with something written on it in marker.
class Tape extends StatelessWidget {
  const Tape(this.text, {super.key, required this.tape, this.size = 19});
  final String text;
  final int tape;
  final double size;

  @override
  Widget build(BuildContext context) => Transform.rotate(
    // Nobody puts tape on perfectly straight.
    angle: (tape.isEven ? -1 : 1) * 0.012,
    child: CustomPaint(
      painter: _TapePainter(Tones.of(context).tape(tape)),
      child: Padding(
        padding: EdgeInsets.fromLTRB(size, size * 0.2, size, size * 0.24),
        child: Text(
          text,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontFamily: 'Marker',
            fontFamilyFallback: const ['Kalam'],
            fontSize: size,
            height: 1.2,
            color: tapeInk,
          ),
        ),
      ),
    ),
  );
}

class _TapePainter extends CustomPainter {
  const _TapePainter(this.color);
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final teeth = max(3, (size.height / 5).round());
    final step = size.height / teeth;
    final path = Path()..moveTo(3, 0);
    path.lineTo(size.width - 3, 0);
    for (var i = 0; i < teeth; i++) {
      path
        ..lineTo(size.width, (i + 0.5) * step)
        ..lineTo(size.width - 3, (i + 1) * step);
    }
    path.lineTo(3, size.height);
    for (var i = teeth - 1; i >= 0; i--) {
      path
        ..lineTo(0, (i + 0.5) * step)
        ..lineTo(3, i * step);
    }
    canvas
      ..drawPath(
        path.shift(const Offset(0, 1.5)),
        Paint()..color = const Color(0x33000000),
      )
      ..drawPath(path, Paint()..color = color)
      ..drawRect(
        Rect.fromLTWH(3, size.height * 0.12, size.width - 6, 2),
        Paint()..color = const Color(0x40FFFFFF),
      );
  }

  @override
  bool shouldRepaint(_TapePainter old) => old.color != color;
}

/// A bench multimeter: rubber holster, dark body and an LCD for [child].
class Multimeter extends StatelessWidget {
  const Multimeter({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => Container(
    decoration: BoxDecoration(
      color: Tones.of(context).holster,
      borderRadius: BorderRadius.circular(20),
      boxShadow: const [
        BoxShadow(color: Color(0x59000000), offset: Offset(0, 4)),
      ],
    ),
    padding: const EdgeInsets.fromLTRB(9, 9, 9, 12),
    child: Container(
      decoration: BoxDecoration(
        color: meterBody,
        borderRadius: BorderRadius.circular(12),
      ),
      padding: const EdgeInsets.all(12),
      child: Container(
        decoration: BoxDecoration(
          // The frame shades the top edge of the glass.
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Color.lerp(Tones.of(context).lcd, lcdInk, 0.35)!,
              Tones.of(context).lcd,
            ],
            stops: const [0, 0.05],
          ),
          borderRadius: BorderRadius.circular(5),
        ),
        padding: const EdgeInsets.fromLTRB(14, 10, 14, 12),
        child: child,
      ),
    ),
  );
}

/// An amount in LCD segments. Counts to a new value when it changes.
class LcdAmount extends StatelessWidget {
  const LcdAmount({
    super.key,
    required this.cents,
    required this.currency,
    required this.height,
    this.signed = true,
  });
  final int cents;
  final String currency;
  final double height;
  final bool signed;

  @override
  Widget build(BuildContext context) {
    final still = MediaQuery.disableAnimationsOf(context);
    return Semantics(
      label: formatMoney(cents, currency, signed: signed),
      child: ExcludeSemantics(
        child: FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              TweenAnimationBuilder<double>(
                tween: Tween(end: cents.toDouble()),
                duration: still
                    ? Duration.zero
                    : const Duration(milliseconds: 450),
                curve: Curves.easeOutCubic,
                builder: (context, value, _) {
                  // Cents only at the end, or they flicker while counting.
                  final now = value.round() == cents
                      ? cents
                      : (value / 100).round() * 100;
                  final text = lcdText(now, signed: signed);
                  return CustomPaint(
                    size: Size(_SegmentPainter.widthOf(text, height), height),
                    painter: _SegmentPainter(text),
                  );
                },
              ),
              SizedBox(width: height * 0.04),
              Text(
                currency,
                textScaler: TextScaler.noScaling,
                style: TextStyle(
                  fontSize: max(14, height * 0.42),
                  height: 1,
                  fontWeight: FontWeight.w700,
                  color: lcdInk,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// What the segments show: digits, a space between thousands, a point for
/// cents and a sign.
String lcdText(int cents, {bool signed = true}) {
  final sign = cents < 0 ? '-' : (signed && cents > 0 ? '+' : '');
  final abs = cents.abs();
  final whole = (abs ~/ 100).toString().replaceAllMapped(
    RegExp(r'\B(?=(\d{3})+$)'),
    (_) => ' ',
  );
  final rest = abs % 100;
  return '$sign$whole${rest == 0 ? '' : '.${'$rest'.padLeft(2, '0')}'}';
}

class _SegmentPainter extends CustomPainter {
  const _SegmentPainter(this.text);
  final String text;

  static const _on = {
    '0': 'abcdef',
    '1': 'bc',
    '2': 'abged',
    '3': 'abgcd',
    '4': 'fgbc',
    '5': 'afgcd',
    '6': 'afgedc',
    '7': 'abc',
    '8': 'abcdefg',
    '9': 'abcdfg',
  };

  static double _advance(String c, double h) => switch (c) {
    ' ' => h * 0.34,
    '.' => h * 0.2,
    '+' || '-' => h * 0.56,
    _ => h * 0.66,
  };

  static double widthOf(String text, double h) =>
      text.split('').fold(h * 0.08, (w, c) => w + _advance(c, h));

  @override
  void paint(Canvas canvas, Size size) {
    final h = size.height;
    final on = Paint()..color = lcdInk;
    final off = Paint()..color = lcdInk.withValues(alpha: 0.06);
    // Real segment digits lean a little.
    canvas.transform(
      (Matrix4.identity()
            ..setEntry(0, 1, -0.08)
            ..setEntry(0, 3, h * 0.08))
          .storage,
    );
    var x = 0.0;
    for (final c in text.split('')) {
      final t = h * 0.12;
      final w = h * 0.52;
      if (_on[c] case final lit?) {
        for (final s in 'abcdefg'.split('')) {
          canvas.drawPath(_segment(s, x, w, h, t), lit.contains(s) ? on : off);
        }
      } else if (c == '.') {
        canvas.drawRect(Rect.fromLTWH(x, h - t, t, t), on);
      } else if (c == '+' || c == '-') {
        final cx = x + h * 0.21;
        canvas.drawRect(
          Rect.fromCenter(
            center: Offset(cx, h / 2),
            width: h * 0.36,
            height: t * 0.9,
          ),
          on,
        );
        if (c == '+') {
          canvas.drawRect(
            Rect.fromCenter(
              center: Offset(cx, h / 2),
              width: t * 0.9,
              height: h * 0.36,
            ),
            on,
          );
        }
      }
      x += _advance(c, h);
    }
  }

  Path _segment(String s, double x, double w, double h, double t) {
    const gap = 0.6;
    Path across(double y) => Path()
      ..moveTo(x + t / 2 + gap, y)
      ..lineTo(x + t + gap, y - t / 2)
      ..lineTo(x + w - t - gap, y - t / 2)
      ..lineTo(x + w - t / 2 - gap, y)
      ..lineTo(x + w - t - gap, y + t / 2)
      ..lineTo(x + t + gap, y + t / 2)
      ..close();
    Path down(double cx, double top, double bottom) => Path()
      ..moveTo(cx, top + gap)
      ..lineTo(cx + t / 2, top + t / 2 + gap)
      ..lineTo(cx + t / 2, bottom - t / 2 - gap)
      ..lineTo(cx, bottom - gap)
      ..lineTo(cx - t / 2, bottom - t / 2 - gap)
      ..lineTo(cx - t / 2, top + t / 2 + gap)
      ..close();
    final (left, right) = (x + t / 2, x + w - t / 2);
    final (top, middle, bottom) = (t / 2, h / 2, h - t / 2);
    return switch (s) {
      'a' => across(top),
      'g' => across(middle),
      'd' => across(bottom),
      'f' => down(left, top, middle),
      'b' => down(right, top, middle),
      'e' => down(left, middle, bottom),
      _ => down(right, middle, bottom),
    };
  }

  @override
  bool shouldRepaint(_SegmentPainter old) => old.text != text;
}

/// The bar scale multimeters have under the number, used for the goal.
class LcdBar extends StatelessWidget {
  const LcdBar({super.key, required this.value});
  final double value;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: CustomPaint(
      size: const Size(double.infinity, 12),
      painter: _LcdBarPainter(value.clamp(0, 1)),
    ),
  );
}

class _LcdBarPainter extends CustomPainter {
  const _LcdBarPainter(this.value);
  final double value;

  @override
  void paint(Canvas canvas, Size size) {
    const bars = 40;
    final step = size.width / bars;
    final lit = value == 0 ? 0 : max(1, (value * bars).floor());
    for (var i = 0; i < bars; i++) {
      final tall = i % 10 == 0 || i == bars - 1;
      canvas.drawRect(
        Rect.fromLTWH(
          i * step,
          tall ? 0 : 4,
          step * 0.55,
          size.height - (tall ? 0 : 4),
        ),
        Paint()..color = lcdInk.withValues(alpha: i < lit ? 1 : 0.14),
      );
    }
  }

  @override
  bool shouldRepaint(_LcdBarPainter old) => old.value != value;
}

/// A row of dashes, like the fold on a receipt.
class Dashes extends StatelessWidget {
  const Dashes({super.key});

  @override
  Widget build(BuildContext context) => CustomPaint(
    size: const Size(double.infinity, 1),
    painter: _DashPainter(Theme.of(context).colorScheme.outline),
  );
}

class _DashPainter extends CustomPainter {
  const _DashPainter(this.color);
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 1;
    for (var x = 0.0; x < size.width; x += 8) {
      canvas.drawLine(Offset(x, 0), Offset(min(x + 4, size.width), 0), paint);
    }
  }

  @override
  bool shouldRepaint(_DashPainter old) => old.color != color;
}

/// Paper with the bottom torn off, like a till receipt.
class TornPaper extends StatelessWidget {
  const TornPaper({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => ClipPath(
    clipper: const _TornEdge(),
    child: Material(color: Tones.of(context).paper, child: child),
  );
}

class _TornEdge extends CustomClipper<Path> {
  const _TornEdge();

  @override
  Path getClip(Size size) {
    const depth = 7.0;
    final teeth = max(1, (size.width / 14).round());
    final step = size.width / teeth;
    final path = Path()..lineTo(0, size.height - depth);
    for (var i = 0; i < teeth; i++) {
      path
        ..lineTo((i + 0.5) * step, size.height)
        ..lineTo((i + 1) * step, size.height - depth);
    }
    return path
      ..lineTo(size.width, 0)
      ..close();
  }

  @override
  bool shouldReclip(_TornEdge old) => false;
}
