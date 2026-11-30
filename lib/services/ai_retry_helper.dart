import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';

/// Retries transient Vertex AI / Firebase AI quota and availability errors
/// (`429 Resource exhausted`, `503 Unavailable`) with jittered exponential backoff.
Future<T> withTransientAiRetry<T>(
  Future<T> Function() action, {
  int maxAttempts = 3,
  Duration initialDelay = const Duration(seconds: 2),
  String label = 'FirebaseAI',
}) async {
  var attempt = 0;
  final rng = math.Random();
  while (true) {
    attempt++;
    try {
      return await action();
    } catch (e) {
      final isTransient = isTransientAiQuotaError(e);
      if (!isTransient || attempt >= maxAttempts) {
        rethrow;
      }
      final baseMs = initialDelay.inMilliseconds * (1 << (attempt - 1));
      final jitterMs = rng.nextInt(900);
      final wait = Duration(milliseconds: baseMs + jitterMs);
      debugPrint(
        '$label transient error (attempt $attempt/$maxAttempts), retrying in ${wait.inMilliseconds}ms: $e',
      );
      await Future<void>.delayed(wait);
    }
  }
}

/// Returns true when [error] represents a transient 429 / 503 capacity limit.
bool isTransientAiQuotaError(Object error) {
  final msg = error.toString().toLowerCase();
  return msg.contains('resource exhausted') ||
      msg.contains('429') ||
      msg.contains('too many requests') ||
      msg.contains('quota') ||
      msg.contains('unavailable') ||
      msg.contains('503');
}
