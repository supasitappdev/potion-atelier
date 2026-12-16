import 'dart:ui' as ui;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/level.dart';

/// Paths to the painted art in assets/images (made by tool/art/prepare_art.py).
class Art {
  static const _root = 'assets/images';

  static const logo = '$_root/branding/logo_potion_atelier.webp';

  static String background(String name) => '$_root/backgrounds/bg_$name.webp';
  static String gameplay(String themeId) => background('gameplay_$themeId');
  static const home = '$_root/backgrounds/bg_home.webp';
  static const shop = '$_root/backgrounds/bg_shop.webp';
  static const daily = '$_root/backgrounds/bg_daily_ritual.webp';
  static const grimoireBook = '$_root/backgrounds/bg_grimoire_book.webp';

  static String map(Chapter c) =>
      '$_root/map/map_${switch (c) {
        Chapter.awakening => 'chapter1_awakening',
        Chapter.forest => 'chapter2_forest',
        Chapter.moonlit => 'chapter3_moonlit',
        Chapter.crystal => 'chapter4_crystal',
        Chapter.celestial => 'chapter5_celestial',
      }}.webp';

  static String mascot(String mood) => '$_root/mascot/cat_$mood.webp';
  static String potion(String id) => '$_root/potions/potion_$id.webp';
  static String item(String name) => '$_root/items/$name.webp';
  static String icon(String name) => '$_root/icons/icon_$name.webp';

  /// Offer art by store product id; null when the product has no picture.
  static String? offer(String sku) => switch (sku) {
    'starter_pack' => '$_root/shop/offer_starter_pack.webp',
    'remove_ads' => '$_root/shop/offer_remove_ads.webp',
    'no_ads_bundle' => '$_root/shop/offer_peaceful_bundle.webp',
    'gold_1500' => '$_root/shop/offer_gold_1500.webp',
    'celestial_set' => '$_root/shop/offer_celestial_set.webp',
    _ => null,
  };

  static const coin = '$_root/items/coin_gold.webp';
}

/// Decoded sprites for CustomPainters (Image widgets use the normal cache).
class SpriteCache {
  SpriteCache._();

  static final _images = <String, ui.Image>{};
  static final _pending = <String, Future<ui.Image?>>{};

  static ui.Image? peek(String asset) => _images[asset];

  static Future<ui.Image?> load(String asset) {
    final have = _images[asset];
    if (have != null) return Future.value(have);
    return _pending[asset] ??= () async {
      try {
        final data = await rootBundle.load(asset);
        final codec = await ui.instantiateImageCodec(data.buffer.asUint8List());
        final frame = await codec.getNextFrame();
        return _images[asset] = frame.image;
      } catch (_) {
        return null; // Painters fall back to a drawn outline.
      } finally {
        _pending.remove(asset);
      }
    }();
  }
}

/// A painted icon/item at a fixed size, with semantics left to the caller.
class ArtImage extends StatelessWidget {
  const ArtImage(
    this.asset, {
    super.key,
    this.size,
    this.width,
    this.height,
    this.fit,
    this.color,
    this.colorBlendMode,
    this.decodeWidth,
  });

  final String asset;
  final double? size;
  final double? width;
  final double? height;
  final BoxFit? fit;
  final Color? color;
  final BlendMode? colorBlendMode;

  /// Decode at this pixel width instead of full size (for thumbnails of
  /// large paintings, so they don't hold a 1080 x 1920 bitmap each).
  final int? decodeWidth;

  @override
  Widget build(BuildContext context) => Image.asset(
    asset,
    width: width ?? size,
    height: height ?? size,
    fit: fit ?? BoxFit.contain,
    color: color,
    colorBlendMode: colorBlendMode,
    cacheWidth: decodeWidth,
    filterQuality: FilterQuality.medium,
    excludeFromSemantics: true,
    gaplessPlayback: true,
    errorBuilder: (_, _, _) =>
        SizedBox(width: width ?? size, height: height ?? size),
  );
}
