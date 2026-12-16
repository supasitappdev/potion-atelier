import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

import '../../core/board.dart';
import '../palette.dart';
import 'skins.dart';

/// A pour in progress. [t] runs 0..1: lift (0-0.25), pour (0.25-0.75),
/// return (0.75-1). The board state is already committed; this is visual only.
class PourAnimation {
  const PourAnimation({
    required this.from,
    required this.to,
    required this.count,
    required this.color,
    required this.before,
    required this.t,
    required this.reduceMotion,
  });

  final int from;
  final int to;
  final int count;
  final int color;
  final Board before;
  final double t;
  final bool reduceMotion;

  double get pourProgress {
    if (reduceMotion) return t;
    return ((t - 0.25) / 0.5).clamp(0.0, 1.0);
  }

  double get travel {
    if (reduceMotion) return 0;
    if (t < 0.25) return Curves.easeOut.transform(t / 0.25);
    if (t > 0.75) return 1 - Curves.easeIn.transform((t - 0.75) / 0.25);
    return 1;
  }
}

class BoardPainter extends CustomPainter {
  BoardPainter({
    required this.board,
    required this.slots,
    required this.style,
    required this.showSymbols,
    this.selected,
    this.hint,
    this.pour,
    this.shakeIndex,
    this.shake = 0,
    this.sparkle = 0,
    this.sprite,
  });

  final Board board;
  final List<Rect> slots;
  final BottleStyle style;
  final bool showSymbols;
  final int? selected;
  final Move? hint;
  final PourAnimation? pour;
  final int? shakeIndex;
  final double shake;

  /// 0..1 looping value for the twinkle on finished bottles.
  final double sparkle;

  /// The skin's glass sprite; null until decoded (a drawn outline stands in).
  final ui.Image? sprite;

  @override
  void paint(Canvas canvas, Size size) {
    final p = pour;
    // Draw the pouring bottle last so it sits on top of its neighbours.
    final order = [
      for (var i = 0; i < slots.length && i < board.bottleCount; i++)
        if (p == null || p.reduceMotion || i != p.from) i,
      if (p != null && !p.reduceMotion) p.from,
    ];
    for (final i in order) {
      _paintSlot(canvas, i);
    }
    if (p != null &&
        !p.reduceMotion &&
        p.pourProgress > 0 &&
        p.pourProgress < 1) {
      _paintStream(canvas, p);
    }
  }

  List<(int, double, bool)> _segments(int i) {
    final p = pour;
    if (p != null && i == p.from) {
      final b = p.before.bottles[i];
      final h = p.before.hidden[i];
      final keep = b.length - p.count;
      return [
        for (var k = 0; k < b.length; k++)
          (b[k], k < keep ? 1.0 : 1.0 - p.pourProgress, h[k]),
      ];
    }
    if (p != null && i == p.to) {
      final b = p.before.bottles[i];
      final h = p.before.hidden[i];
      return [
        for (var k = 0; k < b.length; k++) (b[k], 1.0, h[k]),
        for (var k = 0; k < p.count; k++) (p.color, p.pourProgress, false),
      ];
    }
    final b = board.bottles[i];
    final h = board.hidden[i];
    return [for (var k = 0; k < b.length; k++) (b[k], 1.0, h[k])];
  }

  void _paintSlot(Canvas canvas, int i) {
    var rect = slots[i];
    final p = pour;
    final lift = rect.height * 0.12;
    if (selected == i) rect = rect.shift(Offset(0, -lift));
    if (shakeIndex == i && shake > 0) {
      rect = rect.shift(
        Offset(math.sin(shake * math.pi * 6) * 6 * (1 - shake), 0),
      );
    }
    final geo = BottleGeometry(rect, style.skinId, board.capacity);
    canvas.save();
    if (p != null && i == p.from && !p.reduceMotion) {
      final (center, angle) = _pourPose(p);
      final start = slots[i].center.translate(0, -lift);
      final c = Offset.lerp(start, center, p.travel)!;
      canvas.translate(c.dx, c.dy);
      canvas.rotate(angle * p.travel);
      canvas.translate(-rect.center.dx, -rect.center.dy);
    }
    final complete =
        (p == null || (i != p.from && i != p.to)) && board.isComplete(i);
    _paintBottle(
      canvas,
      geo,
      _segments(i),
      complete,
      isHint: hint != null && (hint!.from == i || hint!.to == i),
    );
    canvas.restore();
  }

