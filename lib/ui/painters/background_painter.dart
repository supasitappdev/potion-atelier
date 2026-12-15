import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../palette.dart';

/// Placeholder scene art for the three launch themes. Replace with painted
/// backgrounds from docs/ART_ASSET_LIST.md when they are ready.
class BackgroundPainter extends CustomPainter {
  BackgroundPainter(this.themeId, {this.time = 0});

  final String themeId;
  final double time;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    switch (themeId) {
      case 'forest':
        _gradient(canvas, rect, const [Color(0xFF0F2A22), Color(0xFF1D3F2F), Color(0xFF263C24)]);
        _trees(canvas, size);
        _motes(canvas, size, const Color(0xFFCFF29B));
      case 'moonlit':
        _gradient(canvas, rect, const [Color(0xFF14163A), AppColors.mystic, Color(0xFF203046)]);
        canvas.drawCircle(Offset(size.width * 0.8, size.height * 0.12), 34,
            Paint()..color = const Color(0xFFF3EFD8));
        canvas.drawCircle(Offset(size.width * 0.8, size.height * 0.12), 60,
            Paint()
              ..color = const Color(0x33F3EFD8)
              ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 24));
        _motes(canvas, size, Colors.white);
      default:
        _gradient(canvas, rect, const [Color(0xFF2B1D14), AppColors.forest, Color(0xFF3A2A1E)]);
        _shelf(canvas, size);
        _candles(canvas, size);
    }
  }

  void _gradient(Canvas canvas, Rect rect, List<Color> colors) {
    canvas.drawRect(
      rect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: colors,
        ).createShader(rect),
    );
  }

  void _shelf(Canvas canvas, Size size) {
    final y = size.height * 0.86;
    canvas.drawRect(Rect.fromLTWH(0, y, size.width, 14), Paint()..color = AppColors.wood);
    canvas.drawRect(Rect.fromLTWH(0, y + 14, size.width, size.height - y),
        Paint()..color = const Color(0xFF241810));
  }

  void _candles(Canvas canvas, Size size) {
    for (final x in [0.08, 0.92]) {
      final base = Offset(size.width * x, size.height * 0.86);
      canvas.drawRect(Rect.fromCenter(center: base.translate(0, -22), width: 12, height: 44),
          Paint()..color = AppColors.parchment);
      final flicker = 1 + 0.08 * math.sin(time * 2 * math.pi * 3 + x * 10);
      canvas.drawCircle(base.translate(0, -52), 40 * flicker,
          Paint()
            ..color = const Color(0x44FFC66B)
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 26));
      canvas.drawOval(Rect.fromCenter(center: base.translate(0, -50), width: 8, height: 14 * flicker),
          Paint()..color = const Color(0xFFFFC66B));
    }
  }

  void _trees(Canvas canvas, Size size) {
    final paint = Paint()..color = const Color(0xFF0B1F18);
    for (var i = 0; i < 7; i++) {
      final x = size.width * (i / 6);
      final h = size.height * (0.25 + 0.08 * ((i * 37) % 5) / 5);
      final path = Path()
        ..moveTo(x - 50, size.height)
        ..lineTo(x, size.height - h)
        ..lineTo(x + 50, size.height)
        ..close();
      canvas.drawPath(path, paint);
    }
  }

  void _motes(Canvas canvas, Size size, Color color) {
    for (var i = 0; i < 24; i++) {
      final x = ((i * 73) % 100) / 100 * size.width;
      final y = ((i * 41) % 100) / 100 * size.height * 0.7;
      final a = 0.25 + 0.25 * math.sin(time * 2 * math.pi + i);
      canvas.drawCircle(Offset(x, y), 1.6, Paint()..color = color.withValues(alpha: a));
    }
  }

  @override
  bool shouldRepaint(covariant BackgroundPainter old) =>
      old.themeId != themeId || old.time != time;
}
