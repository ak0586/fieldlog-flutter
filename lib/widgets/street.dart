import 'package:flutter/material.dart';

/// A small shopfront drawn in the same palette as the visit summary.
class Street extends CustomPainter {
  const Street();
  @override
  void paint(Canvas canvas, Size size) {
    const gold = Color(0xffffc463),
        cream = Color(0xfffff1ce),
        mint = Color(0xff97d5ae),
        dark = Color(0xff153e36),
        glass = Color(0xff35786b);
    final p = Paint();
    void box(
      double x,
      double y,
      double w,
      double h,
      Color color, [
      double radius = 0,
    ]) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(x, y, w, h),
          Radius.circular(radius),
        ),
        p..color = color,
      );
    }

    void dot(double x, double y, double r, Color color) =>
        canvas.drawCircle(Offset(x, y), r, p..color = color);
    // Background skyline and sun.
    dot(122, 45, 36, gold);
    box(11, 28, 38, 5, mint, 4);
    box(24, 23, 17, 7, mint, 4);
    box(136, 64, 40, 66, glass, 4);
    for (var i = 0; i < 3; i++) {
      box(153, 72 + i * 14, 6, 8, mint);
      box(165, 72 + i * 14, 6, 8, mint);
    }
    // Storefront, windows and door.
    box(38, 42, 104, 77, cream, 3);
    box(34, 37, 112, 9, mint, 3);
    box(48, 76, 48, 34, dark, 2);
    box(51, 79, 42, 26, glass);
    box(71, 79, 3, 26, cream);
    box(103, 76, 29, 43, dark, 2);
    box(106, 79, 23, 40, glass);
    box(109, 98, 3, 7, cream, 1);
    // Alternate the stripes on the awning.
    for (var i = 0; i < 8; i++) {
      final x = 30.0 + i * 15;
      final c = i.isEven ? const Color(0xffed854f) : cream;
      canvas.drawPath(
        Path()
          ..moveTo(38 + i * 13, 46)
          ..relativeLineTo(13, 0)
          ..lineTo(x + 15, 63)
          ..lineTo(x, 63)
          ..close(),
        p..color = c,
      );
      dot(x + 7.5, 63, 7.5, c);
    }
    // Foreground planter and pavement.
    dot(19, 86, 13, mint);
    dot(24, 74, 10, mint);
    box(21, 87, 3, 31, glass);
    box(13, 105, 19, 15, gold, 3);
    box(0, 119, 172, 3, mint, 2);
    box(35, 127, 90, 2, glass, 1);
  }

  @override
  bool shouldRepaint(Street oldDelegate) => false;
}
