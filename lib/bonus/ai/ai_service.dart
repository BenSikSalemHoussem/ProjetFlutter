import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';

import '../../core/network/server_exceptions.dart';

class AiSuggestion {
  const AiSuggestion(this.mealId, this.reason);
  final String mealId;
  final String reason;
}

class AiAnswer {
  const AiAnswer(this.suggestions, {required this.fromFallback});
  final List<AiSuggestion> suggestions;

  /// True when Gemini failed and the worker used its keyword match.
  final bool fromFallback;
}

/// The worker refused the question: "rate-limited", "expired", "bad-text".
class AiRejected implements Exception {
  const AiRejected(this.code);
  final String code;
}

/// Bonus B2. Same pattern as orders: the app writes aiRequests/{id}, the
/// laptop worker (which holds the Gemini key) writes the answer on the same
/// document. The key never goes into the app.
class AiService {
  AiService({FirebaseFirestore? db}) : _db = db ?? FirebaseFirestore.instance;

  final FirebaseFirestore _db;
  static const writeTimeout = Duration(seconds: 10);
  static const answerTimeout = Duration(seconds: 30);

  Future<AiAnswer> ask({required String uid, required String text, required String locale}) async {
    final ref = _db.collection('aiRequests').doc();
    final started = DateTime.now();
    try {
      await ref.set({
        'uid': uid,
        'text': text.trim(),
        'locale': locale,
        'status': 'pending',
        'createdAt': FieldValue.serverTimestamp(),
      }).timeout(writeTimeout);
    } on TimeoutException {
      throw const ServerTimeout();
    }
    final remaining = answerTimeout - DateTime.now().difference(started);
    try {
      final answer = await ref
          .snapshots()
          .map((s) => s.data())
          .firstWhere((d) => d != null && d['status'] != 'pending')
          .timeout(remaining.isNegative ? Duration.zero : remaining);
      if (answer!['status'] != 'done') throw AiRejected(answer['errorCode'] as String? ?? 'unknown');
      return parseAnswer(answer);
    } on TimeoutException {
      throw const ServerTimeout();
    }
  }

  /// The answer document -> [AiAnswer]. Public for tests.
  static AiAnswer parseAnswer(Map<String, dynamic> data) {
    final list = data['suggestions'];
    return AiAnswer(
      [
        if (list is List)
          for (final s in list.whereType<Map>())
            if ((s['mealId'] as String? ?? '').isNotEmpty)
              AiSuggestion(s['mealId'] as String, (s['reason'] as String? ?? '').trim()),
      ],
      fromFallback: data['source'] == 'fallback',
    );
  }
}
