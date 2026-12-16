/// Static game content: skins, themes, potions (the Grimoire) and IAP SKUs.
library;

enum Rarity { common, rare, epic, legendary }

class SkinDef {
  const SkinDef({
    required this.id,
    required this.name,
    required this.price,
    this.limited = false,
    this.iapSku,
  });

  final String id;
  final String name;

  /// Gold price; 0 means free / owned from the start.
  final int price;

  /// Limited skins rotate through the shop weekly (a late-game Gold sink).
  final bool limited;

  /// When set, the skin is only sold through this IAP bundle.
  final String? iapSku;
}

class ThemeDef {
  const ThemeDef({required this.id, required this.name, required this.price});
  final String id;
  final String name;
  final int price;
}

/// How a potion recipe is unlocked. Milestones are fixed (no gacha).
enum UnlockKind { levelsCleared, dailiesCompleted, skinsOwned }

class PotionDef {
  const PotionDef({
    required this.id,
    required this.name,
    required this.rarity,
    required this.lore,
    required this.kind,
    required this.target,
  });

  final String id;
  final String name;
  final Rarity rarity;
  final String lore;
  final UnlockKind kind;
  final int target;
}

enum SkuType { consumable, nonConsumable }

class SkuDef {
  const SkuDef({
    required this.id,
    required this.type,
    required this.title,
    required this.description,
    required this.fallbackPriceUsd,
    this.gold = 0,
    this.hints = 0,
    this.extraBottles = 0,
    this.removesAds = false,
    this.skinIds = const [],
    this.themeIds = const [],
    this.enabled = true,
  });

  final String id;
  final SkuType type;
  final String title;
  final String description;

  /// Only for docs and the debug store. The UI always shows the price string
  /// returned by Google Play / App Store.
  final double fallbackPriceUsd;
  final int gold;
  final int hints;
  final int extraBottles;
  final bool removesAds;
  final List<String> skinIds;
  final List<String> themeIds;

  /// P2 SKUs are defined but hidden until their content ships.
  final bool enabled;
}

class Catalog {
  Catalog._();

  static const skins = <SkinDef>[
    SkinDef(id: 'classic', name: 'Classic Flask', price: 0),
    SkinDef(id: 'crystal', name: 'Crystal Vial', price: 600),
    SkinDef(id: 'lunar', name: 'Lunar Phial', price: 600),
    SkinDef(id: 'rose', name: 'Rose Decanter', price: 1500),
    SkinDef(id: 'royal', name: 'Royal Carafe', price: 1500),
    // Weekly rotating limited skins (Gold sink for late-game players).
    SkinDef(id: 'ember', name: 'Ember Flask', price: 2000, limited: true),
    SkinDef(id: 'frost', name: 'Frost Flask', price: 2000, limited: true),
    SkinDef(id: 'verdant', name: 'Verdant Flask', price: 2000, limited: true),
    SkinDef(id: 'aurora', name: 'Aurora Flask', price: 2500, limited: true),
    // Celestial set: IAP only.
    SkinDef(id: 'celestial_sun', name: 'Sun Flask', price: 0, iapSku: 'celestial_set'),
    SkinDef(id: 'celestial_moon', name: 'Moon Flask', price: 0, iapSku: 'celestial_set'),
    SkinDef(id: 'celestial_star', name: 'Star Flask', price: 0, iapSku: 'celestial_set'),
    SkinDef(id: 'celestial_comet', name: 'Comet Flask', price: 0, iapSku: 'celestial_set'),
    SkinDef(id: 'celestial_nebula', name: 'Nebula Flask', price: 0, iapSku: 'celestial_set'),
  ];

  static const themes = <ThemeDef>[
    ThemeDef(id: 'atelier', name: 'Classic Atelier', price: 0),
    ThemeDef(id: 'forest', name: 'Enchanted Forest', price: 3000),
    ThemeDef(id: 'moonlit', name: 'Moonlit Garden', price: 3000),
  ];

