import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'data/stories/stories_data.dart';
import 'screens/home_screen.dart';
import 'screens/level_select_screen.dart';
import 'screens/maze_game_screen.dart';
import 'screens/story_screen.dart';
import 'services/app_services.dart';
import 'themes/app_themes.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Mobil dikey (portrait) düzen kilidi ve tam ekran masalsı çubuk stili
  try {
    await SystemChrome.setPreferredOrientations([
      DeviceOrientation.portraitUp,
      DeviceOrientation.portraitDown,
    ]);
    SystemChrome.setSystemUIOverlayStyle(
      const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.light,
      ),
    );
  } catch (_) {}

  final services = AppServices();
  await services.init();

  runApp(CastleMazeApp(services: services));
}

/// "Prensesi Şato Labirentlerinden Kurtarma" ana Flutter uygulaması.
class CastleMazeApp extends StatefulWidget {
  const CastleMazeApp({
    super.key,
    required this.services,
  });

  final AppServices services;

  @override
  State<CastleMazeApp> createState() => _CastleMazeAppState();
}

class _CastleMazeAppState extends State<CastleMazeApp> {
  final GlobalKey<NavigatorState> _navigatorKey = GlobalKey<NavigatorState>();

  NavigatorState? get _nav => _navigatorKey.currentState;

  void _openLevelSelect({int? worldIndex, bool clearToRoot = false}) {
    final route = MaterialPageRoute<void>(
      builder: (_) => LevelSelectScreen(
        services: widget.services,
        initialWorldIndex: worldIndex,
        onSelectLevel: (level) => _openLevel(level, replace: false),
        onOpenStory: (story) => _openStory(story, replace: false),
      ),
    );
    if (clearToRoot) {
      _nav?.popUntil((r) => r.isFirst);
      _nav?.push(route);
    } else {
      _nav?.push(route);
    }
  }

  void _openLevel(int levelNumber, {bool replace = false}) {
    final route = MaterialPageRoute<void>(
      builder: (_) => MazeGameScreen(
        levelNumber: levelNumber,
        services: widget.services,
        onOpenLevel: (nextLevel) => _openLevel(nextLevel, replace: true),
        onOpenStory: (story) => _openStory(story, replace: true),
      ),
    );
    if (replace) {
      _nav?.pushReplacement(route);
    } else {
      _nav?.push(route);
    }
  }

  void _openStory(StoryData story, {bool replace = false}) {
    final currentWorldIndex =
        AppThemes.worldById(story.worldId).worldNumber - 1;
    final nextWorldIndex = (currentWorldIndex + 1).clamp(0, 3);

    final route = MaterialPageRoute<void>(
      builder: (_) => StoryScreen(
        story: story,
        services: widget.services,
        onContinueToNextWorld: () {
          _openLevelSelect(
            worldIndex: story.milestoneLevel >= 40 ? 0 : nextWorldIndex,
            clearToRoot: true,
          );
        },
      ),
    );
    if (replace) {
      _nav?.pushReplacement(route);
    } else {
      _nav?.push(route);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Listener(
      behavior: HitTestBehavior.translucent,
      onPointerDown: (_) => widget.services.audio.handleUserInteraction(),
      child: MaterialApp(
        navigatorKey: _navigatorKey,
        debugShowCheckedModeBanner: false,
        title: 'Şato Labirentleri',
        theme: AppThemes.buildAppTheme(),
        home: HomeScreen(
          services: widget.services,
          onContinueLevel: (level) => _openLevel(level, replace: false),
          onOpenLevelSelect: () => _openLevelSelect(),
          onOpenStory: (story) => _openStory(story, replace: false),
        ),
      ),
    );
  }
}
