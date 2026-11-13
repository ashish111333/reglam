/// Local imagery used by the Home screen cards, kept in one replaceable map.
class HomeCardAssets {
  HomeCardAssets._();

  static const logo = 'assets/images/reglam_logo.png';
  static const heroCosmetics = 'assets/images/banner_cosmetics.png';
  static const scanLookPortrait = 'assets/looks/model_selfie.png';
  static const productCheckImage = 'assets/images/banner_cosmetics.png';
  static const myGlamsPreview1 = 'assets/looks/clean_girl.png';
  static const myGlamsPreview2 = 'assets/looks/soft_glam.png';
  static const myGlamsPreview3 = 'assets/looks/doll_makeup.png';

  /// Supply `assets/images/fix_makeup_image.png` to replace the native art.
  static const String? fixMakeupImage = null;

  /// Supply `assets/images/color_palette_image.png` to replace the swatches.
  static const String? colorPaletteImage = null;

  static const precache = <String>[
    logo,
    heroCosmetics,
    scanLookPortrait,
    productCheckImage,
    myGlamsPreview1,
    myGlamsPreview2,
    myGlamsPreview3,
  ];
}
