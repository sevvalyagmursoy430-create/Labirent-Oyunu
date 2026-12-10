import 'package:material_ui/material_ui.dart';

import '../models/world_theme_data.dart';

/// 4 büyülü dünyanın renk paletleri, asset bağlantıları ve genel uygulama teması.
class AppThemes {
  AppThemes._();

  static const List<WorldThemeData> worlds = [
    // 1. DÜNYA (Level 1-10): Bulutlar Üstü Gökkuşağı Şatosu — Prenses Sera
    WorldThemeData(
      id: WorldId.rainbowCastle,
      worldNumber: 1,
      name: 'Bulutlar Üstü Gökkuşağı Şatosu',
      shortName: 'Gökkuşağı Şatosu',
      subtitle: 'Pembe bulutlar, yıldız tozları ve gökkuşağı köprüleri',
      princessName: 'Prenses Sera',
      princessDescription: 'Pembe parıltılı elbiseli, altın saçlı gökyüzü prensesi',
      diamondName: 'Parlak Pembe Elmas',
      backgroundAsset: 'assets/dunyalar/pembe_dunya.jpeg',
      princessAsset: 'assets/dunyalar/pembe_dunya_prensesi.jpeg',
      diamondAsset: 'assets/dunyalar/pembe_dunya_elmasi.jpeg',
      musicAsset: 'sesler/pembe_dunya_ses.aac',
      timeLimitSeconds: 45,
      primaryColor: Color(0xFFE95C9E),
      secondaryColor: Color(0xFF9C6ADE),
      accentColor: Color(0xFFFFD873),
      diamondGlowColor: Color(0xFFFF6EC7),
      vignetteColor: Color(0xFF3E1849),
      wallTopColor: Color(0xFFF6A5C9),
      wallMidColor: Color(0xFFC8699E),
      wallBottomColor: Color(0xFF7A3264),
      wallHighlightColor: Color(0xFFFFE4F2),
      wallShadowColor: Color(0xFF3A1032),
      pathLightColor: Color(0x55FFF0F7),
      pathDarkColor: Color(0x44C895D4),
      doorPrimaryColor: Color(0xFFD85B9A),
      doorAccentColor: Color(0xFFFFDF8E),
      guardColor: Color(0xFF6B1D5C),
      trapColor: Color(0xFFFF3E7F),
    ),

    // 2. DÜNYA (Level 11-20): Ateş Böcekli Gece Sarayı — Prenses Luna
    WorldThemeData(
      id: WorldId.nightPalace,
      worldNumber: 2,
      name: 'Ateş Böcekli Gece Sarayı',
      shortName: 'Gece Sarayı',
      subtitle: 'Hilal ışığı, altın ateş böcekleri ve kadife yıldız bahçesi',
      princessName: 'Prenses Luna',
      princessDescription: 'Yıldız desenli lacivert elbiseli gece sarayı prensesi',
      diamondName: 'Safir Mavisi Elmas',
      backgroundAsset: 'assets/dunyalar/mavi_dunya.jpeg',
      princessAsset: 'assets/dunyalar/mavi_dunya_prensesi.jpeg',
      diamondAsset: 'assets/dunyalar/mavi_dunya_elmasi.jpeg',
      musicAsset: 'sesler/mavi_dunya_ses.aac',
      timeLimitSeconds: 65,
      primaryColor: Color(0xFF3D6CE6),
      secondaryColor: Color(0xFF7B4DFF),
      accentColor: Color(0xFFFFD166),
      diamondGlowColor: Color(0xFF6BA6FF),
      vignetteColor: Color(0xFF0A1436),
      wallTopColor: Color(0xFF5678C4),
      wallMidColor: Color(0xFF283E7D),
      wallBottomColor: Color(0xFF121D45),
      wallHighlightColor: Color(0xFFA9C8FF),
      wallShadowColor: Color(0xFF060A1E),
      pathLightColor: Color(0x44365296),
      pathDarkColor: Color(0x5517244E),
      doorPrimaryColor: Color(0xFF2B4B9E),
      doorAccentColor: Color(0xFFFFD86B),
      guardColor: Color(0xFF3B1A78),
      trapColor: Color(0xFF9C5BFF),
    ),

    // 3. DÜNYA (Level 21-30): Zümrüt Peri Ormanı Şatosu — Prenses Defne
    WorldThemeData(
      id: WorldId.emeraldForest,
      worldNumber: 3,
      name: 'Zümrüt Peri Ormanı Şatosu',
      shortName: 'Zümrüt Orman',
      subtitle: 'Şarkı söyleyen şelaleler, ışıklı periler ve dev zümrüt ağaçlar',
      princessName: 'Prenses Defne',
      princessDescription: 'Çiçek işlemeli zümrüt yeşili elbiseli doğa prensesi',
      diamondName: 'Zümrüt Yeşili Elmas',
      backgroundAsset: 'assets/dunyalar/yesil_dunya.jpeg',
      princessAsset: 'assets/dunyalar/yesil_dunya_prensesi.jpeg',
      diamondAsset: 'assets/dunyalar/yesil_dunya_elmasi.jpeg',
      musicAsset: 'sesler/yesil_dunya_ses.aac',
      timeLimitSeconds: 85,
      primaryColor: Color(0xFF23A96A),
      secondaryColor: Color(0xFF14746F),
      accentColor: Color(0xFFF6E07B),
      diamondGlowColor: Color(0xFF3EF29B),
      vignetteColor: Color(0xFF0B2E1E),
      wallTopColor: Color(0xFF54B97A),
      wallMidColor: Color(0xFF246F48),
      wallBottomColor: Color(0xFF123C27),
      wallHighlightColor: Color(0xFFBDF7CA),
      wallShadowColor: Color(0xFF081F14),
      pathLightColor: Color(0x4846996A),
      pathDarkColor: Color(0x521B4930),
      doorPrimaryColor: Color(0xFF1E7E4E),
      doorAccentColor: Color(0xFFFFE184),
      guardColor: Color(0xFF422238),
      trapColor: Color(0xFFE84855),
    ),

    // 4. DÜNYA (Level 31-40): Altın ve Kristal Kuzey Işıkları Sarayı — Prenses Ayla
    WorldThemeData(
      id: WorldId.goldenAurora,
      worldNumber: 4,
      name: 'Altın ve Kristal Kuzey Işıkları Sarayı',
      shortName: 'Altın Kristal Saray',
      subtitle: 'Kuzey ışıklarının dansı, kristal köprüler ve efsanevi final',
      princessName: 'Prenses Ayla',
      princessDescription: 'Işıltılı altın elbiseli dört diyarın final prensesi',
      diamondName: 'Altın Sarısı Kristal Elmas',
      backgroundAsset: 'assets/dunyalar/altinsarisi_dunya.jpeg',
      princessAsset: 'assets/dunyalar/altinsarisi_dunya_prensesi.jpeg',
      diamondAsset: 'assets/dunyalar/altinsarisi_dunya_elmasi.jpeg',
      musicAsset: 'sesler/altinsari_dunya_ses.mp4',
      timeLimitSeconds: 110,
      primaryColor: Color(0xFFE0A42B),
      secondaryColor: Color(0xFF9F5CEB),
      accentColor: Color(0xFF6EF5C8),
      diamondGlowColor: Color(0xFFFFCF4D),
      vignetteColor: Color(0xFF2A180D),
      wallTopColor: Color(0xFFF6CF70),
      wallMidColor: Color(0xFFB87C22),
      wallBottomColor: Color(0xFF663E0D),
      wallHighlightColor: Color(0xFFFFF3C4),
      wallShadowColor: Color(0xFF261404),
      pathLightColor: Color(0x48C29349),
      pathDarkColor: Color(0x525B3A18),
      doorPrimaryColor: Color(0xFFC58A1E),
      doorAccentColor: Color(0xFF7CF8CF),
      guardColor: Color(0xFF4B1D52),
      trapColor: Color(0xFFFF5E3A),
    ),
  ];

