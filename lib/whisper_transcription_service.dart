import 'dart:convert';
import 'dart:typed_data';

import 'package:http/http.dart' as http;

class TranscriptionException implements Exception {
  TranscriptionException(this.message);
  final String message;

  @override
  String toString() => message;
}

/// Calls the voice-bot-spring `/api/v1/transcribe` endpoint (a Spring Boot
/// gateway) to transcribe recorded audio to text.
///
/// `provider` selects the STT backend: `transcribe` (Amazon Transcribe
/// streaming) or `whisper` (proxied to the local voice-bot-api, which
/// decodes a WAV container via ffmpeg). Transcribe streaming expects
/// headerless raw 16-bit PCM mono audio at 16kHz and does not decode
/// containers, so callers must also record with
/// `AudioRecorderService.start(rawPcm16Mono: true)` when using this
/// provider — the two pages in this app already key that off this field.
class WhisperTranscriptionService {
  WhisperTranscriptionService({
    this.endpoint = 'http://localhost:8080/api/v1/transcribe',
    this.provider = 'transcribe',
  });

  final String endpoint;
  final String? provider;

  Future<String> transcribe(Uint8List audioBytes) async {
    final uri = Uri.parse(endpoint).replace(
      queryParameters: provider == null ? null : {'provider': provider},
    );

    final request = http.MultipartRequest('POST', uri)
      ..files.add(
        http.MultipartFile.fromBytes('audio_file', audioBytes, filename: 'recording.wav'),
      );

    http.StreamedResponse streamed;
    try {
      streamed = await request.send();
    } catch (e) {
      throw TranscriptionException('Could not reach the voice-bot-spring gateway at $endpoint: $e');
    }
    final response = await http.Response.fromStream(streamed);

    if (response.statusCode != 200) {
      throw TranscriptionException(
        'Transcription failed (HTTP ${response.statusCode}): ${_errorDetail(response.body)}',
      );
    }

    final decoded = jsonDecode(response.body);
    if (decoded is Map && decoded['text'] is String) {
      return (decoded['text'] as String).trim();
    }
    throw TranscriptionException('Unexpected transcription response: ${response.body}');
  }

  String _errorDetail(String body) {
    try {
      final decoded = jsonDecode(body);
      if (decoded is Map && decoded['detail'] != null) return decoded['detail'].toString();
    } catch (_) {
      // Not JSON; fall through to the raw body.
    }
    return body;
  }
}
