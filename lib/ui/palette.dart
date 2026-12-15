import 'package:material_ui/material_ui.dart';

/// Brand palette from the GDD art section.
class AppColors {
  static const forest = Color(0xFF192B29);
  static const mystic = Color(0xFF30243E);
  static const wood = Color(0xFF79563E);
  static const gold = Color(0xFFD8B36B);
  static const parchment = Color(0xFFF2E5CB);
  static const ink = Color(0xFF2A1F17);
}

/// Shapes drawn on each liquid so the puzzle never relies on color alone.
enum LiquidSymbol { circle, triangle, star, diamond, square, drop, moon, heart, plus, ring }

class LiquidStyle {
  const LiquidStyle(this.name, this.color, this.symbol);
  final String name;
  final Color color;
  final LiquidSymbol symbol;
}

/// The 10 potion liquids, picked for contrast against each other and the
/// dark backgrounds. Index = color id in level data.
class LiquidColors {
  static const all = <LiquidStyle>[
    LiquidStyle('Ruby', Color(0xFFE5484D), LiquidSymbol.circle),
    LiquidStyle('Amber', Color(0xFFF2994A), LiquidSymbol.triangle),
    LiquidStyle('Sunbeam', Color(0xFFF5D547), LiquidSymbol.star),
    LiquidStyle('Fern', Color(0xFF4CB963), LiquidSymbol.diamond),
    LiquidStyle('Lagoon', Color(0xFF2BC4C9), LiquidSymbol.square),
    LiquidStyle('Sapphire', Color(0xFF3A6FF7), LiquidSymbol.drop),
    LiquidStyle('Amethyst', Color(0xFF9B59D0), LiquidSymbol.moon),
    LiquidStyle('Rosewater', Color(0xFFF27BB6), LiquidSymbol.heart),
    LiquidStyle('Umber', Color(0xFF8B5A3C), LiquidSymbol.plus),
    LiquidStyle('Pearl', Color(0xFFE9ECF2), LiquidSymbol.ring),
  ];

  static LiquidStyle of(int id) => all[id % all.length];
}
