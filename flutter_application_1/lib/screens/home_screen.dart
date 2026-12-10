import 'package:material_ui/material_ui.dart';

import '../data/stories/stories_data.dart';
import '../models/world_theme_data.dart';
import '../services/app_services.dart';
import '../themes/app_themes.dart';
import '../widgets/audio_toggle_button.dart';
import '../widgets/glowing_diamond_badge.dart';
import '../widgets/living_princess_widget.dart';
import '../widgets/magical_background.dart';

/// Masalsı açılış (Ana) ekranı.
class HomeScreen extends StatefulWidget {
  const HomeScreen({
    super.key,
    required this.services,
    required this.onContinueLevel,
    required this.onOpenLevelSelect,
    required this.onOpenStory,
  });

  final AppServices services;
  final ValueChanged<int> onContinueLevel;
  final VoidCallback onOpenLevelSelect;
  final ValueChanged<StoryData> onOpenStory;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final activeWorld = AppThemes.worldForLevel(
        widget.services.progress.unlockedLevel,
      );
      widget.services.audio.playWorldMusic(activeWorld.id);
    });
  }

  void _showStoryBookSheet(BuildContext context, WorldThemeData world) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (ctx) {
        return Container(
          margin: const EdgeInsets.all(14),
          padding: const EdgeInsets.fromLTRB(18, 16, 18, 22),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                world.vignetteColor.withValues(alpha: 0.96),
                const Color(0xF519102A),
              ],
            ),
            borderRadius: BorderRadius.circular(28),
            border: Border.all(
              color: world.accentColor.withValues(alpha: 0.7),
              width: 1.8,
            ),
          ),
          child: SafeArea(
            top: false,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 44,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.white30,
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                const SizedBox(height: 14),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.auto_stories_rounded, color: world.accentColor),
                    const SizedBox(width: 8),
                    const Text(
                      'Sesli Masal Kitabı',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                        color: Colors.white,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                const Text(
                  'Her 10 bölümü tamamlayarak yeni bir prenses masalının kilidini aç!',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.white70, fontSize: 13),
                ),
                const SizedBox(height: 16),
                ...StoriesData.allStories.map((story) {
                  final storyWorld = AppThemes.worldById(story.worldId);
                  final unlocked = widget.services.progress.isStoryUnlocked(
                    story.milestoneLevel,
                  );
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Material(
                      color: Colors.transparent,
                      child: InkWell(
                        onTap: unlocked
                            ? () {
                                Navigator.of(ctx).pop();
                                widget.onOpenStory(story);
                              }
                            : null,
                        borderRadius: BorderRadius.circular(18),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 12,
                          ),
                          decoration: BoxDecoration(
                            color: unlocked
                                ? storyWorld.primaryColor.withValues(alpha: 0.24)
                                : Colors.white.withValues(alpha: 0.06),
                            borderRadius: BorderRadius.circular(18),
                            border: Border.all(
                              color: unlocked
                                  ? storyWorld.accentColor.withValues(alpha: 0.8)
                                  : Colors.white12,
                            ),
                          ),
                          child: Row(
                            children: [
                              ClipOval(
                                child: Opacity(
                                  opacity: unlocked ? 1.0 : 0.35,
                                  child: Image.asset(
                                    storyWorld.princessAsset,
                                    width: 46,
                                    height: 46,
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
                                      story.princessName,
                                      style: TextStyle(
                                        color: unlocked
                                            ? storyWorld.accentColor
                                            : Colors.white54,
                                        fontWeight: FontWeight.w800,
                                        fontSize: 14,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      unlocked
                                          ? story.title
                                          : 'Level ${story.milestoneLevel} tamamlanınca açılır',
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        color: unlocked
                                            ? Colors.white
                                            : Colors.white54,
                                        fontSize: 12.5,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 8),
                              Icon(
                                unlocked
                                    ? Icons.play_circle_fill_rounded
                                    : Icons.lock_rounded,
                                color: unlocked
                                    ? storyWorld.accentColor
                                    : Colors.white38,
                                size: 28,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  );
                }),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.services.progress,
      builder: (context, _) {
        final progress = widget.services.progress;
        final currentLevel = progress.unlockedLevel;
        final activeWorld = AppThemes.worldForLevel(currentLevel);

        return Scaffold(
          body: MagicalBackground(
            world: activeWorld,
            forGameplay: false,
            child: SafeArea(
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final compact = constraints.maxHeight < 680;
                  return SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
                    child: ConstrainedBox(
                      constraints: BoxConstraints(
                        minHeight: constraints.maxHeight - 32,
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          // Üst Çubuk: Yıldız özeti + Sağ üstte Müzik/Ses Butonu
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 7,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.black.withValues(alpha: 0.42),
                                  borderRadius: BorderRadius.circular(24),
                                  border: Border.all(
                                    color: activeWorld.accentColor.withValues(
                                      alpha: 0.65,
                                    ),
                                  ),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const Icon(
                                      Icons.star_rounded,
                                      color: Color(0xFFFFD864),
                                      size: 18,
                                    ),
                                    const SizedBox(width: 5),
                                    Text(
                                      '${progress.totalStars} / 120',
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontWeight: FontWeight.w800,
                                        fontSize: 13,
                                      ),
                                    ),
                                    const SizedBox(width: 10),
                                    GlowingDiamondBadge(
                                      world: activeWorld,
                                      size: 20,
                                      animate: false,
                                    ),
                                    const SizedBox(width: 5),
                                    Text(
                                      '${progress.completedCount}/40',
                                      style: const TextStyle(
                                        color: Colors.white70,
                                        fontWeight: FontWeight.w700,
                                        fontSize: 12.5,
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

                          const SizedBox(height: 14),

                          // Oyun Başlığı
                          Column(
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: activeWorld.primaryColor.withValues(
                                    alpha: 0.32,
                                  ),
                                  borderRadius: BorderRadius.circular(20),
                                  border: Border.all(
                                    color: activeWorld.accentColor.withValues(
                                      alpha: 0.75,
                                    ),
                                  ),
                                ),
                                child: Text(
                                  '4 BÜYÜLÜ DİYAR • 40 ŞATO LABİRENTİ',
                                  style: TextStyle(
                                    color: activeWorld.accentColor,
                                    fontSize: 11,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: 1.1,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 10),
                              Text(
                                'Prensesi Şato\nLabirentlerinden Kurtar',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontSize: compact ? 26 : 30,
                                  height: 1.15,
                                  fontWeight: FontWeight.w900,
                                  color: Colors.white,
                                  shadows: [
                                    Shadow(
                                      color: activeWorld.primaryColor,
                                      blurRadius: 18,
                                    ),
                                    const Shadow(
                                      color: Colors.black87,
                                      blurRadius: 10,
                                      offset: Offset(0, 3),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),

                          const SizedBox(height: 12),

                          // Canlı Prenses Portresi (nefes alma + ışık halesi + zemin gölgesi)
                          LivingPrincessWidget(
                            world: activeWorld,
                            width: compact ? 132 : 162,
                            height: compact ? 176 : 218,
                          ),

                          const SizedBox(height: 8),

                          // Aktif dünya adı kartı
                          Text(
                            '${activeWorld.worldNumber}. Dünya: ${activeWorld.name}',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: Colors.white.withValues(alpha: 0.94),
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              shadows: const [
                                Shadow(color: Colors.black87, blurRadius: 8),
                              ],
                            ),
                          ),

                          const SizedBox(height: 18),

                          // Aksiyon Butonları
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              _MagicalActionButton(
                                label: currentLevel == 1 &&
                                        progress.completedCount == 0
                                    ? 'Maceraya Başla • Level 1'
                                    : 'Devam Et • Level $currentLevel',
                                icon: Icons.play_arrow_rounded,
                                primaryColor: activeWorld.primaryColor,
                                accentColor: activeWorld.accentColor,
                                isPrimary: true,
                                onPressed: () =>
                                    widget.onContinueLevel(currentLevel),
                              ),
                              const SizedBox(height: 12),
                              Row(
                                children: [
                                  Expanded(
                                    child: _MagicalActionButton(
                                      label: 'Şato Kapıları',
                                      icon: Icons.door_front_door_rounded,
                                      primaryColor: activeWorld.secondaryColor,
                                      accentColor: activeWorld.accentColor,
                                      isPrimary: false,
                                      onPressed: widget.onOpenLevelSelect,
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: _MagicalActionButton(
                                      label: 'Masal Kitabı',
                                      icon: Icons.auto_stories_rounded,
                                      primaryColor: activeWorld.primaryColor,
                                      accentColor: activeWorld.accentColor,
                                      isPrimary: false,
                                      onPressed: () => _showStoryBookSheet(
                                        context,
                                        activeWorld,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
        );
      },
    );
  }
}

class _MagicalActionButton extends StatelessWidget {
  const _MagicalActionButton({
    required this.label,
    required this.icon,
    required this.primaryColor,
    required this.accentColor,
    required this.isPrimary,
    required this.onPressed,
  });

  final String label;
  final IconData icon;
  final Color primaryColor;
  final Color accentColor;
  final bool isPrimary;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onPressed,
        borderRadius: BorderRadius.circular(22),
        child: Ink(
          padding: EdgeInsets.symmetric(
            horizontal: 16,
            vertical: isPrimary ? 16 : 13,
          ),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(22),
            gradient: isPrimary
                ? LinearGradient(
                    colors: [
                      primaryColor,
                      Color.lerp(primaryColor, accentColor, 0.35)!,
                    ],
                  )
                : LinearGradient(
                    colors: [
                      Colors.black.withValues(alpha: 0.56),
                      primaryColor.withValues(alpha: 0.34),
                    ],
                  ),
            border: Border.all(
              color: isPrimary
                  ? accentColor
                  : accentColor.withValues(alpha: 0.65),
              width: isPrimary ? 2.0 : 1.4,
            ),
            boxShadow: [
              BoxShadow(
                color: primaryColor.withValues(alpha: isPrimary ? 0.55 : 0.25),
                blurRadius: isPrimary ? 18 : 10,
                offset: const Offset(0, 5),
              ),
            ],
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, color: Colors.white, size: isPrimary ? 26 : 20),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
                    fontSize: isPrimary ? 16.5 : 13.5,
                    letterSpacing: 0.3,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
