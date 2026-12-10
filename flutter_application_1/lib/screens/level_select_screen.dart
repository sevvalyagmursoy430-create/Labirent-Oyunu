import 'package:material_ui/material_ui.dart';

import '../data/stories/stories_data.dart';
import '../models/world_theme_data.dart';
import '../services/app_services.dart';
import '../themes/app_themes.dart';
import '../widgets/audio_toggle_button.dart';
import '../widgets/castle_door_tile.dart';
import '../widgets/glowing_diamond_badge.dart';
import '../widgets/magical_background.dart';

/// 4 büyülü dünyanın temalı Şato Oda Kapılarından oluşan 40 bölümlük seçim ekranı.
class LevelSelectScreen extends StatefulWidget {
  const LevelSelectScreen({
    super.key,
    required this.services,
    required this.onSelectLevel,
    required this.onOpenStory,
    this.initialWorldIndex,
  });

  final AppServices services;
  final ValueChanged<int> onSelectLevel;
  final ValueChanged<StoryData> onOpenStory;
  final int? initialWorldIndex;

  @override
  State<LevelSelectScreen> createState() => _LevelSelectScreenState();
}

class _LevelSelectScreenState extends State<LevelSelectScreen> {
  late int _selectedWorldIndex;
  late final PageController _pageController;

