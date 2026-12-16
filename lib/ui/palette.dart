import 'package:material_ui/material_ui.dart';

/// "Magic & Cozy" palette from the redesign mockup (design_tokens.json).
/// The older names stay as aliases so every screen picks up the new look.
class AppColors {
  static const nightPurple = Color(0xFF3B2567);
  static const deepIndigo = Color(0xFF1F1B3B);
  static const gold = Color(0xFFF6C765);
  static const goldDeep = Color(0xFFD89A35);
  static const cream = Color(0xFFF9EBD3);
  static const rose = Color(0xFFE97BA3);
  static const mint = Color(0xFF7ED6B0);
  static const sky = Color(0xFF7DB7FF);
  static const lavender = Color(0xFFB390FF);

  /// Panels, sheets and dialogs.
  static const panel = Color(0xFF2C1F4F);

  /// Dark outline / text on gold and cream.
  static const ink = Color(0xFF2A1A3F);

  // Aliases used across the screens.
  static const forest = deepIndigo;
  static const mystic = panel;
  static const wood = Color(0xFF5A3A8C);
  static const parchment = cream;
}

/// Shapes drawn on each liquid so the puzzle never relies on color alone.
enum LiquidSymbol {
  circle,
  triangle,
  star,
  diamond,
  square,
  drop,
  moon,
  heart,
  plus,
  ring,
}

class LiquidStyle {
  const LiquidStyle(this.name, this.color, this.symbol);
  final String name;
  final Color color;
  final LiquidSymbol symbol;
}

/// The 10 potion liquids, picked for contrast against each other and the
/// dark backgrounds. Index = color id in level data.
class LiquidColors {
  // "Jewel Glow" palette (Off's palette A, 2026-12-16).
  static const all = <LiquidStyle>[
    LiquidStyle('Ruby', Color(0xFFE93651), LiquidSymbol.circle),
    LiquidStyle('Amber', Color(0xFFFF852B), LiquidSymbol.triangle),
    LiquidStyle('Sunbeam', Color(0xFFFFDA36), LiquidSymbol.star),
    LiquidStyle('Emerald', Color(0xFF12B875), LiquidSymbol.diamond),
    LiquidStyle('Turquoise', Color(0xFF3BE3EB), LiquidSymbol.square),
    LiquidStyle('Sapphire', Color(0xFF3375EF), LiquidSymbol.drop),
    LiquidStyle('Amethyst', Color(0xFF9649E8), LiquidSymbol.moon),
    LiquidStyle('Rose', Color(0xFFF455C1), LiquidSymbol.heart),
    LiquidStyle('Lime', Color(0xFFA6E637), LiquidSymbol.plus),
    LiquidStyle('Pearl', Color(0xFFFFF4E1), LiquidSymbol.ring),
  ];

  static LiquidStyle of(int id) => all[id % all.length];
}
