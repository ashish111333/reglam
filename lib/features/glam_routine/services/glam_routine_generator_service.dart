import 'dart:convert';

import 'package:firebase_ai/firebase_ai.dart';
import 'package:flutter/foundation.dart';

import '../../../models/selfie_calibration.dart';
import '../../../services/ai_retry_helper.dart';
import '../models/glam_routine_models.dart';

/// Generates a 5–6 step, beginner-friendly text Glam Routine from the calibrated
/// Nano Banana 2.1 Try-On prompt ([nbMakeupPrompt]) and user profile features.
class GlamRoutineGeneratorService {
  static const String defaultModel = 'gemini-4-hydrogen';

  static const String systemPrompt = '''
You are a warm, patient makeup coach teaching a complete beginner in front of a mirror for the ReGlam app.
Given a makeup Try-On prompt (and optional user features), break the look down into 5 or 6 easy-to-follow steps in realistic application order:
1. Prep & Base -> 2. Cheeks/Blush -> 3. Eye Shadow -> 4. Lid Shine, Liner & Lashes (optional merge if look is minimal) -> 5. Brows -> 6. Lips.

Rules:
- Write in plain, friendly, everyday English for someone who has never done makeup before. Avoid confusing beauty jargon; describe exact spots simply (e.g. "the fold above your eyelid", "the V-dip at the top of your lip", "the inner corner by your nose", "right under your bottom lashes", "upper cheekbones toward your hairline").
- `whereToApply`: 1 short phrase telling her exactly where on her face to place the product.
- `action`: 1–2 short, crystal-clear sentences (under 30 words) using simple motion verbs ("tap lightly", "sweep gently", "dab in the center", "trace a thin line").
- Match shades, finishes, and placement strictly to the provided makeup prompt (never invent colors not in the prompt; if the prompt specifies no foundation or bare skin, tell her to skip foundation and just spot-conceal).
- Return ONLY valid JSON matching this exact schema:
{
  "lookTitle": "string (2-5 words)",
  "steps": [
    {
      "stepNumber": 1,
      "kicker": "string (e.g. Step 1 of 6 • Prep & Base)",
      "title": "string (2-4 plain words)",
      "whereToApply": "string (simple spot on the face)",
      "action": "string (1-2 easy beginner sentences)",
      "tool": "string (e.g. Damp Sponge, Ring Finger, Fluffy Brush)",
      "shadeName": "string",
      "shadeHex": "#RRGGBB",
      "mistake": "string (common beginner mistake)",
      "fix": "string (quick easy fix)",
      "hack": "string (no-brush or beginner shortcut)",
      "productMatchName": "string (generic descriptive product recommendation)"
    }
  ]
}
''';

  /// Builds the user-turn prompt combining [nbMakeupPrompt], optional [lookName],
  /// and optional user facial/skin features.
  static String buildUserPrompt({
    required String nbMakeupPrompt,
    String? lookName,
    SelfieCalibration? calibration,
    String? userFeatures,
  }) {
    final featureSummary = StringBuffer();
    if (calibration != null) {
      featureSummary.writeln('- Skin Depth: ${calibration.skinDepth}');
      featureSummary.writeln('- Undertone: ${calibration.undertone}');
      featureSummary.writeln('- Skin Type: ${calibration.skinType}');
      featureSummary.writeln('- Eye Shape: ${calibration.eyeShape}');
      featureSummary.writeln('- Brow Color: ${calibration.browColor}');
      if (calibration.occlusionsAndFeatures.isNotEmpty) {
        featureSummary.writeln(
          '- Features/Occlusions: ${calibration.occlusionsAndFeatures}',
        );
      }
    }
    if (userFeatures != null && userFeatures.trim().isNotEmpty) {
      featureSummary.writeln('- Additional Notes: ${userFeatures.trim()}');
    }

    return '''
${lookName != null && lookName.trim().isNotEmpty ? 'LOOK NAME: ${lookName.trim()}\n\n' : ''}${featureSummary.isNotEmpty ? 'USER FEATURES:\n$featureSummary\n' : ''}NANO BANANA 2.1 TRY-ON PROMPT:
${nbMakeupPrompt.trim()}
''';
  }

  /// Parses raw LLM JSON text (handling optional markdown code fences or prose
  /// wrappers) into a validated [GlamRoutinePlan].
  static GlamRoutinePlan parsePlanOrFallback(
    String rawText, {
    String? lookName,
    String? nbMakeupPrompt,
  }) {
    final cleaned = _extractJsonObject(rawText);
    if (cleaned != null) {
      try {
        final decoded = jsonDecode(cleaned);
        if (decoded is Map<String, dynamic>) {
          return GlamRoutinePlan.fromJson(decoded);
        }
      } catch (e) {
        debugPrint('GlamRoutineGeneratorService JSON parse error: $e');
      }
    }
    return GlamRoutinePlan.fallback(
      lookTitle: lookName,
      nbMakeupPrompt: nbMakeupPrompt,
    );
  }

  /// Generates a 5–6 step beginner-friendly text [GlamRoutinePlan].
  /// Designed to run in parallel with `TryOnService.generateTryOn`.
  Future<GlamRoutinePlan> generateRoutine({
    required String nbMakeupPrompt,
    String? lookName,
    SelfieCalibration? calibration,
    String? userFeatures,
  }) async {
    try {
      final model = FirebaseAI.agentPlatform().generativeModel(
        model: defaultModel,
        generationConfig: GenerationConfig(
          responseMimeType: 'application/json',
          thinkingConfig: ThinkingConfig.withThinkingLevel(ThinkingLevel.medium),
        ),
      );

      final userTurn = buildUserPrompt(
        nbMakeupPrompt: nbMakeupPrompt,
        lookName: lookName,
        calibration: calibration,
        userFeatures: userFeatures,
      );

      final response = await withTransientAiRetry(
        () => model.generateContent([
          Content.text('$systemPrompt\n\n$userTurn'),
        ]),
        label: 'GlamRoutineGeneratorService',
      );
      final raw = response.text?.trim() ?? '';
      return parsePlanOrFallback(
        raw,
        lookName: lookName,
        nbMakeupPrompt: nbMakeupPrompt,
      );
    } catch (e) {
      debugPrint('GlamRoutineGeneratorService fallback used: $e');
      return GlamRoutinePlan.fallback(
        lookTitle: lookName,
        nbMakeupPrompt: nbMakeupPrompt,
      );
    }
  }

  static String? _extractJsonObject(String raw) {
    var trimmed = raw.trim();
    if (trimmed.isEmpty) return null;

    if (trimmed.startsWith('```')) {
      trimmed = trimmed
          .replaceFirst(RegExp(r'^```(?:json)?\s*', caseSensitive: false), '')
          .replaceFirst(RegExp(r'\s*```$'), '')
          .trim();
    }

    final firstBrace = trimmed.indexOf('{');
    final lastBrace = trimmed.lastIndexOf('}');
    if (firstBrace < 0 || lastBrace <= firstBrace) return null;
    return trimmed.substring(firstBrace, lastBrace + 1);
  }
}
