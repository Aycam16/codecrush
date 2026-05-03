import 'dart:async';
import 'dart:math';
import 'dart:typed_data';

import 'package:audioplayers/audioplayers.dart';

class GameAudioManager {
  GameAudioManager._() {
    _player = AudioPlayer();
    _player.setReleaseMode(ReleaseMode.loop);
    _audioBytes = _buildWaveData();
  }

  static final GameAudioManager instance = GameAudioManager._();

  late final AudioPlayer _player;
  late final Uint8List _audioBytes;
  bool _isPlaying = false;

  Future<void> play(double volume) async {
    if (volume <= 0) {
      await stop();
      return;
    }

    if (!_isPlaying) {
      await _player.play(
        BytesSource(_audioBytes, mimeType: 'audio/wav'),
        volume: volume,
      );
      _isPlaying = true;
      return;
    }

    await _player.setVolume(volume);
  }

  Future<void> stop() async {
    if (!_isPlaying) return;
    await _player.stop();
    _isPlaying = false;
  }

  Future<void> setVolume(double volume) async {
    if (volume <= 0) {
      await stop();
      return;
    }

    await _player.setVolume(volume);
  }

  Uint8List _buildWaveData() {
    const sampleRate = 44100;
    const durationSeconds = 4;
    const channels = 1;
    const bitsPerSample = 16;
    final sampleCount = sampleRate * durationSeconds;
    final byteRate = sampleRate * channels * bitsPerSample ~/ 8;
    final blockAlign = channels * bitsPerSample ~/ 8;
    final dataLength = sampleCount * blockAlign;
    final totalLength = 44 + dataLength;

    final bytes = Uint8List(totalLength);
    final buffer = ByteData.view(bytes.buffer);

    buffer.setUint32(0, 0x52494646, Endian.little); // RIFF
    buffer.setUint32(4, 36 + dataLength, Endian.little);
    buffer.setUint32(8, 0x57415645, Endian.little); // WAVE
    buffer.setUint32(12, 0x666d7420, Endian.little); // fmt 
    buffer.setUint32(16, 16, Endian.little); // subchunk1 size
    buffer.setUint16(20, 1, Endian.little); // audio format PCM
    buffer.setUint16(22, channels, Endian.little);
    buffer.setUint32(24, sampleRate, Endian.little);
    buffer.setUint32(28, byteRate, Endian.little);
    buffer.setUint16(32, blockAlign, Endian.little);
    buffer.setUint16(34, bitsPerSample, Endian.little);
    buffer.setUint32(36, 0x64617461, Endian.little); // data
    buffer.setUint32(40, dataLength, Endian.little);

    for (var i = 0; i < sampleCount; i++) {
      final t = i / sampleRate;
      final note = sin(2 * pi * 220 * t) * 0.8 +
          sin(2 * pi * 330 * t) * 0.5 +
          sin(2 * pi * 440 * t) * 0.4;
      final value = (note * 32767).clamp(-32767, 32767).toInt();
      buffer.setInt16(44 + i * 2, value, Endian.little);
    }

    return bytes;
  }
}