  static WorldThemeData worldById(WorldId id) {
    return worlds.firstWhere((w) => w.id == id);
  }

  static WorldThemeData worldByIndex(int index) {
    return worlds[index.clamp(0, worlds.length - 1)];
  }

  static WorldThemeData worldForLevel(int levelNumber) {
    final idx = ((levelNumber - 1) ~/ 10).clamp(0, worlds.length - 1);
    return worlds[idx];
  }

  static ThemeData buildAppTheme() {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      colorScheme: ColorScheme.fromSeed(
        seedColor: const Color(0xFFE95C9E),
        brightness: Brightness.dark,
      ),
      scaffoldBackgroundColor: const Color(0xFF140D24),
      textTheme: const TextTheme(
        displaySmall: TextStyle(
          fontWeight: FontWeight.w800,
          letterSpacing: 0.4,
          color: Colors.white,
        ),
        headlineSmall: TextStyle(
          fontWeight: FontWeight.w700,
          letterSpacing: 0.3,
          color: Colors.white,
        ),
        titleLarge: TextStyle(
          fontWeight: FontWeight.w700,
          color: Colors.white,
        ),
        titleMedium: TextStyle(
          fontWeight: FontWeight.w600,
          color: Colors.white,
        ),
        bodyLarge: TextStyle(
          height: 1.55,
          color: Colors.white,
        ),
        bodyMedium: TextStyle(
          height: 1.45,
          color: Color(0xFFEAE4F5),
        ),
      ),
    );
  }
}
