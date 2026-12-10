import 'audio_service.dart';
import 'progress_service.dart';

/// Uygulama genelinde ilerleme ve ses servislerini bir arada tutan konteyner.
class AppServices {
  AppServices({
    ProgressService? progress,
    AudioService? audio,
  }) : progress = progress ?? ProgressService(),
       audio = audio ?? AudioService();

  final ProgressService progress;
  final AudioService audio;

  Future<void> init() async {
    await progress.init();
    await audio.init(initialMuted: progress.isMuted);
  }

  Future<void> toggleMute() async {
    final muted = await audio.toggleMute();
    await progress.setMuted(muted);
  }

  void dispose() {
    audio.dispose();
    progress.dispose();
  }
}
