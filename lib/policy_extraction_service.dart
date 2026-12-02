import 'dart:convert';

import 'package:http/http.dart' as http;

class ExtractionException implements Exception {
  ExtractionException(this.message);
  final String message;

  @override
  String toString() => message;
}

/// Default extraction instructions for the policy holder / insured person
/// voice form. Other screens can pass their own `instructions` to
/// [PolicyExtractionService] to extract a different field schema.
const defaultPolicyExtractionInstructions = '''
You extract insurance policy form data from a spoken transcript. The
transcript may be in English, Japanese, or a mix of both.

Return ONLY a JSON object with exactly these keys (use null for anything not
mentioned in the transcript):
- policyNumber (string or null)
- holderName (string or null): the policy holder's full name, in the same language/script it was spoken
- holderEmail (string or null)
- holderPhone (string or null)
- holderAddress (string or null): in the same language/script it was spoken
- holderDob (string or null): policy holder's date of birth normalized to YYYY-MM-DD, regardless of how the date was spoken (including Japanese era/format like "1990年1月1日")
- insuredName (string or null): the insured person's full name, in the same language/script it was spoken
- insuredRelationship (string or null): normalize to exactly one of "Self", "Spouse", "Child", "Parent", "Other" even if spoken in Japanese (e.g. 本人->Self, 配偶者->Spouse, 子->Child, 親->Parent)
- insuredDob (string or null): insured person's date of birth normalized to YYYY-MM-DD
- insuredGender (string or null): normalize to exactly one of "Male", "Female", "Other" even if spoken in Japanese (e.g. 男性->Male, 女性->Female)

Do not include any text other than the JSON object.

Transcript:
''';

/// Calls the voice-bot-spring `/api/v1/chat` endpoint (a Spring Boot gateway)
/// to extract structured policy form fields from a transcript. `provider`
/// defaults to `openai` (chat via Bedrock's OpenAI-compatible gateway);
/// pass `null` to use the gateway's own configured default instead.
class PolicyExtractionService {
  PolicyExtractionService({
    this.baseUrl = 'http://localhost:8080',
    this.model,
    this.provider = 'openai',
    String? instructions,
  }) : instructions = instructions ?? defaultPolicyExtractionInstructions;

  final String baseUrl;

  /// Overrides the backend's default chat model, if set.
  final String? model;

  /// Selects the chat provider (`openai`, `ollama`, ...); omit to use the
  /// gateway's configured default.
  final String? provider;

  /// The extraction prompt prepended to the transcript; defaults to the
  /// policy holder / insured person field schema.
  final String instructions;

  Future<Map<String, dynamic>> extractFields(String transcript) async {
    final uri = Uri.parse('$baseUrl/api/v1/chat');

    http.Response response;
    try {
      response = await http.post(
        uri,
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'message': '$instructions$transcript',
          if (model != null) 'model': model,
          if (provider != null) 'provider': provider,
        }),
      );
    } catch (e) {
      throw ExtractionException(
        'Could not reach the voice-bot-spring gateway at $baseUrl: $e',
      );
    }

    if (response.statusCode != 200) {
      throw ExtractionException(
        'Field extraction failed (HTTP ${response.statusCode}): ${_errorDetail(response.body)}',
      );
    }

    final decoded = jsonDecode(response.body) as Map<String, dynamic>;
    final reply = decoded['reply'];
    if (reply is! String) {
      throw ExtractionException(
        'voice-bot-api response did not contain a reply.',
      );
    }

    return _extractJsonObject(reply);
  }

  Map<String, dynamic> _extractJsonObject(String reply) {
    final start = reply.indexOf('{');
    final end = reply.lastIndexOf('}');
    if (start == -1 || end == -1 || end < start) {
      throw ExtractionException(
        'Could not find a JSON object in the model reply: $reply',
      );
    }
    try {
      return jsonDecode(reply.substring(start, end + 1))
          as Map<String, dynamic>;
    } catch (e) {
      throw ExtractionException('Could not parse extracted fields as JSON: $e');
    }
  }

  String _errorDetail(String body) {
    try {
      final decoded = jsonDecode(body);
      if (decoded is Map && decoded['detail'] != null) {
        return decoded['detail'].toString();
      }
    } catch (_) {
      // Not JSON; fall through to the raw body.
    }
    return body;
  }
}
