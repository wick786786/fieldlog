import 'package:material_ui/material_ui.dart';

/// A small streetscape drawn using the active theme, including in dark mode.
class Storefront extends CustomPainter {
  const Storefront(this.colors);
  final ColorScheme colors;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 280, size.height / 160);
    final green = colors.primary;
    final paper = colors.surface;
    final ink = colors.onSurface;
    final pale = colors.primaryContainer;
    Color tint(double amount) => Color.lerp(paper, green, amount)!;
    void box(double x, double y, double w, double h, Color color, [double r = 0]) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(Rect.fromLTWH(x, y, w, h), Radius.circular(r)),
        Paint()..color = color,
      );
    }

    void dot(double x, double y, double radius, Color color) {
      canvas.drawCircle(Offset(x, y), radius, Paint()..color = color);
    }

    dot(142, 81, 74, pale);
    dot(197, 35, 18, tint(.35));
    for (final x in [32.0, 208.0]) {
      box(x, 76, 42, 64, tint(.16), 4);
      for (var i = 0; i < 3; i++) {
        box(x + 5 + i * 12, 82, 7, 16, paper, 2);
      }
    }
    box(44, 137, 192, 8, tint(.16), 4);
    box(74, 47, 132, 92, tint(.31), 3);
    box(78, 51, 124, 88, paper);
    box(68, 40, 144, 10, green, 3);
    box(74, 35, 132, 6, ink, 2);
    box(84, 82, 68, 45, green, 2);
    box(87, 85, 62, 39, tint(.26));
    box(116, 85, 3, 39, green);
    box(80, 126, 76, 5, ink, 2);
    box(160, 82, 35, 57, green, 2);
    box(164, 86, 27, 39, tint(.18));
    dot(168, 115, 2, ink);
    for (var i = 0; i < 5; i++) {
      box(92 + i * 10, 112 + (i % 3) * 3, 7, 12 - (i % 3) * 3, tint(.62), 1);
    }
    box(74, 65, 132, 14, tint(.4), 4);
    for (var i = 0; i < 11; i++) {
      final left = 74 + i * 12.0;
      final end = 63 + i * 14.0;
      final color = i.isEven ? green : tint(.08);
      final stripe = Path()
        ..moveTo(left, 50)
        ..lineTo(left + 12, 50)
        ..lineTo(end + 14, 67)
        ..lineTo(end, 67)
        ..close();
      canvas.drawPath(stripe, Paint()..color = color);
      box(end, 65, 14, 11, i.isEven ? Color.lerp(green, ink, .24)! : tint(.2), 5);
    }
    for (final x in [52.0, 229.0]) {
      final y = x == 52 ? 84.0 : 102.0;
      dot(x, y, 17, tint(.58));
      dot(x - 8, y + 11, 14, tint(.67));
      dot(x + 7, y + 10, 14, tint(.8));
      box(x - 1, y, 2, 133 - y, ink, 1);
      box(x - 10, 123, 20, 16, green, 3);
      box(x - 12, 122, 24, 4, ink, 2);
    }
    box(17, 139, 246, 1.5, green, 1);
    box(123, 147, 74, 1.5, tint(.36), 1);
    box(87, 151, 29, 1.5, tint(.26), 1);
  }

  @override
  bool shouldRepaint(Storefront oldDelegate) => colors != oldDelegate.colors;
}
