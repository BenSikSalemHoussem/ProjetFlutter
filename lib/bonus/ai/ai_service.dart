import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../../features/menu/models/meal.dart';
import 'ai_prompt.dart';
import 'gemini_key.dart';
import 'keyword_match.dart';

class AiSuggestion {
  const AiSuggestion(this.mealId, this.reason);
  final String mealId;
  final String reason;
}

class AiAnswer {
  const AiAnswer(this.suggestions, {required this.fromFallback});
  final List<AiSuggestion> suggestions;

  /// True when Gemini failed and the keyword match was used.
  final bool fromFallback;
}

/// Bonus B2: the app calls the Gemini REST API directly with the menu it
/// already reads from Firestore (MenuProvider), then keeps only real dishes.
class AiService {
  AiService({http.Client? client, String apiKey = geminiApiKey, Duration retryDelay = const Duration(milliseconds: 1500)})
      : _client = client ?? http.Client(),
        _apiKey = apiKey,
        _retryDelay = retryDelay;

  final http.Client _client;
  final String _apiKey;
  final Duration _retryDelay;

  static const model = 'gemini-flash-lite-latest';
  static const timeout = Duration(seconds: 15);
  static const maxSuggestions = 3;

  /// [meals]: the available meals. Never throws: falls back to keywords.
  Future<AiAnswer> ask({required String text, required String locale, required List<Meal> meals}) async {
    try {
      List<dynamic> raw;
      try {
        raw = await askGemini(text, locale, meals);
      } on GeminiBusy {
        // The free tier is sometimes "overloaded" (503) or rate limited (429)
        // for a moment: one more try before the keyword fallback.
        await Future<void>.delayed(_retryDelay);
        raw = await askGemini(text, locale, meals);
      }
      final suggestions = filterSuggestions(raw, meals);
      if (suggestions.isNotEmpty) return AiAnswer(suggestions, fromFallback: false);
    } catch (e) {
      debugPrint('Gemini failed, keyword fallback: $e');
    }
    return AiAnswer(KeywordMatch.match(text, meals, locale), fromFallback: true);
  }

  /// One Gemini call with JSON output; returns the raw `suggestions` list.
  Future<List<dynamic>> askGemini(String text, String locale, List<Meal> meals) async {
    if (_apiKey.isEmpty) throw StateError('no Gemini key');
    final res = await _client
        .post(
          Uri.parse('https://generativelanguage.googleapis.com/v1beta/models/$model:generateContent'),
          headers: {'Content-Type': 'application/json', 'x-goog-api-key': _apiKey},
          body: jsonEncode({
            'systemInstruction': {
              'parts': [
                {'text': AiPrompt.system(locale)},
              ],
            },
            'contents': [
              {
                'role': 'user',
                'parts': [
                  {'text': 'Menu: ${AiPrompt.menu(meals, locale)}\n\nCustomer: ${text.trim()}'},
                ],
              },
            ],
            'generationConfig': {
              'responseMimeType': 'application/json',
              'responseSchema': AiPrompt.responseSchema,
              'temperature': 0.4,
            },
          }),
        )
        .timeout(timeout);
    if (res.statusCode == 503 || res.statusCode == 429) throw GeminiBusy(res.statusCode);
    if (res.statusCode != 200) throw http.ClientException('Gemini ${res.statusCode}');
    final body = jsonDecode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>;
    final parts = (((body['candidates'] as List?)?.firstOrNull as Map?)?['content'] as Map?)?['parts'] as List?;
    final out = (parts ?? const []).map((p) => (p as Map)['text'] ?? '').join();
    return (jsonDecode(out) as Map<String, dynamic>)['suggestions'] as List<dynamic>? ?? const [];
  }

  /// Keeps only ids that are on the menu, once each, at most 3, with a
  /// non-empty reason cut to 200 characters.
  static List<AiSuggestion> filterSuggestions(List<dynamic> raw, List<Meal> meals) {
    final known = {for (final m in meals) m.id};
    final seen = <String>{};
    final out = <AiSuggestion>[];
    for (final s in raw.whereType<Map>()) {
      final id = '${s['mealId'] ?? ''}';
      var reason = '${s['reason'] ?? ''}'.trim();
      if (reason.length > 200) reason = reason.substring(0, 200);
      if (!known.contains(id) || !seen.add(id) || reason.isEmpty) continue;
      out.add(AiSuggestion(id, reason));
      if (out.length == maxSuggestions) break;
    }
    return out;
  }
}

/// Gemini answered 503 (overloaded) or 429 (rate limited).
class GeminiBusy implements Exception {
  const GeminiBusy(this.status);
  final int status;
  @override
  String toString() => 'GeminiBusy($status)';
}
