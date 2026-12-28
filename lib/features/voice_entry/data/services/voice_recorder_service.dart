import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/foundation.dart' show debugPrint;
import 'package:path_provider/path_provider.dart';
import 'package:record/record.dart';

/// An error whose message can be shown to the shopkeeper as it is.
class VoiceException implements Exception {
  final String message;
  const VoiceException(this.message);
}

class VoiceRecorderService {
  final AudioRecorder _recorder = AudioRecorder();

  Future<void> start() async {
    if (!await _recorder.hasPermission()) {
      throw const VoiceException(
        'Microphone permission is off. Allow it in phone Settings, then try again.',
      );
    }
    final dir = await getTemporaryDirectory();
    await _recorder.start(
      const RecordConfig(
        encoder: AudioEncoder.wav,
        sampleRate: 16000,
        numChannels: 1,
        autoGain: true,
      ),
      path: '${dir.path}/voice_entry.wav',
    );
  }

  Future<Uint8List> stop() async {
    final path = await _recorder.stop();
    if (path == null) {
      throw const VoiceException('Recording failed. Please try again.');
    }
    final file = File(path);
    final bytes = await file.readAsBytes();
    await file.delete();

    final peak = _loudest(bytes);
    debugPrint('VOICE CHECK: ${bytes.length} bytes, loudest $peak');

    // 16 kHz mono 16-bit audio is 32,000 bytes per second.
    if (bytes.length < 32000) {
      throw const VoiceException(
        'Recording was too short. Speak a full sentence.',
      );
    }
    if (peak < 50) {
      throw const VoiceException(
        'No sound was heard. Check the microphone and speak closer to it.',
      );
    }
    return bytes;
  }

  int _loudest(Uint8List bytes) {
    final data = ByteData.sublistView(bytes);
    var peak = 0;
    // Skip the 44-byte WAV header.
    for (var i = 44; i + 1 < bytes.length; i += 2) {
      final value = data.getInt16(i, Endian.little).abs();
      if (value > peak) peak = value;
    }
    return peak;
  }

  Future<void> dispose() => _recorder.dispose();
}