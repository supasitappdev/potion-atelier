import 'package:material_ui/material_ui.dart';

import '../art/bottle_outlines.g.dart';

/// Visual-only bottle skin. Skins never change capacity or the tap hitbox.
/// The glass itself is a painted sprite (assets/images/bottles/ingame); the
/// colors here only tint the glow and the fallback outline.
class BottleStyle {
  const BottleStyle({required this.skinId, required this.rim, this.glow});

  final String skinId;
  final Color rim;
  final Color? glow;

  String get spriteAsset => 'assets/images/bottles/ingame/bottle_$skinId.webp';
  String get shopAsset =>
      'assets/images/bottles/shop/bottle_${skinId}_shop.webp';

  static BottleStyle of(String skinId) => switch (skinId) {
    'crystal' => const BottleStyle(skinId: 'crystal', rim: Color(0xFFBFE9FF)),
    'lunar' => const BottleStyle(skinId: 'lunar', rim: Color(0xFFD9D4FF)),
    'rose' => const BottleStyle(skinId: 'rose', rim: Color(0xFFFFC6DA)),
    'royal' => const BottleStyle(skinId: 'royal', rim: Color(0xFFF6C765)),
    'ember' => const BottleStyle(
      skinId: 'ember',
      rim: Color(0xFFFF9A6B),
      glow: Color(0x55FF7A3D),
    ),
    'frost' => const BottleStyle(
      skinId: 'frost',
      rim: Color(0xFFFFFFFF),
      glow: Color(0x44BDF0FF),
    ),
    'verdant' => const BottleStyle(skinId: 'verdant', rim: Color(0xFF9EDB93)),
    'aurora' => const BottleStyle(
      skinId: 'aurora',
      rim: Color(0xFFB4F5FF),
      glow: Color(0x447DF9D2),
    ),
    'celestial_sun' => const BottleStyle(
      skinId: 'celestial_sun',
      rim: Color(0xFFFFD45C),
      glow: Color(0x55FFD45C),
    ),
    'celestial_moon' => const BottleStyle(
      skinId: 'celestial_moon',
      rim: Color(0xFFE6E9FF),
      glow: Color(0x44C8CEFF),
    ),
    'celestial_star' => const BottleStyle(
      skinId: 'celestial_star',
      rim: Color(0xFFFFF6C2),
      glow: Color(0x44FFF2A0),
    ),
    'celestial_comet' => const BottleStyle(
      skinId: 'celestial_comet',
      rim: Color(0xFFA8D8FF),
      glow: Color(0x447AC0FF),
    ),
    'celestial_nebula' => const BottleStyle(
      skinId: 'celestial_nebula',
      rim: Color(0xFFE2B5FF),
      glow: Color(0x44D08BFF),
    ),
    _ => const BottleStyle(skinId: 'classic', rim: Color(0xFFEDE4D3)),
  };
}

/// Sprite layout from the art spec (tech pack bottle_spec.json), in pixels on
/// the 400 x 1160 sprite. Every skin shares the hitbox; tubes have a shorter
/// neck so their liquid starts higher.
class BottleSpec {
  static const width = 400.0;
  static const height = 1160.0;
  static const corkBottom = 100.0;
  static const mouthY = 100.0;
  static const tubes = {'crystal', 'frost', 'celestial_comet'};

  static double liquidTop(String skinId) =>
      tubes.contains(skinId) ? 227.5 : 376.8;
  static double neckBottom(String skinId) => tubes.contains(skinId) ? 168 : 270;
  static double neckWidth(String skinId) => tubes.contains(skinId) ? 344 : 200;

  /// Band of the body with straight glass sides. Bottles with 5 or 6 layers
  /// stretch only this band, so the cork, neck, shoulder and base keep their
  /// painted shape and each layer stays thick enough to read.
  static const stretchTop = 560.0;
  static const stretchBottom = 960.0;

  /// Sprite pixels added to the stretch band for [capacity] layers.
  static double extraFor(int capacity) =>
      capacity <= 4 ? 0 : (capacity - 4) * 165.0;

  /// Height of the stretched sprite, in sprite pixels.
  static double heightFor(int capacity) => height + extraFor(capacity);

  /// Width : height of the hitbox for [capacity] layers (1 : 2.9 at 4).
  static double aspectFor(int capacity) => heightFor(capacity) / width;

  /// Maps a y on the original sprite to the stretched sprite.
  static double stretchY(double y, int capacity) {
    final extra = extraFor(capacity);
    if (extra == 0 || y <= stretchTop) return y;
    if (y >= stretchBottom) return y + extra;
    final band = stretchBottom - stretchTop;
    return stretchTop + (y - stretchTop) * (band + extra) / band;
  }
}

/// Geometry of one bottle placed in [r] (the hitbox: 1 : 2.9 at 4 layers,
/// taller for 5 and 6, see [BottleSpec.aspectFor]).
class BottleGeometry {
  BottleGeometry(this.r, this.skinId, [this.capacity = 4]) {
    final sx = r.width / BottleSpec.width;
    final sy = r.height / BottleSpec.heightFor(capacity);
    Offset at(double x, double y) => Offset(
      r.left + x * sx,
      r.top + BottleSpec.stretchY(y, capacity) * sy,
    );
    final nw = BottleSpec.neckWidth(skinId);
    neck = Rect.fromPoints(
      at(200 - nw / 2, BottleSpec.mouthY),
      at(200 + nw / 2, BottleSpec.neckBottom(skinId)),
    );
    body = Rect.fromPoints(at(0, BottleSpec.neckBottom(skinId)), at(400, 1160));
    liquidArea = Rect.fromPoints(
      at(8, BottleSpec.liquidTop(skinId)),
      at(392, 1152),
    );
    mouth = at(200, BottleSpec.mouthY);
    final pts = bottleLiquidClip[skinId] ?? bottleLiquidClip['classic']!;
    outline = Path()
      ..addPolygon([
        for (final (x, y) in pts) at(x * BottleSpec.width, y * BottleSpec.height),
      ], true);
  }

  final Rect r;
  final String skinId;
  final int capacity;
  late final Rect neck;
  late final Rect body;

  /// Liquid fills this rect from the bottom; one unit = height / capacity.
  late final Rect liquidArea;

  /// Neck opening; the pour stream starts here.
  late final Offset mouth;

  /// Inside of the glass, traced from the sprite. Liquid is clipped to it.
  late final Path outline;

  /// Mouth position relative to the bottle center (the pour pivot).
  static Offset mouthFromCenter(Size s, [int capacity = 4]) {
    final h = BottleSpec.heightFor(capacity);
    return Offset(0, -(h / 2 - BottleSpec.mouthY) / h * s.height);
  }
}
