import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:flutter_application_1/data/levels/levels_repository.dart';
import 'package:flutter_application_1/data/stories/stories_data.dart';
import 'package:flutter_application_1/main.dart';
import 'package:flutter_application_1/models/world_theme_data.dart';
import 'package:flutter_application_1/screens/maze_game_screen.dart';
import 'package:flutter_application_1/screens/story_screen.dart';
import 'package:flutter_application_1/services/app_services.dart';
import 'package:flutter_application_1/services/audio_service.dart';
import 'package:flutter_application_1/services/progress_service.dart';
import 'package:flutter_application_1/themes/app_themes.dart';

void main() {
  group('40 Bölüm, BFS Çözülebilirlik ve Zorluk Kuralları', () {
    test('40 bölümün tamamı 3 elmaslı, doğru süreli ve BFS ile %100 çözülebilir', () {
      final levels = LevelsRepository.allLevels;
      expect(levels.length, 40);

      for (final level in levels) {
        final expectedWorld = AppThemes.worldForLevel(level.levelNumber);
        expect(level.worldId, expectedWorld.id);

        // Süre dengesi kontrolü: 45, 65, 85, 110 sn
        final expectedSeconds = switch (expectedWorld.worldNumber) {
          1 => 45,
          2 => 65,
          3 => 85,
          _ => 110,
        };
        expect(
          level.timeLimitSeconds,
          expectedSeconds,
          reason: 'Level ${level.levelNumber} süresi yanlış',
        );

        // Her bölümde benzersiz tam 3 elmas bulunmalı
        expect(
          level.diamonds.length,
          3,
          reason: 'Level ${level.levelNumber} içinde 3 elmas olmalı',
        );
        expect(level.diamonds.toSet().length, 3);
        expect(level.diamonds.contains(level.start), isFalse);
        expect(level.diamonds.contains(level.exitPrincess), isFalse);

        // Tüm 3 elmas ve prenses çıkışı tehlikeli karolara basmadan ulaşılabilir olmalı
        for (final diamond in level.diamonds) {
          final pathToDiamond = LevelsRepository.findShortestPath(
            level,
            level.start,
            diamond,
            avoidHazards: true,
          );
          expect(
            pathToDiamond,
            isNotEmpty,
            reason: 'Level ${level.levelNumber} elmasa ulaşım kapalı: $diamond',
          );
        }

        final pathToPrincess = LevelsRepository.findShortestPath(
          level,
          level.start,
          level.exitPrincess,
          avoidHazards: true,
        );
        expect(
          pathToPrincess,
          isNotEmpty,
          reason: 'Level ${level.levelNumber} prenses çıkışına ulaşım kapalı',
        );
      }

      // Zorluk artışı: 4. dünya matrisi 1. dünyadan daha büyük ve daha fazla tuzaklı
      final lvl1 = LevelsRepository.getLevel(1);
      final lvl40 = LevelsRepository.getLevel(40);
      expect(lvl40.rows * lvl40.cols, greaterThan(lvl1.rows * lvl1.cols));
      expect(
        lvl40.spikeTraps.length + lvl40.patrolGuards.length,
        greaterThan(lvl1.spikeTraps.length + lvl1.patrolGuards.length),
      );
    });
  });

  group('4 Dünya Teması, Asset Varlığı ve 4 Masal Metni', () {
    test('Tüm görsel, dünya müziği ve sentezlenen SFX dosyaları diskte mevcut', () {
      expect(AppThemes.worlds.length, 4);
      expect(AppThemes.worlds[0].princessName, 'Prenses Sera');
      expect(AppThemes.worlds[1].princessName, 'Prenses Luna');
      expect(AppThemes.worlds[2].princessName, 'Prenses Defne');
      expect(AppThemes.worlds[3].princessName, 'Prenses Ayla');

      for (final world in AppThemes.worlds) {
        expect(File(world.backgroundAsset).existsSync(), isTrue);
        expect(File(world.princessAsset).existsSync(), isTrue);
        expect(File(world.diamondAsset).existsSync(), isTrue);
        final musicFile = File('assets/${world.musicAsset}');
        expect(musicFile.existsSync(), isTrue);
        // Tüm 4 dünya müziği standart MP4/M4A (ftyp) kapsayıcısında olmalı
        final header = musicFile.readAsBytesSync().sublist(4, 8);
        expect(
          String.fromCharCodes(header),
          'ftyp',
          reason: '${musicFile.path} geçerli MP4/M4A kapsayıcısında olmalı',
        );
      }

      for (final sfx in const [
        AudioService.sfxDiamond,
        AudioService.sfxTrapDamage,
        AudioService.sfxLevelComplete,
      ]) {
        final f = File('assets/$sfx');
        expect(f.existsSync(), isTrue, reason: 'Eksik SFX: ${f.path}');
        expect(f.lengthSync(), greaterThan(1000));
      }
    });

    test('10., 20., 30. ve 40. bölüm sonu masalları eksiksiz tanımlı', () {
      expect(StoriesData.allStories.length, 4);
      expect(StoriesData.storyForLevel(10)?.worldId, WorldId.rainbowCastle);
      expect(StoriesData.storyForLevel(20)?.worldId, WorldId.nightPalace);
      expect(StoriesData.storyForLevel(30)?.worldId, WorldId.emeraldForest);
      expect(StoriesData.storyForLevel(40)?.worldId, WorldId.goldenAurora);
      expect(StoriesData.storyForLevel(15), isNull);

      for (final story in StoriesData.allStories) {
        expect(story.title.isNotEmpty, isTrue);
        expect(story.body.length, greaterThan(500));
      }
    });
  });

  group('İlerleme Kilidi (ProgressService) ve AudioService', () {
    test('Yalnızca Level 1 açık başlar ve tamamlandıkça sırayla kalıcı açılır', () async {
      SharedPreferences.setMockInitialValues({});
      final progress = ProgressService();
      await progress.init();

      expect(progress.unlockedLevel, 1);
      expect(progress.isLevelUnlocked(1), isTrue);
      expect(progress.isLevelUnlocked(2), isFalse);
      expect(progress.isLevelUnlocked(40), isFalse);

      final unlockedNew = await progress.completeLevel(1, 3);
      expect(unlockedNew, isTrue);
      expect(progress.unlockedLevel, 2);
      expect(progress.starsForLevel(1), 3);
      expect(progress.isLevelUnlocked(2), isTrue);
      expect(progress.isLevelUnlocked(3), isFalse);

      // Kalıcılık doğrulaması (yeni servis örneği)
      final reloaded = ProgressService();
      await reloaded.init();
      expect(reloaded.unlockedLevel, 2);
      expect(reloaded.starsForLevel(1), 3);
    });

    test('AudioService masal ducking ve sessize alma durumlarını güvenli yönetir', () async {
      final audio = AudioService();
      expect(audio.isMuted, isFalse);
      expect(audio.isStoryDucking, isFalse);

      await audio.setStoryDucking(true);
      expect(audio.isStoryDucking, isTrue);

      await audio.toggleMute();
      expect(audio.isMuted, isTrue);

      await audio.setStoryDucking(false);
      expect(audio.isStoryDucking, isFalse);

      audio.dispose();
    });
  });

  group('Ekran Akışı ve Widget Testleri', () {
    testWidgets('Ana ekran -> Şato Kapıları -> Level 1 Labirent akışı hatasız çalışır', (
      WidgetTester tester,
    ) async {
      SharedPreferences.setMockInitialValues({});
      tester.view.physicalSize = const Size(430, 932);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      final services = AppServices();
      await services.progress.init();

      await tester.pumpWidget(CastleMazeApp(services: services));
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.textContaining('Prensesi Şato'), findsOneWidget);
      expect(find.text('Prenses Sera'), findsOneWidget);
      expect(find.text('Şato Kapıları'), findsOneWidget);

      // Şato oda kapılarına geç
      await tester.tap(find.text('Şato Kapıları'));
      await tester.pump(const Duration(milliseconds: 450));
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.text('Şato Koridorları'), findsOneWidget);
      expect(find.text('Level 1'), findsOneWidget);
      expect(find.text('OYNA'), findsOneWidget);
      expect(find.text('KİLİTLİ'), findsWidgets);

      // Level 1 kapısını aç ve labirent HUD'ını doğrula
      await tester.tap(find.text('Level 1'));
      await tester.pump(const Duration(milliseconds: 450));
      await tester.pump(const Duration(milliseconds: 250));

      expect(
        find.descendant(
          of: find.byType(MazeGameScreen),
          matching: find.text('Level 1'),
        ),
        findsOneWidget,
      );
      expect(find.text('0/3'), findsOneWidget);
      expect(find.text('45s'), findsOneWidget);

      // Temiz kapatma
      await tester.pumpWidget(const SizedBox.shrink());
      services.dispose();
    });

    testWidgets('Masal Ekranı parşömen tasarımında başlık, metin ve butonları gösterir', (
      WidgetTester tester,
    ) async {
      SharedPreferences.setMockInitialValues({});
      tester.view.physicalSize = const Size(430, 932);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      final services = AppServices();
      await services.progress.init();
      final story = StoriesData.storyForLevel(10)!;

      await tester.pumpWidget(
        MaterialApp(
          theme: AppThemes.buildAppTheme(),
          home: StoryScreen(
            story: story,
            services: services,
            autoStartNarration: false,
            onContinueToNextWorld: () {},
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.text(story.title), findsOneWidget);
      expect(find.text('Tekrar Dinle'), findsOneWidget);
      expect(find.text('Sonraki Dünyaya Geç'), findsOneWidget);

      await tester.pumpWidget(const SizedBox.shrink());
      services.dispose();
    });
  });
}