  static const potions = <PotionDef>[
    PotionDef(id: 'rose_whisper', name: 'Rose Whisper', rarity: Rarity.common,
        lore: 'A blush-pink tonic that smells of the first garden morning.',
        kind: UnlockKind.levelsCleared, target: 1),
    PotionDef(id: 'forest_dew', name: 'Forest Dew', rarity: Rarity.common,
        lore: 'Collected from fern tips before sunrise. Cool and calming.',
        kind: UnlockKind.levelsCleared, target: 5),
    PotionDef(id: 'ember_tea', name: 'Ember Tea', rarity: Rarity.common,
        lore: 'Warms cold hands and quiets restless thoughts.',
        kind: UnlockKind.levelsCleared, target: 10),
    PotionDef(id: 'mint_mist', name: 'Mint Mist', rarity: Rarity.common,
        lore: 'A breath of green air, bottled for rainy days.',
        kind: UnlockKind.levelsCleared, target: 15),
    PotionDef(id: 'honey_glow', name: 'Honey Glow', rarity: Rarity.common,
        lore: 'Golden and slow, it glows faintly in the dark.',
        kind: UnlockKind.levelsCleared, target: 20),
    PotionDef(id: 'mossheart', name: 'Mossheart Draught', rarity: Rarity.common,
        lore: 'The old atelier keeper drank this to remember the forest paths.',
        kind: UnlockKind.levelsCleared, target: 30),
    PotionDef(id: 'willow_wish', name: 'Willow Wish', rarity: Rarity.common,
        lore: 'Whisper a wish into the bottle, then cork it tight.',
        kind: UnlockKind.levelsCleared, target: 45),
    PotionDef(id: 'moonlight_elixir', name: 'Moonlight Elixir', rarity: Rarity.rare,
        lore: 'Brewed only under a full moon. It shimmers silver when shaken.',
        kind: UnlockKind.levelsCleared, target: 60),
    PotionDef(id: 'night_bloom', name: 'Night Bloom', rarity: Rarity.rare,
        lore: 'Made from petals that open once a year, at midnight.',
        kind: UnlockKind.levelsCleared, target: 80),
    PotionDef(id: 'phoenix_ember', name: 'Phoenix Ember', rarity: Rarity.rare,
        lore: 'A single spark from a phoenix feather, still warm.',
        kind: UnlockKind.levelsCleared, target: 100),
    PotionDef(id: 'tidecaller', name: 'Tidecaller Brine', rarity: Rarity.rare,
        lore: 'Hold it to your ear and you will hear the sea.',
        kind: UnlockKind.levelsCleared, target: 120),
    PotionDef(id: 'crystal_tonic', name: 'Crystal Tonic', rarity: Rarity.rare,
        lore: 'Clear as cavern ice, it rings like a bell when poured.',
        kind: UnlockKind.levelsCleared, target: 150),
    PotionDef(id: 'stardust_dream', name: 'Stardust Dream', rarity: Rarity.epic,
        lore: 'Sleep with it by your pillow for dreams of falling stars.',
        kind: UnlockKind.levelsCleared, target: 200),
    PotionDef(id: 'aurora_veil', name: 'Aurora Veil', rarity: Rarity.epic,
        lore: 'The northern lights, folded and poured into glass.',
        kind: UnlockKind.levelsCleared, target: 250),
    PotionDef(id: 'eternal_sun', name: 'Eternal Sun', rarity: Rarity.legendary,
        lore: 'The final recipe of the Grimoire. It never grows cold.',
        kind: UnlockKind.levelsCleared, target: 300),
    PotionDef(id: 'dawn_ritual', name: 'Dawn Ritual', rarity: Rarity.common,
        lore: 'Brewed by those who return to the atelier each morning.',
        kind: UnlockKind.dailiesCompleted, target: 1),
    PotionDef(id: 'seven_suns', name: 'Seven Suns Cordial', rarity: Rarity.rare,
        lore: 'Seven mornings of patience, distilled.',
        kind: UnlockKind.dailiesCompleted, target: 7),
    PotionDef(id: 'lunar_cycle', name: 'Lunar Cycle', rarity: Rarity.epic,
        lore: 'A full turn of the moon, sealed in one small bottle.',
        kind: UnlockKind.dailiesCompleted, target: 30),
    PotionDef(id: 'glassblowers_gift', name: "Glassblower's Gift", rarity: Rarity.rare,
        lore: 'A thank-you from the glassblower for caring for the flasks.',
        kind: UnlockKind.skinsOwned, target: 3),
    PotionDef(id: 'gilded_reserve', name: 'Gilded Reserve', rarity: Rarity.epic,
        lore: 'Only a true collector keeps a shelf this full.',
        kind: UnlockKind.skinsOwned, target: 6),
  ];

