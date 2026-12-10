import 'package:material_ui/material_ui.dart';

import '../data/stories/stories_data.dart';
import '../models/world_theme_data.dart';
import '../services/app_services.dart';
import '../services/tts_story_service.dart';
import '../themes/app_themes.dart';
import '../widgets/audio_toggle_button.dart';
import '../widgets/living_princess_widget.dart';
import '../widgets/magical_background.dart';

/// 10., 20., 30. ve 40. bölümler tamamlandığında açılan, arka plan müziğini
/// otomatik `0.12` seviyesine kısan ve Türkçe kadın anlatıcı sesiyle masalı
/// sesli okuyan parşömen/kitap tasarımlı Masal Ekranı.
class StoryScreen extends StatefulWidget {
  const StoryScreen({
    super.key,
    required this.story,
    required this.services,
    required this.onContinueToNextWorld,
    this.autoStartNarration = true,
  });

  final StoryData story;
  final AppServices services;
  final VoidCallback onContinueToNextWorld;
  final bool autoStartNarration;

  @override
  State<StoryScreen> createState() => _StoryScreenState();
}

class _StoryScreenState extends State<StoryScreen> {
  late final WorldThemeData _world;
  late final TtsStoryService _ttsService;

  @override
  void initState() {
    super.initState();
    _world = AppThemes.worldById(widget.story.worldId);
    _ttsService = TtsStoryService();

    WidgetsBinding.instance.addPostFrameCallback((_) async {
      // İlgili dünya müziğini çal ve masal rahat duyulsun diye 0.12'ye kıs
      await widget.services.audio.playWorldMusic(_world.id);
      await widget.services.audio.setStoryDucking(true);

      if (widget.autoStartNarration && mounted) {
        final narrationText = '${widget.story.title}. ${widget.story.body}';
        await _ttsService.speak(narrationText);
      }
    });
  }

  @override
  void dispose() {
    _ttsService.stop();
    _ttsService.dispose();
    // Masal ekranından çıkılınca arka plan müziğini normal 0.40 seviyesine döndür
    widget.services.audio.setStoryDucking(false);
    super.dispose();
  }

  Future<void> _handlePlayPause() async {
    switch (_ttsService.state) {
      case TtsPlaybackState.playing:
        await _ttsService.pause();
      case TtsPlaybackState.paused:
        await _ttsService.resume();
      case TtsPlaybackState.idle:
      case TtsPlaybackState.completed:
        await _ttsService.speak('${widget.story.title}. ${widget.story.body}');
    }
  }

  Future<void> _handleReplay() async {
    await _ttsService.speak('${widget.story.title}. ${widget.story.body}');
  }

