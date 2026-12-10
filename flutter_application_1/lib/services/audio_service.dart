import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';

import '../models/world_theme_data.dart';
import '../themes/app_themes.dart';

/// Dünya müzikleri (loop, volume: 0.40, masal ekranında 0.12) ve sentezlenen
/// 3 ses efektini (`elmas_kazan.wav`, `tuzak_hasar.wav`, `bolum_bitti.wav`)
/// Web Autoplay, Android AudioFocus ve tüm platform farklarına karşı tam
/// `try-catch` korumasıyla yöneten ses servisi.
class AudioService extends ChangeNotifier {
  static const double normalBgmVolume = 0.40;
  static const double storyDuckingVolume = 0.12;

  static const String sfxDiamond = 'sesler/elmas_kazan.wav';
  static const String sfxTrapDamage = 'sesler/tuzak_hasar.wav';
  static const String sfxLevelComplete = 'sesler/bolum_bitti.wav';

  AudioPlayer? _bgmPlayer;
  AudioPlayer? _sfxPlayer;
  StreamSubscription<PlayerState>? _bgmStateSub;

  WorldId? _desiredWorld;
  WorldId? _playingWorld;
  bool _isActuallyPlaying = false;
  bool _isMuted = false;
  bool _isStoryDucking = false;
  bool _hasUserGesture = !kIsWeb;
  DateTime? _gestureUnlockedAt;
  bool _isStartingBgm = false;
  double _currentVolume = normalBgmVolume;
  int _transitionToken = 0;

  bool get isMuted => _isMuted;
  WorldId? get currentWorld => _desiredWorld;
  bool get isStoryDucking => _isStoryDucking;
  bool get isActuallyPlaying => _isActuallyPlaying;

  /// Web tarayıcılarında ilk kullanıcı etkileşiminden önce müzik bekleniyor mu?
  bool get waitingForUserGesture =>
      kIsWeb && !_hasUserGesture && !_isMuted && _desiredWorld != null;

  double get _targetBgmVolume {
    if (_isMuted) return 0.0;
    return _isStoryDucking ? storyDuckingVolume : normalBgmVolume;
  }

  Future<void> init({bool initialMuted = false}) async {
    _isMuted = initialMuted;
    try {
      // Android & iOS'ta arka plan müziği ile efekt/TTS seslerinin birbirini
      // susturmadan birlikte çalması için ses bağlamını yapılandır.
      if (!kIsWeb) {
        await AudioPlayer.global.setAudioContext(
          AudioContext(
            android: const AudioContextAndroid(
              isSpeakerphoneOn: false,
              stayAwake: false,
              contentType: AndroidContentType.music,
              usageType: AndroidUsageType.game,
              audioFocus: AndroidAudioFocus.none,
            ),
            iOS: AudioContextIOS(
              category: AVAudioSessionCategory.ambient,
              options: const {AVAudioSessionOptions.mixWithOthers},
            ),
          ),
        );
      }

      _createBgmPlayer();
      _sfxPlayer = AudioPlayer(playerId: 'castle_sfx_player');
      await _sfxPlayer?.setReleaseMode(ReleaseMode.stop);
      if (!kIsWeb) {
        await _sfxPlayer?.setAudioContext(
          AudioContext(
            android: const AudioContextAndroid(
              contentType: AndroidContentType.sonification,
              usageType: AndroidUsageType.game,
              audioFocus: AndroidAudioFocus.none,
            ),
            iOS: AudioContextIOS(
              category: AVAudioSessionCategory.ambient,
              options: const {AVAudioSessionOptions.mixWithOthers},
            ),
          ),
        );
      }
    } catch (e) {
      _logError('init', e);
    }
    notifyListeners();
  }

  void _createBgmPlayer() {
    _bgmStateSub?.cancel();
    final player = AudioPlayer(playerId: 'castle_bgm_player');
    _bgmPlayer = player;
    _bgmStateSub = player.onPlayerStateChanged.listen((state) {
      final playing = state == PlayerState.playing;
      if (_isActuallyPlaying != playing) {
        _isActuallyPlaying = playing;
        notifyListeners();
      }
    });
  }

