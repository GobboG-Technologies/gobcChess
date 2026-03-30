import 'package:audioplayers/audioplayers.dart';

class SoundService {
  static final AudioPlayer _player = AudioPlayer();

  static Future<void> playMove() async {
    await _player.play(AssetSource('sounds/move.mp3'));
  }

  static Future<void> playCapture() async {
    await _player.play(AssetSource('sounds/capture.mp3'));
  }

  static Future<void> playCheck() async {
    await _player.play(AssetSource('sounds/check.mp3'));
  }

  static Future<void> playGameOver() async {
    await _player.play(AssetSource('sounds/game_over.mp3'));
  }
}