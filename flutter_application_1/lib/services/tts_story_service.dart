import 'package:flutter/foundation.dart';
import 'package:flutter_tts/flutter_tts.dart';

/// Masal sesli okuma durumları.
enum TtsPlaybackState {
  idle,
  playing,
  paused,
  completed,
}

/// Türkçe (`tr-TR`) kadın masal anlatıcısı seçimi ve oynatma kontrolü sağlayan
/// `flutter_tts` sarmalayıcısı.
class TtsStoryService extends ChangeNotifier {
  FlutterTts? _tts;
  bool _initialized = false;

  TtsPlaybackState _state = TtsPlaybackState.idle;
  String _fullText = '';
  int _spokenOffset = 0;
  String? _selectedVoiceName;

  TtsPlaybackState get state => _state;
  bool get isPlaying => _state == TtsPlaybackState.playing;
  bool get isPaused => _state == TtsPlaybackState.paused;
  String? get selectedVoiceName => _selectedVoiceName;

  Future<void> init() async {
    if (_initialized) return;
    _initialized = true;
    try {
      final tts = FlutterTts();
      _tts = tts;

      await tts.setLanguage('tr-TR');
      await tts.setSpeechRate(0.45);
      await tts.setPitch(1.10);
      await tts.setVolume(1.0);

      await _selectTurkishFemaleVoice(tts);

      tts.setStartHandler(() {
        _state = TtsPlaybackState.playing;
        notifyListeners();
      });

      tts.setCompletionHandler(() {
        _spokenOffset = _fullText.length;
        _state = TtsPlaybackState.completed;
        notifyListeners();
      });

      tts.setCancelHandler(() {
        if (_state != TtsPlaybackState.paused) {
          _state = TtsPlaybackState.idle;
          notifyListeners();
        }
      });

      tts.setPauseHandler(() {
        _state = TtsPlaybackState.paused;
        notifyListeners();
      });

      tts.setContinueHandler(() {
        _state = TtsPlaybackState.playing;
        notifyListeners();
      });

      tts.setErrorHandler((_) {
        _state = TtsPlaybackState.idle;
        notifyListeners();
      });

      tts.setProgressHandler((text, start, end, word) {
        if (_fullText.isNotEmpty && start >= 0) {
          final baseIndex = _fullText.length - text.length;
          _spokenOffset = (baseIndex + start).clamp(0, _fullText.length);
        }
      });
    } catch (_) {
      // TTS eklentisinin desteklenmediği test ortamlarında çökmeden devam et.
    }
  }

  /// Cihazdaki sesleri tarayarak Türkçe kadın masal anlatıcısını otomatik seçer.
  Future<void> _selectTurkishFemaleVoice(FlutterTts tts) async {
    try {
      final dynamic rawVoices = await tts.getVoices;
      if (rawVoices is! List) return;

      Map<String, String>? bestVoice;
      int bestScore = -1;

      const femaleHints = [
        'female',
        'yelda',
        'tr-tr-x-mfm',
        'tr-tr-x-ama',
        'seda',
        'filiz',
        'emel',
        'ayse',
        'zeynep',
        'defne',
        'woman',
        'f00',
        'f01',
      ];
      const maleHints = [
        'male',
        'cem',
        'tolga',
        'ahmet',
        'tr-tr-x-tmc',
        'tr-tr-x-efu',
      ];

      for (final item in rawVoices) {
        if (item is! Map) continue;
        final name = (item['name'] ?? '').toString();
        final locale = (item['locale'] ?? '').toString();
        final gender = (item['gender'] ?? '').toString();

        final lowerLocale = locale.toLowerCase();
        final lowerName = name.toLowerCase();
        final lowerGender = gender.toLowerCase();

        final isTurkish =
            lowerLocale.startsWith('tr') ||
            lowerLocale.contains('tr-tr') ||
            lowerLocale.contains('tr_tr') ||
            lowerName.contains('tr-tr') ||
            lowerName.contains('turkish');

        if (!isTurkish) continue;

        int score = 10;
        if (lowerGender.contains('female')) score += 60;
        for (final hint in femaleHints) {
          if (lowerName.contains(hint)) score += 35;
        }
        for (final hint in maleHints) {
          if (lowerName.contains(hint) || lowerGender == 'male') {
            score -= 40;
          }
        }
        if (lowerName.contains('neural') ||
            lowerName.contains('wavenet') ||
            lowerName.contains('natural') ||
            lowerName.contains('network')) {
          score += 15;
        }

        if (score > bestScore) {
          bestScore = score;
          bestVoice = {'name': name, 'locale': locale};
        }
      }

      if (bestVoice != null) {
        _selectedVoiceName = bestVoice['name'];
        await tts.setVoice(bestVoice);
      }
    } catch (_) {
      // Ses listesi okunamazsa varsayılan tr-TR sesi kullanılır.
    }
  }

  Future<void> speak(String text) async {
    await init();
    _fullText = text;
    _spokenOffset = 0;
    try {
      await _tts?.stop();
      await _tts?.setLanguage('tr-TR');
      await _tts?.setSpeechRate(0.45);
      await _tts?.setPitch(1.10);
      _state = TtsPlaybackState.playing;
      notifyListeners();
      await _tts?.speak(text);
    } catch (_) {
      _state = TtsPlaybackState.idle;
      notifyListeners();
    }
  }

  Future<void> pause() async {
    if (_state != TtsPlaybackState.playing) return;
    _state = TtsPlaybackState.paused;
    notifyListeners();
    try {
      final result = await _tts?.pause();
      // Bazı Android/Windows motorlarında pause desteklenmiyorsa stop + offset
      if (result == 0) {
        await _tts?.stop();
      }
    } catch (_) {
      try {
        await _tts?.stop();
      } catch (_) {}
    }
  }

  Future<void> resume() async {
    if (_state != TtsPlaybackState.paused || _fullText.isEmpty) return;
    final startIdx = _spokenOffset.clamp(0, _fullText.length);
    final remaining = _fullText.substring(startIdx).trim();
    final chunk = remaining.isEmpty ? _fullText : remaining;
    try {
      await _tts?.stop();
      _state = TtsPlaybackState.playing;
      notifyListeners();
      await _tts?.speak(chunk);
    } catch (_) {
      _state = TtsPlaybackState.idle;
      notifyListeners();
    }
  }

  Future<void> replay() async {
    if (_fullText.isEmpty) return;
    await speak(_fullText);
  }

  Future<void> stop() async {
    _state = TtsPlaybackState.idle;
    notifyListeners();
    try {
      await _tts?.stop();
    } catch (_) {}
  }

  @override
  void dispose() {
    try {
      _tts?.stop();
    } catch (_) {}
    super.dispose();
  }
}