  /// Where the source bottle sits while pouring: mouth just above the target.
  (Offset, double) _pourPose(PourAnimation p) {
    final src = slots[p.from];
    final dst = slots[p.to];
    final dir = dst.center.dx >= src.center.dx ? 1.0 : -1.0;
    // Hold the source high above the target so its tilted body clears the
    // target and its neighbours, even when the two bottles are side by side.
    final angle = dir * 1.05;
    final dstGeo = BottleGeometry(dst, style.skinId, board.capacity);
    final desiredMouth = dstGeo.mouth.translate(
      -dir * src.width * 0.1,
      -src.height * 0.3,
    );
    final v = BottleGeometry.mouthFromCenter(src.size, board.capacity);
    final rotated = Offset(
      v.dx * math.cos(angle) - v.dy * math.sin(angle),
      v.dx * math.sin(angle) + v.dy * math.cos(angle),
    );
    return (desiredMouth - rotated, angle);
  }

  void _paintStream(Canvas canvas, PourAnimation p) {
    final (center, angle) = _pourPose(p);
    final src = slots[p.from];
    final v = BottleGeometry.mouthFromCenter(src.size, board.capacity);
    final mouth =
        center +
        Offset(
          v.dx * math.cos(angle) - v.dy * math.sin(angle),
          v.dx * math.sin(angle) + v.dy * math.cos(angle),
        );
    final dstGeo = BottleGeometry(slots[p.to], style.skinId, board.capacity);
    final area = dstGeo.liquidArea;
    final unitH = area.height / board.capacity;
    final level = p.before.bottles[p.to].length + p.count * p.pourProgress;
    final surface = Offset(dstGeo.mouth.dx, area.bottom - unitH * level);
    final paint = Paint()
      ..color = LiquidColors.of(p.color).color
      ..strokeWidth = src.width * 0.14
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(
      mouth,
      Offset(surface.dx, math.max(surface.dy, mouth.dy)),
      paint,
    );
  }