  @override
  void initState() {
    super.initState();
    final unlockedWorldIndex =
        ((widget.services.progress.unlockedLevel - 1) ~/ 10).clamp(0, 3);
    _selectedWorldIndex = widget.initialWorldIndex ?? unlockedWorldIndex;
    _pageController = PageController(initialPage: _selectedWorldIndex);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _playSelectedWorldMusic();
    });
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _playSelectedWorldMusic() {
    final world = AppThemes.worldByIndex(_selectedWorldIndex);
    widget.services.audio.playWorldMusic(world.id);
  }

  void _selectWorld(int index) {
    if (index == _selectedWorldIndex) return;
    setState(() => _selectedWorldIndex = index);
    _pageController.animateToPage(
      index,
      duration: const Duration(milliseconds: 360),
      curve: Curves.easeOutCubic,
    );
    _playSelectedWorldMusic();
  }

  void _handleDoorTap(int levelNumber, bool isUnlocked) {
    if (!isUnlocked) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            behavior: SnackBarBehavior.floating,
            backgroundColor: const Color(0xEE221536),
            content: Row(
              children: [
                const Icon(Icons.lock_rounded, color: Color(0xFFFFD873)),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Level $levelNumber kapısını açmak için önce önceki bölümü tamamlamalısın!',
                    style: const TextStyle(color: Colors.white),
                  ),
                ),
              ],
            ),
          ),
        );
      return;
    }

    widget.services.progress.clearRecentlyUnlockedHighlight();
    widget.onSelectLevel(levelNumber);
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.services.progress,
      builder: (context, _) {
        final activeWorld = AppThemes.worldByIndex(_selectedWorldIndex);

        return Scaffold(
          body: MagicalBackground(
            world: activeWorld,
            forGameplay: false,
            ambientIntensity: 0.95,
            child: SafeArea(
              child: Column(
                children: [
                  // Üst Başlık ve Sağ Üstte Müzik/Ses Butonu
                  Padding(
                    padding: const EdgeInsets.fromLTRB(14, 10, 14, 8),
                    child: Row(
                      children: [
                        _BackCircleButton(
                          accentColor: activeWorld.accentColor,
                          onTap: () => Navigator.of(context).pop(),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Şato Koridorları',
                                style: TextStyle(
                                  fontSize: 20,
                                  fontWeight: FontWeight.w900,
                                  color: Colors.white,
                                ),
                              ),
                              Text(
                                'Açık Kapılar: ${widget.services.progress.unlockedLevel} / 40',
                                style: TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w600,
                                  color: activeWorld.accentColor,
                                ),
                              ),
                            ],
                          ),
                        ),
                        AudioToggleButton(
                          services: widget.services,
                          accentColor: activeWorld.accentColor,
                        ),
                      ],
                    ),
                  ),

                  // 4 Dünya Seçim Sekmeleri
                  SizedBox(
                    height: 46,
                    child: ListView.separated(
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                      scrollDirection: Axis.horizontal,
                      itemCount: AppThemes.worlds.length,
                      separatorBuilder: (_, _) => const SizedBox(width: 8),
                      itemBuilder: (context, idx) {
                        final w = AppThemes.worlds[idx];
                        final selected = idx == _selectedWorldIndex;
                        return GestureDetector(
                          onTap: () => _selectWorld(idx),
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 220),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 13,
                              vertical: 8,
                            ),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(22),
                              gradient: selected
                                  ? LinearGradient(
                                      colors: [w.primaryColor, w.secondaryColor],
                                    )
                                  : null,
                              color: selected
                                  ? null
                                  : Colors.black.withValues(alpha: 0.45),
                              border: Border.all(
                                color: selected
                                    ? w.accentColor
                                    : Colors.white24,
                                width: selected ? 1.8 : 1.0,
                              ),
                              boxShadow: selected
                                  ? [
                                      BoxShadow(
                                        color: w.primaryColor.withValues(
                                          alpha: 0.5,
                                        ),
                                        blurRadius: 12,
                                      ),
                                    ]
                                  : null,
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                GlowingDiamondBadge(
                                  world: w,
                                  size: 20,
                                  animate: false,
                                ),
                                const SizedBox(width: 7),
                                Text(
                                  '${w.worldNumber}. ${w.shortName}',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontWeight: selected
                                        ? FontWeight.w800
                                        : FontWeight.w600,
                                    fontSize: 12.5,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  ),

                  const SizedBox(height: 10),

                  // Kaydırılabilir 4 Dünya Sayfası (Her birinde 10 Şato Oda Kapısı)
                  Expanded(
                    child: PageView.builder(
                      controller: _pageController,
                      itemCount: AppThemes.worlds.length,
                      onPageChanged: (index) {
                        setState(() => _selectedWorldIndex = index);
                        _playSelectedWorldMusic();
                      },
                      itemBuilder: (context, worldIndex) {
                        final world = AppThemes.worldByIndex(worldIndex);
                        return _WorldCorridorPage(
                          world: world,
                          services: widget.services,
                          onDoorTap: _handleDoorTap,
                          onOpenStory: widget.onOpenStory,
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _WorldCorridorPage extends StatelessWidget {
  const _WorldCorridorPage({
    required this.world,
    required this.services,
    required this.onDoorTap,
    required this.onOpenStory,
  });

  final WorldThemeData world;
  final AppServices services;
  final void Function(int levelNumber, bool isUnlocked) onDoorTap;
  final ValueChanged<StoryData> onOpenStory;

  @override
  Widget build(BuildContext context) {
    final progress = services.progress;
    final completedInWorld = progress.completedCountInWorld(world.worldNumber - 1);
    final storyUnlocked = progress.isStoryUnlocked(world.endLevel);
    final story = StoriesData.storyForWorld(world.id);

    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 0, 14, 12),
      child: Column(
        children: [
          // Dünya Kapak Özet Kartı
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  world.vignetteColor.withValues(alpha: 0.86),
                  world.primaryColor.withValues(alpha: 0.42),
                ],
              ),
              borderRadius: BorderRadius.circular(22),
              border: Border.all(
                color: world.accentColor.withValues(alpha: 0.7),
                width: 1.4,
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.35),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Row(
              children: [
                Container(
                  width: 58,
                  height: 68,
                  decoration: BoxDecoration(
                    borderRadius: const BorderRadius.vertical(
                      top: Radius.circular(30),
                      bottom: Radius.circular(12),
                    ),
                    border: Border.all(color: world.accentColor, width: 1.8),
                    boxShadow: [
                      BoxShadow(
                        color: world.diamondGlowColor.withValues(alpha: 0.45),
                        blurRadius: 10,
                      ),
                    ],
                  ),
                  child: ClipRRect(
                    borderRadius: const BorderRadius.vertical(
                      top: Radius.circular(28),
                      bottom: Radius.circular(10),
                    ),
                    child: Image.asset(
                      world.princessAsset,
                      fit: BoxFit.cover,
                      alignment: Alignment.topCenter,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${world.worldNumber}. Dünya • ${world.princessName}',
                        style: TextStyle(
                          color: world.accentColor,
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        world.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 5),
                      Wrap(
                        spacing: 8,
                        runSpacing: 4,
                        children: [
                          _MiniInfoChip(
                            icon: Icons.timer_rounded,
                            label: '${world.timeLimitSeconds} sn',
                            color: world.accentColor,
                          ),
                          _MiniInfoChip(
                            icon: Icons.diamond_rounded,
                            label: '3 Elmas',
                            color: world.diamondGlowColor,
                          ),
                          _MiniInfoChip(
                            icon: Icons.check_circle_rounded,
                            label: '$completedInWorld/10',
                            color: Colors.white70,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                if (storyUnlocked)
                  IconButton(
                    tooltip: 'Bölüm Sonu Masalını Dinle',
                    onPressed: () => onOpenStory(story),
                    style: IconButton.styleFrom(
                      backgroundColor: world.accentColor.withValues(alpha: 0.22),
                      side: BorderSide(color: world.accentColor),
                    ),
                    icon: Icon(
                      Icons.auto_stories_rounded,
                      color: world.accentColor,
                    ),
                  ),
              ],
            ),
          ),

          const SizedBox(height: 12),

          // 10 Şato Oda Kapısı Izgarası
          Expanded(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final crossAxisCount = constraints.maxWidth >= 520 ? 5 : 2;
                return GridView.builder(
                  padding: const EdgeInsets.only(bottom: 12, top: 2),
                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: crossAxisCount,
                    mainAxisSpacing: 14,
                    crossAxisSpacing: 14,
                    childAspectRatio: crossAxisCount == 2 ? 1.16 : 0.85,
                  ),
                  itemCount: 10,
                  itemBuilder: (context, i) {
                    final levelNo = world.startLevel + i;
                    final unlocked = progress.isLevelUnlocked(levelNo);
                    final completed = progress.isLevelCompleted(levelNo);
                    final stars = progress.starsForLevel(levelNo);
                    final isCurrent = levelNo == progress.unlockedLevel;
                    final isNew = levelNo == progress.recentlyUnlockedLevel;

                    return CastleDoorTile(
                      levelNumber: levelNo,
                      world: world,
                      isUnlocked: unlocked,
                      isCompleted: completed,
                      stars: stars,
                      isCurrentHighlight: isCurrent,
                      isNewlyUnlocked: isNew,
                      onTap: () => onDoorTap(levelNo, unlocked),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _MiniInfoChip extends StatelessWidget {
  const _MiniInfoChip({
    required this.icon,
    required this.label,
    required this.color,
  });

  final IconData icon;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.35),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12.5, color: color),
          const SizedBox(width: 4),
          Text(
            label,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 11,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class _BackCircleButton extends StatelessWidget {
  const _BackCircleButton({
    required this.accentColor,
    required this.onTap,
  });

  final Color accentColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(24),
        child: Container(
          width: 42,
          height: 42,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: Colors.black.withValues(alpha: 0.48),
            border: Border.all(
              color: accentColor.withValues(alpha: 0.7),
              width: 1.4,
            ),
          ),
          child: const Icon(
            Icons.arrow_back_rounded,
            color: Colors.white,
            size: 22,
          ),
        ),
      ),
    );
  }
}
