import 'package:material_ui/material_ui.dart';

enum BottleShape { tube, flask, round, decanter, carafe }

/// Visual-only bottle skin. Skins never change capacity or the tap hitbox.
class BottleStyle {
  const BottleStyle({
    required this.shape,
    required this.glass,
    required this.rim,
    required this.cork,
    this.glow,
  });

  final BottleShape shape;
  final Color glass;
  final Color rim;
  final Color cork;
  final Color? glow;

  static BottleStyle of(String skinId) => switch (skinId) {
        'crystal' => const BottleStyle(shape: BottleShape.tube,
            glass: Color(0x33BFE9FF), rim: Color(0xFFBFE9FF), cork: Color(0xFF9FB8C8)),
        'lunar' => const BottleStyle(shape: BottleShape.round,
            glass: Color(0x2EC9C3FF), rim: Color(0xFFD9D4FF), cork: Color(0xFF6C6396)),
        'rose' => const BottleStyle(shape: BottleShape.decanter,
            glass: Color(0x33FFC6DA), rim: Color(0xFFFFC6DA), cork: Color(0xFFB0577A)),
        'royal' => const BottleStyle(shape: BottleShape.carafe,
            glass: Color(0x33FFE3A3), rim: Color(0xFFD8B36B), cork: Color(0xFF7A4E2A)),
        'ember' => const BottleStyle(shape: BottleShape.flask,
            glass: Color(0x33FF9A6B), rim: Color(0xFFFF9A6B), cork: Color(0xFF6E2E1A),
            glow: Color(0x55FF7A3D)),
        'frost' => const BottleStyle(shape: BottleShape.tube,
            glass: Color(0x40E0F7FF), rim: Color(0xFFFFFFFF), cork: Color(0xFF8DB7CC),
            glow: Color(0x44BDF0FF)),
        'verdant' => const BottleStyle(shape: BottleShape.round,
            glass: Color(0x33B8F2B0), rim: Color(0xFF9EDB93), cork: Color(0xFF4F6B3A)),
        'aurora' => const BottleStyle(shape: BottleShape.decanter,
            glass: Color(0x3399FFE0), rim: Color(0xFFB4F5FF), cork: Color(0xFF5B4A8C),
            glow: Color(0x447DF9D2)),
        'celestial_sun' => const BottleStyle(shape: BottleShape.carafe,
            glass: Color(0x33FFE38A), rim: Color(0xFFFFD45C), cork: Color(0xFFB8860B),
            glow: Color(0x55FFD45C)),
        'celestial_moon' => const BottleStyle(shape: BottleShape.round,
            glass: Color(0x33E6E9FF), rim: Color(0xFFE6E9FF), cork: Color(0xFF545C8C),
            glow: Color(0x44C8CEFF)),
        'celestial_star' => const BottleStyle(shape: BottleShape.flask,
            glass: Color(0x33FFF6C2), rim: Color(0xFFFFF6C2), cork: Color(0xFF8C7A3A),
            glow: Color(0x44FFF2A0)),
        'celestial_comet' => const BottleStyle(shape: BottleShape.tube,
            glass: Color(0x33A8D8FF), rim: Color(0xFFA8D8FF), cork: Color(0xFF34557A),
            glow: Color(0x447AC0FF)),
        'celestial_nebula' => const BottleStyle(shape: BottleShape.decanter,
            glass: Color(0x33E2B5FF), rim: Color(0xFFE2B5FF), cork: Color(0xFF5E3A7A),
            glow: Color(0x44D08BFF)),
        _ => const BottleStyle(shape: BottleShape.flask,
            glass: Color(0x30FFFFFF), rim: Color(0xFFEDE4D3), cork: Color(0xFF8A5A3B)),
      };
}

/// Outline paths for a bottle inside [r] (the hitbox). The body is where the
/// liquid lives; the neck sits above it.
class BottleGeometry {
  BottleGeometry(this.r, this.shape) {
    final neckH = r.height * 0.16;
    final neckW = r.width * (shape == BottleShape.tube ? 0.86 : 0.5);
    neck = Rect.fromCenter(
      center: Offset(r.center.dx, r.top + neckH / 2),
      width: neckW,
      height: neckH,
    );
    body = Rect.fromLTRB(r.left, r.top + neckH * (shape == BottleShape.tube ? 0.4 : 1.0),
        r.right, r.bottom);
    outline = _outline();
  }

  final Rect r;
  final BottleShape shape;
  late final Rect neck;
  late final Rect body;
  late final Path outline;

  /// Liquid fills this rect from the bottom; one unit = height / capacity.
  Rect get liquidArea {
    final top = body.top + body.height * (shape == BottleShape.tube ? 0.06 : 0.12);
    return Rect.fromLTRB(body.left + 3, top, body.right - 3, body.bottom - 3);
  }

  Offset get mouth => Offset(neck.center.dx, neck.top);

  Path _outline() {
    final p = Path();
    final w = body.width;
    switch (shape) {
      case BottleShape.tube:
        p.addRRect(RRect.fromRectAndCorners(
          Rect.fromLTRB(body.left, neck.top, body.right, body.bottom),
          topLeft: const Radius.circular(4),
          topRight: const Radius.circular(4),
          bottomLeft: Radius.circular(w / 2),
          bottomRight: Radius.circular(w / 2),
        ));
      case BottleShape.round:
        p.addRect(neck);
        p.addRRect(RRect.fromRectAndRadius(body, Radius.circular(w * 0.45)));
      case BottleShape.decanter:
        p.addRect(neck);
        p.moveTo(neck.left, neck.bottom);
        p.quadraticBezierTo(body.left, body.top + body.height * 0.1,
            body.left, body.top + body.height * 0.35);
        p.lineTo(body.left, body.bottom - w * 0.3);
        p.quadraticBezierTo(body.left, body.bottom, body.left + w * 0.3, body.bottom);
        p.lineTo(body.right - w * 0.3, body.bottom);
        p.quadraticBezierTo(body.right, body.bottom, body.right, body.bottom - w * 0.3);
        p.lineTo(body.right, body.top + body.height * 0.35);
        p.quadraticBezierTo(body.right, body.top + body.height * 0.1, neck.right, neck.bottom);
        p.close();
      case BottleShape.carafe:
        p.addRect(neck);
        p.moveTo(neck.left, neck.bottom);
        p.lineTo(body.left + w * 0.06, body.top + body.height * 0.2);
        p.lineTo(body.left, body.bottom - 8);
        p.quadraticBezierTo(body.left, body.bottom, body.left + 8, body.bottom);
        p.lineTo(body.right - 8, body.bottom);
        p.quadraticBezierTo(body.right, body.bottom, body.right, body.bottom - 8);
        p.lineTo(body.right - w * 0.06, body.top + body.height * 0.2);
        p.lineTo(neck.right, neck.bottom);
        p.close();
      case BottleShape.flask:
        p.addRect(neck);
        p.addRRect(RRect.fromRectAndCorners(
          body,
          topLeft: Radius.circular(w * 0.3),
          topRight: Radius.circular(w * 0.3),
          bottomLeft: Radius.circular(w * 0.22),
          bottomRight: Radius.circular(w * 0.22),
        ));
    }
    return p;
  }
}
