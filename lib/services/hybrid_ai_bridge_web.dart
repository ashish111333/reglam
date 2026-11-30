import 'dart:convert';
import 'dart:js_interop';

import 'hybrid_ai_service.dart';

@JS('reglamHybridGenerate')
external JSPromise<JSString> _jsReglamHybridGenerate(
  JSString systemPrompt,
  JSString userPrompt,
  JSString cloudModelName,
  JSString responseMimeType,
);

Future<HybridAiResult?> generateHybridWebText({
  required String systemPrompt,
  required String userPrompt,
  required String cloudModelName,
  String? responseMimeType,
}) async {
  try {
    final jsResult = await _jsReglamHybridGenerate(
      systemPrompt.toJS,
      userPrompt.toJS,
      cloudModelName.toJS,
      (responseMimeType ?? '').toJS,
    ).toDart;

    final decoded = jsonDecode(jsResult.toDart);
    if (decoded is Map<String, dynamic>) {
      final text = decoded['text'] as String?;
      if (text == null || text.trim().isEmpty) return null;
      final src = decoded['source'] as String?;
      return HybridAiResult(
        text: text,
        source: src == 'on_device'
            ? HybridInferenceSource.onDevice
            : HybridInferenceSource.cloudFallback,
      );
    }
  } catch (_) {
    // Fall back to Dart FirebaseAI cloud path if JS bridge is unavailable.
  }
  return null;
}
