import 'package:audioplayers/audioplayers.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AppSound {
  static final AppSound _instance = AppSound._internal();
  factory AppSound() => _instance;

  AppSound._internal();

  static const String _prefKey = 'upad_sound_enabled';
  bool _enabled = true;
  bool get isEnabled => _enabled;

  AudioPlayer? _player;

  Future<void> init() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      _enabled = prefs.getBool(_prefKey) ?? true;

      // Configurar modo de baja latencia y mezcla con música del usuario
      await AudioPlayer.global.setAudioContext(
        AudioContext(
          android: const AudioContextAndroid(
            isSpeakerphoneOn: false,
            stayAwake: false,
            contentType: AndroidContentType.sonification,
            usageType: AndroidUsageType.assistanceSonification,
            audioFocus: AndroidAudioFocus.none,
          ),
          iOS: AudioContextIOS(
            category: AVAudioSessionCategory.ambient,
            options: const {
              AVAudioSessionOptions.mixWithOthers,
            },
          ),
        ),
      );

      _player = AudioPlayer();
      await _player?.setPlayerMode(PlayerMode.lowLatency);
      await _player?.setVolume(0.4);
    } catch (_) {}
  }

  Future<void> setEnabled(bool enabled) async {
    _enabled = enabled;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_prefKey, enabled);
    } catch (_) {}
  }

  Future<void> _playSound(String assetName) async {
    if (!_enabled) return;
    try {
      if (_player == null) {
        _player = AudioPlayer();
        await _player?.setPlayerMode(PlayerMode.lowLatency);
        await _player?.setVolume(0.4);
      }
      await _player?.stop();
      await _player?.play(AssetSource('sounds/$assetName'), volume: 0.4);
    } catch (_) {}
  }

  void playTap() => _playSound('tap_soft.wav');
  void playSuccess() => _playSound('success.wav');
  void playWater() => _playSound('water.wav');
  void playFocusStart() => _playSound('focus_start.wav');
  void playFocusEnd() => _playSound('focus_end.wav');
  void playLevelUp() => _playSound('level_up.wav');
}
