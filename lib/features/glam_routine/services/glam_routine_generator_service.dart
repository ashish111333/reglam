import 'dart:convert';

import 'package:firebase_ai/firebase_ai.dart';
import 'package:flutter/foundation.dart';

import '../../../models/selfie_calibration.dart';
import '../models/glam_routine_models.dart';

/// Choreographs a 5–6 step, look-specific tutorial JSON plan from the exact
/// Nano Banana 2.1 Try-On prompt ([nbMakeupPrompt]) and user profile features
/// using Gemini structured JSON output on Firebase Agent Platform.
class GlamRoutineGeneratorService {
  static const String defaultModel = 'gemini-4-hydrogen';

  static const String systemPrompt = '''
You are a friendly, patient makeup coach teaching a total beginner in front of a mirror for the ReGlam app.
Given a makeup Try-On prompt (and optional user features), break the look down into 5 or 6 super-simple, easy-to-follow steps in realistic application order:
1. Base & Sculpt -> 2. Cheeks/Blush -> 3. Eye Shadow -> 4. Lid Shine, Liner & Lashes (optional merge if look is minimal) -> 5. Brows -> 6. Lips.

VALID ENUMS (use ONLY these exact camelCase strings):
- `zoomTarget`: "full", "eye", "lip"
- `revealRegions`: "baseComplexion", "cheeksBlush", "eyeCreaseSmoke", "eyeLidAndLiner", "brows", "lips", "fullFinal"
- `animations` (pick 1-3 per step that SPECIFICALLY match the look's technique, NOT generic defaults):
  * Complexion: "underEyeConcealerTap", "cheekHollowContourSweep", "foreheadBronzeArc", "noseContourAndHighlight"
  * Cheeks: "blushDrapeUpTemple" (lifted/sculpted), "blushApplesTap" (soft/clean girl), "blushUnderEyeIgari" (Douyin/high under-eye), "blushNoseBridgeKiss" (sun-kissed/blonzer/Igari)
  * Eyes Shadow: "creaseWindshieldWiper", "outerVTap", "innerLidShimmerTap", "lowerLashSmudge", "aegyoSalHighlight"
  * Eyes Liner: "softOuterWingFlick", "sirenInnerAndOuterWing" (fox-eye inner point + lifted wing), "puppyDownwardWing", "tightlineTrace"
  * Brows & Lashes: "browFeatherUpArrows", "browArchTailSculpt", "outerLashCurlLift"
  * Lips: "lipPerimeterOutlineTrace", "lipCenterOmbreTap", "lipGlossCenterPulse"

Rules:
- Write `action`, `mistake`, `fix`, and `hack` in plain, everyday English for a complete makeup beginner—NO confusing beauty jargon (explain spots simply, e.g. "the fold above your eyelid", "the V-dip at the top of your lip", "the inner corner by your nose", "right under your bottom lashes").
- Keep `action` to 1-2 short, warm sentences (under 30 words total) with simple motion verbs ("tap lightly", "sweep gently", "dab in the center", "trace a thin line").
- Keep `title` simple and encouraging (2-4 plain words).
- Match shades, finishes, and placement strictly to the provided makeup prompt (never invent colors not in the prompt).
- Tailor `animations` tightly to the specific look (e.g. Douyin uses "blushUnderEyeIgari", "aegyoSalHighlight", "puppyDownwardWing", "lipCenterOmbreTap"; Siren uses "blushDrapeUpTemple", "outerVTap", "sirenInnerAndOuterWing", "lipPerimeterOutlineTrace"; Clean Girl uses "blushApplesTap", "tightlineTrace", "browFeatherUpArrows", "lipGlossCenterPulse").
- For the Lips step, combine 2 to 3 lip animations whenever multiple techniques apply (e.g. ["lipPerimeterOutlineTrace", "lipCenterOmbreTap"] for lined/ombré/filled lips, adding "lipGlossCenterPulse" whenever gloss, oil, balm, or glass shine is present).
- Ensure the final step includes "fullFinal" in `revealRegions`.
- Return ONLY valid JSON matching this exact schema:
{
  "lookTitle": "string",
  "steps": [
    {
      "stepNumber": 1,
      "kicker": "string (e.g. Step 1 of 6 • Complexion)",
      "title": "string (max 4 words)",
      "action": "string (clear beginner instruction)",
      "tool": "string (e.g. Damp Sponge, Fluffy Brush, Finger + Kohl)",
      "shadeName": "string",
      "shadeHex": "#RRGGBB",
      "zoomTarget": "full | eye | lip",
      "revealRegions": ["baseComplexion"],
      "animations": ["underEyeConcealerTap", "noseContourAndHighlight"],
      "mistake": "string (common beginner mistake)",
      "fix": "string (quick fix)",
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

  /// Generates a 5–6 step dynamic [GlamRoutinePlan] from [nbMakeupPrompt].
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

      final response = await model.generateContent([
        Content.text('$systemPrompt\n\n$userTurn'),
      ]);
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
