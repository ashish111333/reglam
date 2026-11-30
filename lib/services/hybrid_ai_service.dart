import 'package:firebase_ai/firebase_ai.dart';
import 'package:flutter/foundation.dart';

import 'ai_retry_helper.dart';
import 'hybrid_ai_bridge_stub.dart'
    if (dart.library.js_interop) 'hybrid_ai_bridge_web.dart' as web_bridge;

/// Indicates whether a text inference call executed on-device or via cloud.
enum HybridInferenceSource {
  onDevice,
  cloudFallback,
  cloud,
}

/// Result returned by [HybridAiService] including the generated text and
/// the runtime execution source.
class HybridAiResult {
  final String text;
  final HybridInferenceSource source;

  const HybridAiResult({
    required this.text,
    required this.source,
  });

  String get badgeLabel => switch (source) {
        HybridInferenceSource.onDevice => 'On-Device · Gemini Nano',
        HybridInferenceSource.cloudFallback => 'Cloud Fallback · Gemini',
        HybridInferenceSource.cloud => 'Cloud · Gemini',
      };
}

/// Routes text-only AI generation through Firebase AI Logic Hybrid Inference:
/// - On Web (Chrome): delegates to the Firebase JS SDK (`InferenceMode.PREFER_ON_DEVICE`),
///   running locally on Gemini Nano when available and falling back to cloud.
/// - On Mobile / Fallback: uses `firebase_ai` cloud Gemini.
class HybridAiService {
  static Future<HybridAiResult> generateText({
    required String systemPrompt,
    required String userPrompt,
    String cloudModel = 'gemini-2.5-flash',
    String? responseMimeType,
  }) async {
    if (kIsWeb) {
      final webRes = await web_bridge.generateHybridWebText(
        systemPrompt: systemPrompt,
        userPrompt: userPrompt,
        cloudModelName: cloudModel,
        responseMimeType: responseMimeType,
      );
      if (webRes != null && webRes.text.trim().isNotEmpty) {
        return webRes;
      }
    }

    final model = FirebaseAI.agentPlatform().generativeModel(
      model: cloudModel,
      generationConfig: responseMimeType != null
          ? GenerationConfig(responseMimeType: responseMimeType)
          : null,
    );

    final response = await withTransientAiRetry(
      () => model.generateContent([
        Content.text('$systemPrompt\n\n$userPrompt'),
      ]),
      label: 'HybridAiService($cloudModel)',
    );

    return HybridAiResult(
      text: response.text ?? '',
      source: kIsWeb
          ? HybridInferenceSource.cloudFallback
          : HybridInferenceSource.cloud,
    );
  }
}