  static const skus = <SkuDef>[
    SkuDef(
      id: 'starter_pack',
      type: SkuType.nonConsumable,
      title: 'Starter Pack',
      description: '500 Gold + 3 Hints + 3 Extra Bottles. One per player.',
      fallbackPriceUsd: 0.99,
      gold: 500,
      hints: 3,
      extraBottles: 3,
    ),
    SkuDef(
      id: 'remove_ads',
      type: SkuType.nonConsumable,
      title: 'Remove Ads',
      description: 'No more interstitial ads, forever. Optional reward videos stay.',
      fallbackPriceUsd: 3.99,
      removesAds: true,
    ),
    SkuDef(
      id: 'no_ads_bundle',
      type: SkuType.nonConsumable,
      title: 'Peaceful Atelier Bundle',
      description: 'Remove Ads + 1,000 Gold + 5 Hints + 5 Extra Bottles.',
      fallbackPriceUsd: 5.99,
      removesAds: true,
      gold: 1000,
      hints: 5,
      extraBottles: 5,
    ),
    SkuDef(
      id: 'gold_1500',
      type: SkuType.consumable,
      title: '1,500 Gold',
      description: 'A pouch of 1,500 Gold.',
      fallbackPriceUsd: 2.99,
      gold: 1500,
    ),
    SkuDef(
      id: 'celestial_set',
      type: SkuType.nonConsumable,
      title: 'Celestial Flask Set',
      description: 'Five celestial bottle skins.',
      fallbackPriceUsd: 2.99,
      skinIds: [
        'celestial_sun',
        'celestial_moon',
        'celestial_star',
        'celestial_comet',
        'celestial_nebula',
      ],
    ),
    SkuDef(
      id: 'atelier_theme',
      type: SkuType.nonConsumable,
      title: 'Premium Atelier Theme',
      description: 'P2: premium atelier theme.',
      fallbackPriceUsd: 4.99,
      enabled: false,
    ),
    SkuDef(
      id: 'master_bundle',
      type: SkuType.nonConsumable,
      title: 'Master Bundle',
      description: 'P2: Remove Ads + skins + theme + Gold.',
      fallbackPriceUsd: 7.99,
      removesAds: true,
      enabled: false,
    ),
  ];

  static SkuDef? sku(String id) {
    for (final s in skus) {
      if (s.id == id) return s;
    }
    return null;
  }

  static SkinDef? skin(String id) {
    for (final s in skins) {
      if (s.id == id) return s;
    }
    return null;
  }

  static ThemeDef? theme(String id) {
    for (final t in themes) {
      if (t.id == id) return t;
    }
    return null;
  }

  static List<SkinDef> get limitedSkins => skins.where((s) => s.limited).toList();

  /// The limited skin on sale this UTC week. Same for every player.
  static SkinDef featuredLimitedSkin(DateTime nowUtc) {
    final days = nowUtc.toUtc().difference(DateTime.utc(2026, 1, 5)).inDays;
    final week = (days / 7).floor();
    final list = limitedSkins;
    return list[((week % list.length) + list.length) % list.length];
  }
}
