import 'package:material_ui/material_ui.dart';

/// 4 büyülü dünyanın kimlikleri (1'den 4'e oyun sırasıyla).
enum WorldId {
  rainbowCastle, // 1. Dünya (Level 1-10): Pembe Gökkuşağı Şatosu - Prenses Sera
  nightPalace, // 2. Dünya (Level 11-20): Ateş Böcekli Gece Sarayı - Prenses Luna
  emeraldForest, // 3. Dünya (Level 21-30): Zümrüt Peri Ormanı Şatosu - Prenses Defne
  goldenAurora, // 4. Dünya (Level 31-40): Altın & Kristal Saray - Prenses Ayla
}

/// Her bir büyülü dünyanın görsel, işitsel ve renk paleti tanımı.
class WorldThemeData {
  const WorldThemeData({
    required this.id,
    required this.worldNumber,
    required this.name,
    required this.shortName,
    required this.subtitle,
    required this.princessName,
    required this.princessDescription,
    required this.diamondName,
    required this.backgroundAsset,
    required this.princessAsset,
    required this.diamondAsset,
    required this.musicAsset,
    required this.timeLimitSeconds,
    required this.primaryColor,
    required this.secondaryColor,
    required this.accentColor,
    required this.diamondGlowColor,
    required this.vignetteColor,
    required this.wallTopColor,
    required this.wallMidColor,
    required this.wallBottomColor,
    required this.wallHighlightColor,
    required this.wallShadowColor,
    required this.pathLightColor,
    required this.pathDarkColor,
    required this.doorPrimaryColor,
    required this.doorAccentColor,
    required this.guardColor,
    required this.trapColor,
  });

  final WorldId id;
  final int worldNumber;
  final String name;
  final String shortName;
  final String subtitle;
  final String princessName;
  final String princessDescription;
  final String diamondName;

  /// `Image.asset(...)` ile kullanılan tam asset yolları.
  final String backgroundAsset;
  final String princessAsset;
  final String diamondAsset;

  /// `audioplayers` `AssetSource(...)` için `assets/` öneksiz yol.
  final String musicAsset;

  final int timeLimitSeconds;

  final Color primaryColor;
  final Color secondaryColor;
  final Color accentColor;
  final Color diamondGlowColor;
  final Color vignetteColor;

  final Color wallTopColor;
  final Color wallMidColor;
  final Color wallBottomColor;
  final Color wallHighlightColor;
  final Color wallShadowColor;

  final Color pathLightColor;
  final Color pathDarkColor;

  final Color doorPrimaryColor;
  final Color doorAccentColor;

  final Color guardColor;
  final Color trapColor;

  int get startLevel => (worldNumber - 1) * 10 + 1;
  int get endLevel => worldNumber * 10;
}
