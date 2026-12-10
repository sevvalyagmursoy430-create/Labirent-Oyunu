import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';

import '../models/world_theme_data.dart';
import '../themes/app_themes.dart';

/// Dünya müzikleri (loop, volume: 0.4, masal ekranında 0.12) ve sentezlenen
/// 3 ses efektini (`elmas_kazan.wav`, `tuzak_hasar.wav`, `bolum_bitti.wav`)
/// çökme riskine karşı tam `try-catch` korumasıyla yöneten ses servisi.
class AudioService extends ChangeNotifier {
  static const double normalBgmVolume = 0.40;
  static const double storyDuckingVolume = 0.12;

  static const String sfxDiamond = 'sesler/elmas_kazan.wav';
  static const String sfxTrapDamage = 'sesler/tuzak_hasar.wav';
  static const String sfxLevelComplete = 'sesler/bolum_bitti.wav';

  AudioPlayer? _bgmPlayer;
  AudioPlayer? _sfxPlayer;

  WorldId? _currentWorld;
  bool _isMuted = false;
  bool _isStoryDucking = false;
  double _currentVolume = normalBgmVolume;
  int _transitionToken = 0;

  bool get isMuted => _isMuted;
  WorldId? get currentWorld => _currentWorld;
  bool get isStoryDucking => _isStoryDucking;

  double get _targetBgmVolume {
    if (_isMuted) return 0.0;
    return _isStoryDucking ? storyDuckingVolume : normalBgmVolume;
  }

  Future<void> init({bool initialMuted = false}) async {
    _isMuted = initialMuted;
    try {
      _bgmPlayer = AudioPlayer(playerId: 'castle_bgm_player');
      _sfxPlayer = AudioPlayer(playerId: 'castle_sfx_player');
      await _bgmPlayer?.setReleaseMode(ReleaseMode.loop);
      await _sfxPlayer?.setReleaseMode(ReleaseMode.stop);
      await _bgmPlayer?.setVolume(_targetBgmVolume);
    } catch (_) {
      // Ses eklentisinin mevcut olmadığı test/ortamlarda sessizce devam et.
    }
    notifyListeners();
  }

  /// İlgili dünyanın arka plan müziğini döngü halinde yumuşak geçişle çalar.
  Future<void> playWorldMusic(WorldId worldId) async {
    if (_currentWorld == worldId) {
      await _applyCurrentVolume();
      return;
    }

    final token = ++_transitionToken;
    final previousWorld = _currentWorld;
    _currentWorld = worldId;
    final world = AppThemes.worldById(worldId);

    try {
      final player = _bgmPlayer;
      if (player == null) return;

      // Önceki dünya müziği çalıyorsa yumuşakça kıs
      if (previousWorld != null && !_isMuted) {
        await _fadeBgmVolume(to: 0.0, steps: 5, stepDelayMs: 35, token: token);
        if (token != _transitionToken) return;
      }

      await player.stop();
      await player.setReleaseMode(ReleaseMode.loop);
      await player.setVolume(_isMuted ? 0.0 : 0.04);
      await player.play(AssetSource(world.musicAsset));

      if (token != _transitionToken) return;
      if (!_isMuted) {
        await _fadeBgmVolume(
          to: _targetBgmVolume,
          steps: 6,
          stepDelayMs: 40,
          token: token,
        );
      } else {
        _currentVolume = 0.0;
        await player.setVolume(0.0);
      }
    } catch (_) {
      // Ses dosyası yüklenemezse sessizce yakala, uygulama çökmesin.
    }
  }

  /// Masal ekranı açıldığında müziği `0.12`'ye kısar, çıkınca `0.40`'a döndürür.
  Future<void> setStoryDucking(bool isStoryOpen) async {
    if (_isStoryDucking == isStoryOpen) return;
    _isStoryDucking = isStoryOpen;
    final token = ++_transitionToken;
    try {
      if (_isMuted) {
        await _bgmPlayer?.setVolume(0.0);
        _currentVolume = 0.0;
      } else {
        await _fadeBgmVolume(
          to: _targetBgmVolume,
          steps: 5,
          stepDelayMs: 40,
          token: token,
        );
      }
    } catch (_) {}
    notifyListeners();
  }

  /// Tüm müzik ve efekt seslerini açar / kapatır.
  Future<bool> toggleMute() async {
    _isMuted = !_isMuted;
    await _applyCurrentVolume();
    notifyListeners();
    return _isMuted;
  }

  Future<void> setMuted(bool muted) async {
    if (_isMuted == muted) return;
    _isMuted = muted;
    await _applyCurrentVolume();
    notifyListeners();
  }

  Future<void> playDiamondSfx() => _playSfx(sfxDiamond, volume: 0.80);

  Future<void> playTrapDamageSfx() => _playSfx(sfxTrapDamage, volume: 0.85);

  Future<void> playLevelCompleteSfx() =>
      _playSfx(sfxLevelComplete, volume: 0.90);

  Future<void> _playSfx(String assetPath, {double volume = 0.8}) async {
    if (_isMuted) return;
    try {
      final player = _sfxPlayer;
      if (player == null) return;
      await player.stop();
      await player.setVolume(volume);
      await player.play(AssetSource(assetPath));
    } catch (_) {
      // Hata durumunda sessizce devam et.
    }
  }

  Future<void> _applyCurrentVolume() async {
    try {
      _currentVolume = _targetBgmVolume;
      await _bgmPlayer?.setVolume(_currentVolume);
    } catch (_) {}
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

  @override
  void dispose() {
    try {
      _bgmPlayer?.dispose();
      _sfxPlayer?.dispose();
    } catch (_) {}
    super.dispose();
  }
}
