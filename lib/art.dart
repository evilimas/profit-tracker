import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

import 'models.dart';

/// A drawing of the kind of thing that was bought, in its real colours.
/// Drawn on a 100 by 70 grid and scaled to [width].
class ItemArt extends StatelessWidget {
  const ItemArt(this.category, {super.key, this.width = 60});
  final Category category;
  final double width;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: CustomPaint(
      size: Size(width, width * 0.7),
      painter: _ItemPainter(
        category,
        // Dark controllers need a light edge to show up on dark paper.
        Theme.of(context).brightness == Brightness.dark
            ? const Color(0xFFBAC4C9)
            : _ink,
      ),
    ),
  );
}

const _ink = Color(0xFF16191B);
const _white = Color(0xFFF4F5F3);
const _carbon = Color(0xFF33393D);
const _mid = Color(0xFF5B646A);

class _ItemPainter extends CustomPainter {
  const _ItemPainter(this.category, this.edge);
  final Category category;
  final Color edge;

  static final _body = ui.Path()
    ..moveTo(31, 11)
    ..cubicTo(22, 11, 17, 15, 14, 24)
    ..lineTo(5, 50)
    ..cubicTo(2, 61, 8, 67, 14, 66)
    ..cubicTo(21, 65, 25, 56, 30, 51)
    ..cubicTo(33, 48, 36, 47, 40, 47)
    ..lineTo(60, 47)
    ..cubicTo(64, 47, 67, 48, 70, 51)
    ..cubicTo(75, 56, 79, 65, 86, 66)
    ..cubicTo(92, 67, 98, 61, 95, 50)
    ..lineTo(86, 24)
    ..cubicTo(83, 15, 78, 11, 69, 11)
    ..close();

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 100);
    switch (category) {
      case Category.ps5Controller:
        _ps5(canvas);
      case Category.ps4Controller:
        _ps4(canvas);
      case Category.xboxController:
        _offset(canvas, _carbon, const [
          Color(0xFFE8B923),
          Color(0xFFD8473A),
          Color(0xFF4FA64A),
          Color(0xFF3B7DD8),
        ]);
      case Category.otherController:
        _offset(canvas, const Color(0xFF8C979E), List.filled(4, _white));
      case Category.console:
        _console(canvas);
      case Category.other:
        _toolbox(canvas);
    }
  }

  Paint _fill(Color c) => Paint()..color = c;
  Paint _line([double width = 2, Color? color]) => Paint()
    ..color = color ?? edge
    ..style = PaintingStyle.stroke
    ..strokeWidth = width
    ..strokeJoin = StrokeJoin.round
    ..strokeCap = StrokeCap.round;

  void _shoulders(Canvas canvas, Color color) {
    for (final x in [19.0, 65.0]) {
      final r = RRect.fromLTRBR(x, 5, x + 16, 16, const Radius.circular(4));
      canvas
        ..drawRRect(r, _fill(color))
        ..drawRRect(r, _line());
    }
  }

  void _stick(Canvas canvas, Offset at, {Color rim = _mid}) => canvas
    ..drawCircle(at, 7, _fill(_ink))
    ..drawCircle(at, 4.6, _fill(rim))
    ..drawCircle(at, 3, _fill(_carbon));

  void _dpad(Canvas canvas, Offset at, Color color) {
    canvas
      ..drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(center: at, width: 12, height: 4.2),
          const Radius.circular(1),
        ),
        _fill(color),
      )
      ..drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(center: at, width: 4.2, height: 12),
          const Radius.circular(1),
        ),
        _fill(color),
      );
  }

  void _buttons(Canvas canvas, Offset at, List<Color> colors) {
    const around = [Offset(0, -5), Offset(5, 0), Offset(0, 5), Offset(-5, 0)];
    for (final (i, o) in around.indexed) {
      canvas.drawCircle(at + o, 2.4, _fill(colors[i]));
    }
  }

  void _ps5(Canvas canvas) {
    _shoulders(canvas, _white);
    canvas
      ..drawPath(_body, _fill(_white))
      ..save()
      ..clipPath(_body);
    // The dark lower half that wraps around the sticks.
    canvas
      ..drawPath(
        ui.Path()
          ..moveTo(35, 28)
          ..lineTo(65, 28)
          ..cubicTo(70, 34, 72, 42, 72, 53)
          ..lineTo(28, 53)
          ..cubicTo(28, 42, 30, 34, 35, 28)
          ..close(),
        _fill(_carbon),
      )
      ..restore()
      ..drawPath(_body, _line());
    final pad = RRect.fromLTRBR(36, 13, 64, 28, const Radius.circular(3));
    canvas
      ..drawRRect(pad, _fill(_white))
      ..drawRRect(pad, _line(1.4))
      ..drawLine(
        const Offset(34, 15),
        const Offset(35, 27),
        _line(1.6, const Color(0xFF3B7DD8)),
      )
      ..drawLine(
        const Offset(66, 15),
        const Offset(65, 27),
        _line(1.6, const Color(0xFF3B7DD8)),
      );
    _dpad(canvas, const Offset(24, 27), _mid);
    _buttons(canvas, const Offset(76, 27), List.filled(4, _mid));
    _stick(canvas, const Offset(39, 38));
    _stick(canvas, const Offset(61, 38));
  }

  void _ps4(Canvas canvas) {
    _shoulders(canvas, _carbon);
    canvas
      ..drawPath(_body, _fill(_carbon))
      ..drawPath(_body, _line());
    final pad = RRect.fromLTRBR(37, 13, 63, 27, const Radius.circular(2));
    canvas
      ..drawRRect(pad, _fill(_mid))
      ..drawLine(
        const Offset(40, 14.5),
        const Offset(60, 14.5),
        _line(1.8, const Color(0xFF5AA2F0)),
      );
    _dpad(canvas, const Offset(24, 26), _ink);
    canvas.drawCircle(const Offset(76, 26), 9.5, _fill(_ink));
    _buttons(canvas, const Offset(76, 26), const [
      Color(0xFF59B89A),
      Color(0xFFE0695F),
      Color(0xFF7D9BE0),
      Color(0xFFD48CC0),
    ]);
    _stick(canvas, const Offset(38, 39));
    _stick(canvas, const Offset(62, 39));
  }

  void _offset(Canvas canvas, Color body, List<Color> buttons) {
    _shoulders(canvas, body);
    canvas
      ..drawPath(_body, _fill(body))
      ..drawPath(_body, _line())
      ..drawCircle(const Offset(50, 17), 3.4, _fill(_white));
    _stick(canvas, const Offset(27, 26));
    _buttons(canvas, const Offset(74, 26), buttons);
    canvas.drawCircle(const Offset(39, 38), 7.4, _fill(_ink));
    _dpad(canvas, const Offset(39, 38), _mid);
    _stick(canvas, const Offset(61, 38));
  }

  void _console(Canvas canvas) {
    final core = RRect.fromLTRBR(40, 8, 60, 60, const Radius.circular(2));
    canvas
      ..drawOval(const Rect.fromLTRB(28, 58, 72, 68), _fill(_ink))
      ..drawRRect(core, _fill(_carbon))
      ..drawRRect(core, _line());
    for (final flip in [false, true]) {
      canvas.save();
      if (flip) {
        canvas
          ..translate(100, 0)
          ..scale(-1, 1);
      }
      final panel = ui.Path()
        ..moveTo(33, 2)
        ..cubicTo(28, 20, 28, 46, 33, 63)
        ..lineTo(45, 60)
        ..cubicTo(43, 44, 43, 22, 46, 6)
        ..close();
      canvas
        ..drawPath(panel, _fill(_white))
        ..drawPath(panel, _line())
        ..restore();
    }
    canvas
      ..drawLine(
        const Offset(50, 15),
        const Offset(50, 24),
        _line(1.8, const Color(0xFF5AA2F0)),
      )
      ..drawLine(const Offset(50, 34), const Offset(50, 52), _line(2.4, _ink));
  }

  void _toolbox(Canvas canvas) {
    final handle = RRect.fromLTRBR(36, 8, 64, 30, const Radius.circular(6));
    final box = RRect.fromLTRBR(14, 22, 86, 62, const Radius.circular(4));
    canvas
      ..drawRRect(handle, _line(8))
      ..drawRRect(handle, _line(4, _mid))
      ..drawRRect(box, _fill(const Color(0xFFC63D2F)))
      ..drawRRect(box, _line())
      ..drawLine(const Offset(14, 36), const Offset(86, 36), _line());
    for (final x in [28.0, 66.0]) {
      final clip = RRect.fromLTRBR(x, 31, x + 7, 43, const Radius.circular(1));
      canvas
        ..drawRRect(clip, _fill(_white))
        ..drawRRect(clip, _line(1.4));
    }
  }

  @override
  bool shouldRepaint(_ItemPainter old) =>
      old.category != category || old.edge != edge;
}
