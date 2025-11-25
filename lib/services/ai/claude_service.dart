import 'dart:convert';
import 'package:http/http.dart' as http;

class ClaudeService {
  static const _endpoint = 'https://api.anthropic.com/v1/messages';
  static const _model = 'claude-3-haiku-20240307';

  static String? get _apiKey =>
      const String.fromEnvironment('ANTHROPIC_API_KEY');

  static bool get isConfigured => (_apiKey != null && _apiKey!.isNotEmpty);

  static Future<String> generate({required String prompt}) async {
    if (!isConfigured) {
      return '[AI disabled] $prompt';
    }
    try {
      final resp = await http.post(
        Uri.parse(_endpoint),
        headers: {
          'x-api-key': _apiKey!,
          'content-type': 'application/json',
          'anthropic-version': '2023-06-01',
        },
        body: jsonEncode({
          'model': _model,
          'max_tokens': 256,
          'messages': [
            {
              'role': 'user',
              'content': prompt,
            }
          ]
        }),
      );
      if (resp.statusCode == 200) {
        final data = jsonDecode(resp.body);
        final content = data['content'];
        if (content is List && content.isNotEmpty) {
          final first = content.first;
          if (first is Map && first['text'] is String) {
            return first['text'];
          }
        }
        return '[Unexpected response]';
      } else {
        return '[Error ${resp.statusCode}] ${resp.body.substring(0, resp.body.length > 120 ? 120 : resp.body.length)}';
      }
    } catch (e) {
      return '[Network error] $e';
    }
  }
}
