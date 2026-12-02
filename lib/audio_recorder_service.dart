import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:http/http.dart' as http;
import 'package:path/path.dart' as p;
import 'package:record/record.dart';

/// Thin wrapper around [AudioRecorder] that always hands back the recorded
/// clip as bytes, hiding the web (blob URL) vs native (file path)
/// difference from callers.
class AudioRecorderService {
  // Created lazily: constructing an AudioRecorder immediately talks to a
  // platform channel, which would fire (and fail) in widget tests that never
  // touch voice capture.
  AudioRecorder? _recorder;
  AudioRecorder get _rec => _recorder ??= AudioRecorder();

  /// Starts recording. By default captures WAV (container + header), which
  /// `provider: 'whisper'` decodes via ffmpeg. Pass [rawPcm16Mono] when the
  /// clip will be sent with `provider: 'transcribe'`: Amazon Transcribe
  /// streaming doesn't decode containers, so it needs headerless 16-bit PCM
  /// mono audio at 16kHz — the `record` package's AudioWorklet (web) / native
  /// encoder resamples and remixes to that format directly.
  Future<void> start({bool rawPcm16Mono = false}) async {
    if (!await _rec.hasPermission()) {
      throw StateError('Microphone permission was not granted.');
    }
    final extension = rawPcm16Mono ? 'pcm' : 'wav';
    final path = kIsWeb
        ? 'recording.$extension'
        : p.join(Directory.systemTemp.path, 'policy_voice_${DateTime.now().microsecondsSinceEpoch}.$extension');
    final config = rawPcm16Mono
        ? const RecordConfig(encoder: AudioEncoder.pcm16bits, sampleRate: 16000, numChannels: 1)
        : const RecordConfig(encoder: AudioEncoder.wav);
    await _rec.start(config, path: path);
  }

  Future<bool> isRecording() => _rec.isRecording();

  Future<Uint8List> stop() async {
    final path = await _rec.stop();
    if (path == null) {
      throw StateError('Recording stopped with no output.');
    }
    if (kIsWeb) {
      final response = await http.get(Uri.parse(path));
      return response.bodyBytes;
    }
    return File(path).readAsBytes();
  }

  Future<void> cancel() => _rec.cancel();

  Future<void> dispose() async {
    if (_recorder != null) await _rec.dispose();
  }

  /// Wraps headerless 16-bit PCM mono samples (as produced by
  /// `start(rawPcm16Mono: true)`) in a canonical WAV header so they can be
  /// handed to a media player for preview. The bytes sent to the
  /// `transcribe` provider must stay unwrapped — only call this for
  /// playback.
  static Uint8List wrapPcm16MonoAsWav(Uint8List pcm, {int sampleRate = 16000}) {
    const bitsPerSample = 16;
    const numChannels = 1;
    final byteRate = sampleRate * numChannels * bitsPerSample ~/ 8;
    final blockAlign = numChannels * bitsPerSample ~/ 8;
    final header = ByteData(44);
    void writeString(int offset, String value) {
      for (var i = 0; i < value.length; i++) {
        header.setUint8(offset + i, value.codeUnitAt(i));
      }
    }

    writeString(0, 'RIFF');
    header.setUint32(4, 36 + pcm.length, Endian.little);
    writeString(8, 'WAVE');
    writeString(12, 'fmt ');
    header.setUint32(16, 16, Endian.little);
    header.setUint16(20, 1, Endian.little); // PCM
    header.setUint16(22, numChannels, Endian.little);
    header.setUint32(24, sampleRate, Endian.little);
    header.setUint32(28, byteRate, Endian.little);
    header.setUint16(32, blockAlign, Endian.little);
    header.setUint16(34, bitsPerSample, Endian.little);
    writeString(36, 'data');
    header.setUint32(40, pcm.length, Endian.little);

    return Uint8List(44 + pcm.length)
      ..setRange(0, 44, header.buffer.asUint8List())
      ..setRange(44, 44 + pcm.length, pcm);
  }
}
