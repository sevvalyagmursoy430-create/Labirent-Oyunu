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
        final waitingGesture = services.audio.waitingForUserGesture;

        return Tooltip(
          message: waitingGesture
              ? 'Müziği Başlat'
              : (muted ? 'Müziği ve Sesleri Aç' : 'Müziği ve Sesleri Kapat'),
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: () => services.toggleMute(),
              borderRadius: BorderRadius.circular(24),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 220),
                height: 44,
                padding: EdgeInsets.symmetric(
                  horizontal: waitingGesture ? 12 : 0,
                ),
                constraints: const BoxConstraints(minWidth: 44),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(24),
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
                            color: accentColor.withValues(alpha: 0.45),
                            blurRadius: 12,
                          ),
                        ],
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      muted
                          ? Icons.volume_off_rounded
                          : Icons.music_note_rounded,
                      color: muted ? Colors.white60 : accentColor,
                      size: 22,
                    ),
                    if (waitingGesture) ...[
                      const SizedBox(width: 5),
                      Text(
                        'Müziği Aç',
                        style: TextStyle(
                          color: accentColor,
                          fontSize: 11.5,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