  @override
  Widget build(BuildContext context) {
    final isGrandFinale = widget.story.milestoneLevel >= 40;
    final nextWorldLabel = isGrandFinale
        ? '4 Diyar Kurtuldu! Şato Kapılarına Dön'
        : 'Sonraki Dünyaya Geç';

    return Scaffold(
      body: MagicalBackground(
        world: _world,
        forGameplay: false,
        ambientIntensity: 1.0,
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 14),
            child: Column(
              children: [
                // Üst Çubuk: Bölüm sonu masal rozeti + Sağ üstte Müzik/Ses Butonu
                Row(
                  children: [
                    Material(
                      color: Colors.transparent,
                      child: InkWell(
                        onTap: () => Navigator.of(context).pop(),
                        borderRadius: BorderRadius.circular(22),
                        child: Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: Colors.black.withValues(alpha: 0.45),
                            border: Border.all(
                              color: _world.accentColor.withValues(alpha: 0.75),
                            ),
                          ),
                          child: const Icon(
                            Icons.arrow_back_rounded,
                            color: Colors.white,
                            size: 20,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${widget.story.milestoneLevel}. BÖLÜM SONU MASALI',
                            style: TextStyle(
                              color: _world.accentColor,
                              fontSize: 11.5,
                              fontWeight: FontWeight.w900,
                              letterSpacing: 1.0,
                            ),
                          ),
                          Text(
                            '${widget.story.princessName} Kurtarıldı!',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 16.5,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ],
                      ),
                    ),
                    AudioToggleButton(
                      services: widget.services,
                      accentColor: _world.accentColor,
                    ),
                  ],
                ),

                const SizedBox(height: 6),

                // Canlı kurtarılan prenses görseli (parıltı halesi + nefes alma salınımı)
                LivingPrincessWidget(
                  world: _world,
                  width: 112,
                  height: 148,
                  showNameBadge: true,
                ),

                const SizedBox(height: 8),

                // Parşömen / Masal Kitabı Sayfası
                Expanded(
                  child: Container(
                    width: double.infinity,
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [
                          Color(0xF8FFF9EB),
                          Color(0xF5F6E5C3),
                          Color(0xF5EDD5A7),
                        ],
                      ),
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(
                        color: const Color(0xFFD4A24C),
                        width: 2.6,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: _world.accentColor.withValues(alpha: 0.30),
                          blurRadius: 20,
                        ),
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.48),
                          blurRadius: 16,
                          offset: const Offset(0, 8),
                        ),
                      ],
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(6),
                      child: Container(
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(
                            color: const Color(0xFFB57F2E).withValues(alpha: 0.45),
                            width: 1.2,
                          ),
                        ),
                        child: Column(
                          children: [
                            // Kitap başlığı & sesli anlatım göstergesi
                            Padding(
                              padding: const EdgeInsets.fromLTRB(16, 12, 16, 6),
                              child: Column(
                                children: [
                                  Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Icon(
                                        Icons.auto_stories_rounded,
                                        size: 18,
                                        color: _world.doorPrimaryColor,
                                      ),
                                      const SizedBox(width: 6),
                                      ListenableBuilder(
                                        listenable: _ttsService,
                                        builder: (context, _) {
                                          final statusText = switch (
                                              _ttsService.state) {
                                            TtsPlaybackState.playing =>
                                              'Masal sesli okunuyor...',
                                            TtsPlaybackState.paused =>
                                              'Okuma duraklatıldı',
                                            TtsPlaybackState.completed =>
                                              'Masal tamamlandı',
                                            TtsPlaybackState.idle =>
                                              'Sesli masal anlatımı hazır',
                                          };
                                          return Text(
                                            statusText,
                                            style: TextStyle(
                                              color: _world.doorPrimaryColor,
                                              fontSize: 11.5,
                                              fontWeight: FontWeight.w800,
                                            ),
                                          );
                                        },
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    widget.story.title,
                                    textAlign: TextAlign.center,
                                    style: const TextStyle(
                                      color: Color(0xFF42220F),
                                      fontSize: 16.5,
                                      fontWeight: FontWeight.w900,
                                      height: 1.25,
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  Divider(
                                    height: 1,
                                    color: const Color(0xFFB57F2E)
                                        .withValues(alpha: 0.35),
                                  ),
                                ],
                              ),
                            ),

                            // Kaydırılabilir masal metni
                            Expanded(
                              child: SingleChildScrollView(
                                padding: const EdgeInsets.fromLTRB(
                                  18,
                                  8,
                                  18,
                                  16,
                                ),
                                child: Text(
                                  widget.story.body,
                                  textAlign: TextAlign.justify,
                                  style: const TextStyle(
                                    color: Color(0xFF3A2312),
                                    fontSize: 15,
                                    height: 1.65,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),

                const SizedBox(height: 12),

                // Sesli Okuma Kontrolleri: Durdur / Devam Et & Tekrar Dinle
                ListenableBuilder(
                  listenable: _ttsService,
                  builder: (context, _) {
                    final isPlaying = _ttsService.isPlaying;
                    final isPaused = _ttsService.isPaused;
                    return Row(
                      children: [
                        Expanded(
                          child: _StoryControlButton(
                            icon: isPlaying
                                ? Icons.pause_circle_filled_rounded
                                : Icons.play_circle_filled_rounded,
                            label: isPlaying
                                ? 'Durdur'
                                : (isPaused ? 'Devam Et' : 'Dinle'),
                            color: _world.secondaryColor,
                            accent: _world.accentColor,
                            onTap: _handlePlayPause,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: _StoryControlButton(
                            icon: Icons.replay_circle_filled_rounded,
                            label: 'Tekrar Dinle',
                            color: _world.vignetteColor,
                            accent: _world.accentColor,
                            onTap: _handleReplay,
                          ),
                        ),
                      ],
                    );
                  },
                ),

                const SizedBox(height: 10),

                // "Sonraki Dünyaya Geç" ana butonu
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: () async {
                      await _ttsService.stop();
                      await widget.services.audio.setStoryDucking(false);
                      if (mounted) {
                        widget.onContinueToNextWorld();
                      }
                    },
                    icon: Icon(
                      isGrandFinale
                          ? Icons.emoji_events_rounded
                          : Icons.arrow_forward_rounded,
                    ),
                    label: Text(
                      nextWorldLabel,
                      style: const TextStyle(
                        fontWeight: FontWeight.w900,
                        fontSize: 15.5,
                      ),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _world.primaryColor,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(20),
                        side: BorderSide(color: _world.accentColor, width: 1.8),
                      ),
                      elevation: 6,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _StoryControlButton extends StatelessWidget {
  const _StoryControlButton({
    required this.icon,
    required this.label,
    required this.color,
    required this.accent,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final Color color;
  final Color accent;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Ink(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.72),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: accent.withValues(alpha: 0.8),
              width: 1.4,
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, color: accent, size: 22),
              const SizedBox(width: 7),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
                    fontSize: 13.5,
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