  /// Web tarayıcılarında kullanıcı ilk dokunuş/tıklama yaptığında çağrılır;
  /// bekleyen dünya müziğini güvenli kullanıcı etkileşimi içinde anında başlatır.
  Future<void> handleUserInteraction() async {
    final wasWaiting = !_hasUserGesture;
    _hasUserGesture = true;

    if (wasWaiting) {
      _gestureUnlockedAt = DateTime.now();
      notifyListeners();
    }

    if (_isMuted || _desiredWorld == null) return;
    if (_isActuallyPlaying && _playingWorld == _desiredWorld) return;
    if (_isStartingBgm) return;

    await playWorldMusic(_desiredWorld!, forceRestart: true);
  }

  /// İlgili dünyanın arka plan müziğini döngü halinde yumuşak geçişle çalar.
  Future<void> playWorldMusic(
    WorldId worldId, {
    bool forceRestart = false,
  }) async {
    _desiredWorld = worldId;

    // Web'de ilk kullanıcı etkileşimi gerçekleşmeden AudioContext'i askıda
    // kilitlememek için ilk dokunuşa kadar güvenli biçimde bekle.
    if (kIsWeb && !_hasUserGesture) {
      notifyListeners();
      return;
    }

    if (_isMuted) {
      _playingWorld = null;
      _isActuallyPlaying = false;
      notifyListeners();
      return;
    }

    // Aynı dünya zaten gerçekten çalıyorsa yalnızca ses seviyesini güncelle.
    if (!forceRestart &&
        _playingWorld == worldId &&
        _isActuallyPlaying &&
        _bgmPlayer?.state == PlayerState.playing) {
      await _applyCurrentVolume();
      return;
    }

    final token = ++_transitionToken;
    final wasPlayingOtherWorld =
        _isActuallyPlaying && _playingWorld != null && _playingWorld != worldId;
    final world = AppThemes.worldById(worldId);

    _isStartingBgm = true;
    try {
      if (_bgmPlayer == null) {
        _createBgmPlayer();
      }
      final player = _bgmPlayer;
      if (player == null) return;

      // Başka bir dünyanın müziği çalıyorsa yumuşakça kıs
      if (wasPlayingOtherWorld) {
        await _fadeBgmVolume(to: 0.0, steps: 5, stepDelayMs: 32, token: token);
        if (token != _transitionToken) return;
      }

      if (forceRestart || _playingWorld != null) {
        await player.stop();
      }
      await player.setReleaseMode(ReleaseMode.loop);

      final startVolume = wasPlayingOtherWorld ? 0.05 : _targetBgmVolume;
      _currentVolume = startVolume;

      await player.play(
        AssetSource(world.musicAsset),
        volume: startVolume,
      );

      if (token != _transitionToken) return;

      _playingWorld = worldId;
      _isActuallyPlaying = true;
      notifyListeners();

      if (wasPlayingOtherWorld && !_isMuted) {
        await _fadeBgmVolume(
          to: _targetBgmVolume,
          steps: 6,
          stepDelayMs: 38,
          token: token,
        );
      } else {
        await _applyCurrentVolume();
      }
    } catch (e) {
      _playingWorld = null;
      _isActuallyPlaying = false;
      _logError('playWorldMusic(${world.musicAsset})', e);
      notifyListeners();
    } finally {
      if (token == _transitionToken) {
        _isStartingBgm = false;
      }
    }
  }

  /// Masal ekranı açıldığında müziği `0.12`'ye kısar, çıkınca `0.40`'a döndürür.
  Future<void> setStoryDucking(bool isStoryOpen) async {
    if (_isStoryDucking == isStoryOpen) return;
    _isStoryDucking = isStoryOpen;
    final token = ++_transitionToken;
    try {
      if (_isMuted) {
        _currentVolume = 0.0;
        await _bgmPlayer?.setVolume(0.0);
      } else if (_isActuallyPlaying) {
        await _fadeBgmVolume(
          to: _targetBgmVolume,
          steps: 5,
          stepDelayMs: 38,
          token: token,
        );
      }
    } catch (e) {
      _logError('setStoryDucking', e);
    }
    notifyListeners();
  }

