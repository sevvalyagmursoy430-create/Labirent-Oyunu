import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Açılan leveller, yıldızlar ve kullanıcı tercihlerinin kalıcı yönetimi.
class ProgressService extends ChangeNotifier {
  static const String _keyUnlockedLevel = 'unlocked_level_v1';
  static const String _keyMuted = 'audio_muted_v1';
  static const String _keyUseJoystick = 'use_joystick_v1';
  static const String _keyCompletedPrefix = 'level_stars_';

  SharedPreferences? _prefs;

  int _unlockedLevel = 1;
  int? _recentlyUnlockedLevel;
  bool _isMuted = false;
  bool _useJoystick = true;
  final Map<int, int> _levelStars = {};

  int get unlockedLevel => _unlockedLevel;
  int? get recentlyUnlockedLevel => _recentlyUnlockedLevel;
  bool get isMuted => _isMuted;
  bool get useJoystick => _useJoystick;

  int get totalStars => _levelStars.values.fold(0, (a, b) => a + b);
  int get completedCount => _levelStars.length;

  Future<void> init() async {
    try {
      _prefs = await SharedPreferences.getInstance();
      _unlockedLevel = (_prefs?.getInt(_keyUnlockedLevel) ?? 1).clamp(1, 40);
      _isMuted = _prefs?.getBool(_keyMuted) ?? false;
      _useJoystick = _prefs?.getBool(_keyUseJoystick) ?? true;
      _levelStars.clear();
      for (int i = 1; i <= 40; i++) {
        final stars = _prefs?.getInt('$_keyCompletedPrefix$i');
        if (stars != null && stars > 0) {
          _levelStars[i] = stars.clamp(1, 3);
        }
      }
    } catch (_) {
      // Test veya kısıtlı ortamlarda varsayılan değerlerle güvenle devam et.
    }
    notifyListeners();
  }

  bool isLevelUnlocked(int levelNumber) => levelNumber <= _unlockedLevel;

  bool isLevelCompleted(int levelNumber) => _levelStars.containsKey(levelNumber);

  int starsForLevel(int levelNumber) => _levelStars[levelNumber] ?? 0;

  bool isStoryUnlocked(int milestoneLevel) => isLevelCompleted(milestoneLevel);

  int completedCountInWorld(int worldIndex) {
    final start = worldIndex * 10 + 1;
    final end = start + 9;
    int count = 0;
    for (int l = start; l <= end; l++) {
      if (isLevelCompleted(l)) count++;
    }
    return count;
  }

  /// Bölüm tamamlandığında yıldızı kaydeder ve bir sonraki şato kapısını açar.
  Future<bool> completeLevel(int levelNumber, int stars) async {
    final safeStars = stars.clamp(1, 3);
    final prevStars = _levelStars[levelNumber] ?? 0;
    if (safeStars > prevStars) {
      _levelStars[levelNumber] = safeStars;
      await _saveInt('$_keyCompletedPrefix$levelNumber', safeStars);
    }

    bool unlockedNewDoor = false;
    if (levelNumber >= _unlockedLevel && levelNumber < 40) {
      _unlockedLevel = levelNumber + 1;
      _recentlyUnlockedLevel = _unlockedLevel;
      unlockedNewDoor = true;
      await _saveInt(_keyUnlockedLevel, _unlockedLevel);
    }

    notifyListeners();
    return unlockedNewDoor;
  }

  void clearRecentlyUnlockedHighlight() {
    if (_recentlyUnlockedLevel != null) {
      _recentlyUnlockedLevel = null;
      notifyListeners();
    }
  }

  Future<void> setMuted(bool muted) async {
    if (_isMuted == muted) return;
    _isMuted = muted;
    await _saveBool(_keyMuted, muted);
    notifyListeners();
  }

  Future<void> setUseJoystick(bool value) async {
    if (_useJoystick == value) return;
    _useJoystick = value;
    await _saveBool(_keyUseJoystick, value);
    notifyListeners();
  }

  Future<void> _saveInt(String key, int value) async {
    try {
      await _prefs?.setInt(key, value);
    } catch (_) {}
  }

  Future<void> _saveBool(String key, bool value) async {
    try {
      await _prefs?.setBool(key, value);
    } catch (_) {}
  }
}