  void _paintBottle(
    Canvas canvas,
    BottleGeometry geo,
    List<(int, double, bool)> segs,
    bool complete, {
    required bool isHint,
  }) {
    final outline = geo.outline;
    if (style.glow != null || isHint) {
      canvas.drawPath(
        outline,
        Paint()
          ..color = isHint ? AppColors.gold.withValues(alpha: 0.8) : style.glow!
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 10),
      );
    }
    // Liquid, clipped to the glass.
    canvas.save();
    canvas.clipPath(outline);
    final area = geo.liquidArea;
    final unitH = area.height / board.capacity;
    var y = area.bottom;
    // Bottom layer extends under the curved base so no gap shows.
    var first = true;
    for (final (color, amount, hidden) in segs) {
      if (amount <= 0) continue;
      final h = unitH * amount;
      final rect = Rect.fromLTRB(
        geo.body.left,
        y - h,
        geo.body.right,
        first ? geo.body.bottom + 2 : y + 0.5,
      );
      first = false;
      final c = hidden ? const Color(0xFF3B3346) : LiquidColors.of(color).color;
      canvas.drawRect(rect, Paint()..color = c);
      if (!hidden) _paintShading(canvas, rect, y - h, h);
      if (amount >= 0.999) {
        final cell = Rect.fromLTRB(area.left, y - h, area.right, y);
        if (hidden) {
          _paintQuestion(canvas, cell);
        } else if (showSymbols) {
          _paintSymbol(canvas, LiquidColors.of(color), cell);
        }
      }
      y -= h;
    }
    canvas.restore();
    // Glass on top: the painted sprite, without its cork band until the
    // bottle is complete.
    final img = sprite;
    if (img != null) {
      final k = img.height / BottleSpec.height;
      final paint = Paint()..filterQuality = FilterQuality.medium;
      final r = geo.r;
      final sy = r.height / BottleSpec.heightFor(geo.capacity);
      final w = img.width.toDouble();
      // Draw in three slices: top and base as painted, the straight middle
      // band stretched for 5-6 layer bottles. Skip the cork band until the
      // bottle is complete.
      void slice(double from, double to) {
        if (to <= from) return;
        canvas.drawImageRect(
          img,
          Rect.fromLTRB(0, from * k, w, to * k),
          Rect.fromLTRB(
            r.left,
            r.top + BottleSpec.stretchY(from, geo.capacity) * sy,
            r.right,
            r.top + BottleSpec.stretchY(to, geo.capacity) * sy,
          ),
          paint,
        );
      }

      final top = complete ? 0.0 : BottleSpec.corkBottom;
      if (BottleSpec.extraFor(geo.capacity) == 0) {
        slice(top, BottleSpec.height);
      } else {
        slice(top, BottleSpec.stretchTop);
        slice(BottleSpec.stretchTop, BottleSpec.stretchBottom);
        slice(BottleSpec.stretchBottom, BottleSpec.height);
      }
    } else {
      canvas.drawPath(
        outline,
        Paint()..color = Colors.white.withValues(alpha: 0.08),
      );
      canvas.drawPath(
        outline,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2
          ..color = style.rim.withValues(alpha: 0.85),
      );
    }
    if (complete) _paintSparkles(canvas, geo);
  }

  /// Soft glassy light on each layer, as in the palette mockup: darker
  /// violet edges left and right, a white sheen fading down from the top of
  /// the layer, a slight shadow at its base and a thin line between layers.
  void _paintShading(Canvas canvas, Rect rect, double top, double h) {
    canvas.drawRect(
      rect,
      Paint()
        ..shader = const LinearGradient(
          colors: [
            Color(0x2B1B0B40),
            Color(0x00000000),
            Color(0x00000000),
            Color(0x35291349),
          ],
          stops: [0, 0.24, 0.76, 1],
        ).createShader(rect),
    );
    final layer = Rect.fromLTWH(rect.left, top, rect.width, h);
    canvas.drawRect(
      layer,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Color(0x44FFFFFF),
            Color(0x00FFFFFF),
            Color(0x00FFFFFF),
            Color(0x14220B2F),
          ],
          stops: [0, 0.12, 0.75, 1],
        ).createShader(layer),
    );
    canvas.drawRect(
      Rect.fromLTWH(rect.left, top, rect.width, math.min(1.2, h)),
      Paint()..color = const Color(0x60261339),
    );
  }

  void _paintSparkles(Canvas canvas, BottleGeometry geo) {
    final r = geo.r;
    final pts = [
      Offset(r.left - 4, r.top + r.height * 0.2),
      Offset(r.right + 3, r.top + r.height * 0.35),
      Offset(r.center.dx + r.width * 0.25, r.top - 6),
    ];
    for (var k = 0; k < pts.length; k++) {
      final phase = (sparkle + k / pts.length) % 1.0;
      final s = 2.5 + 3.5 * math.sin(phase * math.pi);
      final paint = Paint()
        ..color = AppColors.gold.withValues(
          alpha: 0.5 + 0.5 * math.sin(phase * math.pi),
        );
      final c = pts[k];
      final path = Path()
        ..moveTo(c.dx, c.dy - s)
        ..lineTo(c.dx + s * 0.3, c.dy - s * 0.3)
        ..lineTo(c.dx + s, c.dy)
        ..lineTo(c.dx + s * 0.3, c.dy + s * 0.3)
        ..lineTo(c.dx, c.dy + s)
        ..lineTo(c.dx - s * 0.3, c.dy + s * 0.3)
        ..lineTo(c.dx - s, c.dy)
        ..lineTo(c.dx - s * 0.3, c.dy - s * 0.3)
        ..close();
      canvas.drawPath(path, paint);
    }
  }

  void _paintQuestion(Canvas canvas, Rect cell) {
    final tp = TextPainter(
      text: TextSpan(
        text: '?',
        style: TextStyle(
          color: AppColors.parchment.withValues(alpha: 0.8),
          fontSize: math.min(cell.height, cell.width) * 0.6,
          fontWeight: FontWeight.bold,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, cell.center - Offset(tp.width / 2, tp.height / 2));
  }

  static void _paintSymbol(Canvas canvas, LiquidStyle liquid, Rect cell) {
    final s = math.min(cell.height, cell.width) * 0.22;
    final c = cell.center;
    final dark = liquid.color.computeLuminance() > 0.45;
    final paint = Paint()
      ..color = (dark ? Colors.black : Colors.white).withValues(alpha: 0.42)
      ..style = PaintingStyle.fill;
    final path = Path();
    switch (liquid.symbol) {
      case LiquidSymbol.circle:
        path.addOval(Rect.fromCircle(center: c, radius: s));
      case LiquidSymbol.triangle:
        path
          ..moveTo(c.dx, c.dy - s)
          ..lineTo(c.dx + s, c.dy + s * 0.8)
          ..lineTo(c.dx - s, c.dy + s * 0.8)
          ..close();
      case LiquidSymbol.star:
        for (var k = 0; k < 10; k++) {
          final r = k.isEven ? s * 1.1 : s * 0.45;
          final a = -math.pi / 2 + k * math.pi / 5;
          final pt = c + Offset(math.cos(a) * r, math.sin(a) * r);
          k == 0 ? path.moveTo(pt.dx, pt.dy) : path.lineTo(pt.dx, pt.dy);
        }
        path.close();
      case LiquidSymbol.diamond:
        path
          ..moveTo(c.dx, c.dy - s * 1.1)
          ..lineTo(c.dx + s * 0.8, c.dy)
          ..lineTo(c.dx, c.dy + s * 1.1)
          ..lineTo(c.dx - s * 0.8, c.dy)
          ..close();
      case LiquidSymbol.square:
        path.addRect(
          Rect.fromCenter(center: c, width: s * 1.7, height: s * 1.7),
        );
      case LiquidSymbol.drop:
        path
          ..moveTo(c.dx, c.dy - s * 1.2)
          ..quadraticBezierTo(c.dx + s * 1.1, c.dy + s * 0.2, c.dx, c.dy + s)
          ..quadraticBezierTo(
            c.dx - s * 1.1,
            c.dy + s * 0.2,
            c.dx,
            c.dy - s * 1.2,
          )
          ..close();
      case LiquidSymbol.moon:
        final outer = Path()..addOval(Rect.fromCircle(center: c, radius: s));
        final inner = Path()
          ..addOval(
            Rect.fromCircle(
              center: c.translate(s * 0.5, -s * 0.2),
              radius: s * 0.85,
            ),
          );
        canvas.drawPath(
          Path.combine(PathOperation.difference, outer, inner),
          paint,
        );
        return;
      case LiquidSymbol.heart:
        path
          ..moveTo(c.dx, c.dy + s)
          ..cubicTo(
            c.dx - s * 1.6,
            c.dy - s * 0.2,
            c.dx - s * 0.6,
            c.dy - s * 1.4,
            c.dx,
            c.dy - s * 0.4,
          )
          ..cubicTo(
            c.dx + s * 0.6,
            c.dy - s * 1.4,
            c.dx + s * 1.6,
            c.dy - s * 0.2,
            c.dx,
            c.dy + s,
          )
          ..close();
      case LiquidSymbol.plus:
        path
          ..addRect(Rect.fromCenter(center: c, width: s * 2, height: s * 0.6))
          ..addRect(Rect.fromCenter(center: c, width: s * 0.6, height: s * 2));
      case LiquidSymbol.ring:
        canvas.drawCircle(
          c,
          s * 0.8,
          paint
            ..style = PaintingStyle.stroke
            ..strokeWidth = s * 0.45,
        );
        return;
    }
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant BoardPainter old) => true;
}

/// Computes bottle hitboxes: one row up to 5 bottles, otherwise two rows.
/// Bottles with 5-6 layers are taller ([capacity]); they keep the same
/// headroom, so in a short row they get a little narrower instead.
List<Rect> layoutBottles(Size size, int count, [int capacity = 4]) {
  if (count == 0) return const [];
  final rows = count <= 5 ? 1 : 2;
  final perRow = (count / rows).ceil();
  final colW = size.width / perRow;
  final maxW = colW * 0.72;
  final rowH = size.height / rows;
  // Leave headroom in each row for the lift and the pour pose.
  final aspect = BottleSpec.aspectFor(capacity);
  final bottleW = math.min(maxW, math.min(84.0, rowH / (3.6 * aspect / 2.9)));
  final bottleH = bottleW * aspect;
  final out = <Rect>[];
  for (var i = 0; i < count; i++) {
    final row = i ~/ perRow;
    final inRow = row == rows - 1 ? count - perRow * (rows - 1) : perRow;
    final col = i % perRow;
    final rowWidth = inRow * colW;
    final x0 = (size.width - rowWidth) / 2;
    final cx = x0 + colW * (col + 0.5);
    final cy = rowH * (row + 0.5) + bottleH * 0.06;
    out.add(
      Rect.fromCenter(center: Offset(cx, cy), width: bottleW, height: bottleH),
    );
  }
  return out;
}