  /// Tüm müzik ve efekt seslerini açar / kapatır.
  Future<bool> toggleMute() async {
    final unlockedJustNow =
        _gestureUnlockedAt != null &&
        DateTime.now().difference(_gestureUnlockedAt!).inMilliseconds < 650;
    _hasUserGesture = true;

    // Web'de ilk tıklama doğrudan ses butonuna geldiyse sessize almak yerine
    // müziği başlat ve açık bırak.
    if (kIsWeb && !_isMuted && (unlockedJustNow || !_isActuallyPlaying) && _desiredWorld != null) {
      _gestureUnlockedAt = null;
      notifyListeners();
      if (!_isActuallyPlaying && !_isStartingBgm) {
        await playWorldMusic(_desiredWorld!, forceRestart: true);
      }
      return _isMuted;
    }

    _isMuted = !_isMuted;
    if (_isMuted) {
      _currentVolume = 0.0;
      try {
        await _bgmPlayer?.setVolume(0.0);
        await _bgmPlayer?.pause();
      } catch (e) {
        _logError('toggleMute(pause)', e);
      }
      _isActuallyPlaying = false;
    } else {
      if (_desiredWorld != null) {
        if (_playingWorld == _desiredWorld &&
            _bgmPlayer?.state == PlayerState.paused) {
          try {
            await _bgmPlayer?.setVolume(_targetBgmVolume);
            _currentVolume = _targetBgmVolume;
            await _bgmPlayer?.resume();
            _isActuallyPlaying = true;
          } catch (_) {
            await playWorldMusic(_desiredWorld!, forceRestart: true);
          }
        } else {
          await playWorldMusic(_desiredWorld!, forceRestart: true);
        }
      }
    }
    notifyListeners();
    return _isMuted;
  }

  Future<void> setMuted(bool muted) async {
    if (_isMuted == muted) return;
    await toggleMute();
  }

  Future<void> playDiamondSfx() => _playSfx(sfxDiamond, volume: 0.80);

  Future<void> playTrapDamageSfx() => _playSfx(sfxTrapDamage, volume: 0.85);

  Future<void> playLevelCompleteSfx() =>
      _playSfx(sfxLevelComplete, volume: 0.90);

  Future<void> _playSfx(String assetPath, {double volume = 0.8}) async {
    if (_isMuted) return;
    _hasUserGesture = true;
    try {
      final player = _sfxPlayer;
      if (player == null) return;
      await player.stop();
      await player.play(AssetSource(assetPath), volume: volume);
    } catch (e) {
      _logError('_playSfx($assetPath)', e);
    }
  }

  Future<void> _applyCurrentVolume() async {
    try {
      _currentVolume = _targetBgmVolume;
      await _bgmPlayer?.setVolume(_currentVolume);
    } catch (e) {
      _logError('_applyCurrentVolume', e);
    }
  }

  Future<void> _fadeBgmVolume({
    required double to,
    required int steps,
    required int stepDelayMs,
    required int token,
  }) async {
    final player = _bgmPlayer;
    if (player == null) return;
    final start = _currentVolume;
    for (int i = 1; i <= steps; i++) {
      if (token != _transitionToken) return;
      final value = start + (to - start) * (i / steps);
      _currentVolume = value.clamp(0.0, 1.0);
      try {
        await player.setVolume(_currentVolume);
      } catch (_) {
        return;
      }
      await Future<void>.delayed(Duration(milliseconds: stepDelayMs));
    }
  }

  void _logError(String context, Object error) {
    if (kDebugMode) {
      debugPrint('[AudioService] $context hatası: $error');
    }
  }

  @override
  void dispose() {
    _bgmStateSub?.cancel();
    try {
      _bgmPlayer?.dispose();
      _sfxPlayer?.dispose();
    } catch (_) {}
    super.dispose();
  }
}
