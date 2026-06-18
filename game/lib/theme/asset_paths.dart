abstract final class ZAssets {
  static const _g = 'assets/gameplay';
  static const _b = 'assets/brand';

  // Brand
  static const gameName = '$_b/game_name.png';
  static const icon = '$_b/icon.png';
  static const loadingScreenPortrait =
      'assets/additional_assets_webp/Vertical_Loading_Screen.webp';
  static const loadingScreenLandscape =
      'assets/additional_assets_webp/Horizontal_Loading_Screen.webp';

  // Gray-flow (shell) backdrops — orientation aware.
  static const _aw = 'assets/additional_assets_webp';
  static const shellBootPortrait = '$_aw/Vertical_Loading_Screen.webp';
  static const shellBootLandscape = '$_aw/Horizontal_Loading_Screen.webp';
  static const shellPushPortrait = '$_aw/Vertical_Notifications_Screen.webp';
  static const shellPushLandscape = '$_aw/Horizontal_Notifications_Screen.webp';
  static const shellOfflinePortrait = '$_aw/Vertical_NoWifi_Screen.webp';
  static const shellOfflineLandscape = '$_aw/Horizontal_NoWifi_Screen.webp';

  // Background
  static const arenaZeus = '$_g/arena_zeus.png';

  // Hero
  static const zeusHero = '$_g/zeus_hero.webp';

  // Bolt frames (decorative / obstacle)
  static const boltFrame1 = '$_g/bolt_frame1.webp';
  static const boltFrame2 = '$_g/bolt_frame2.webp';
  static const boltFrame3 = '$_g/bolt_frame3.webp';

  // Boulders (obstacles)
  static const boulderA = '$_g/boulder_a.webp';
  static const boulderB = '$_g/boulder_b.webp';
  static const boulderC = '$_g/boulder_c.webp';
  static const boulderD = '$_g/boulder_d.webp';

  // Grid tiles
  static const gridMarble = '$_g/br_grid_tile_marble.webp';
  static const gridForbidden = '$_g/br_grid_tile_forbidden.webp';

  // Start / end
  static const stormCloud = '$_g/br_storm_cloud_start.webp';
  static const altarEmpty = '$_g/br_altar_empty.webp';
  static const altarCharged = '$_g/br_altar_charged.webp';

  // Reflectors
  static const reflectorSlash = '$_g/br_reflector_shield_slash.webp';
  static const reflectorBackslash = '$_g/br_reflector_shield_backslash.webp';

  // Lightning segments
  static const lightningH = '$_g/br_lightning_horizontal.webp';
  static const lightningV = '$_g/br_lightning_vertical.webp';
  static const lightningCorner = '$_g/br_lightning_corner.webp';

  // Result seals
  static const sealVictory = '$_g/br_seal_victory.webp';
  static const sealFailed = '$_g/br_seal_failed.webp';

  static const List<String> allGameplay = [
    arenaZeus, zeusHero,
    boltFrame1, boltFrame2, boltFrame3,
    boulderA, boulderB, boulderC, boulderD,
    gridMarble, gridForbidden,
    stormCloud, altarEmpty, altarCharged,
    reflectorSlash, reflectorBackslash,
    lightningH, lightningV, lightningCorner,
    sealVictory, sealFailed,
  ];
}
