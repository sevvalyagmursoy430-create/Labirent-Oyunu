import 'package:material_ui/material_ui.dart';

import '../services/app_services.dart';

/// Ana ekran, bölüm seçimi, oyun ve masal ekranlarında sağ üstte bulunan
/// şık Müzik / Ses Aç-Kapat butonu.
class AudioToggleButton extends StatelessWidget {
  const AudioToggleButton({
    super.key,
    required this.services,
    this.accentColor = const Color(0xFFFFD873),
  });

  final AppServices services;
  final Color accentColor;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: services.audio,
      builder: (context, _) {
        final muted = services.audio.isMuted;
        return Tooltip(
          message: muted ? 'Müziği ve Sesleri Aç' : 'Müziği ve Sesleri Kapat',
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: () => services.toggleMute(),
              borderRadius: BorderRadius.circular(24),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 220),
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: muted
                        ? [
                            const Color(0xCC241C35),
                            const Color(0xCC120D1E),
                          ]
                        : [
                            accentColor.withValues(alpha: 0.35),
                            const Color(0xCC1E1436),
                          ],
                  ),
                  border: Border.all(
                    color: muted
                        ? Colors.white30
                        : accentColor.withValues(alpha: 0.9),
                    width: 1.6,
                  ),
                  boxShadow: muted
                      ? null
                      : [
                          BoxShadow(
                            color: accentColor.withValues(alpha: 0.4),
                            blurRadius: 12,
                          ),
                        ],
                ),
                child: Icon(
                  muted ? Icons.volume_off_rounded : Icons.music_note_rounded,
                  color: muted ? Colors.white60 : accentColor,
                  size: 22,
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
