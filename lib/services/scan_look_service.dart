import 'dart:typed_data';

import 'package:firebase_ai/firebase_ai.dart';

import '../models/selfie_calibration.dart';

/// Generates ONLY the calibrated 5-section `$dynamicMakeupBlock` from a
/// reference makeup image + cached user [SelfieCalibration] during Scan Look.
///
/// Explore Library looks already store their `$dynamicMakeupBlock` on the
/// server and bypass this service completely.
class ScanLookService {
  static const String defaultModel = 'gemini-4-hydrogen';

  /// Builds the vision LLM prompt instructing the model to emit only sections
  /// 1–5 calibrated for [user] (so pixel/pose locks stay hardcoded in TryOnService).
  static String buildVisionPrompt(SelfieCalibration user) {
    return '''
You are a celebrity makeup artist writing precise surface-application instructions for an AI makeup overlay engine.

Analyze the attached REFERENCE MAKEUP IMAGE and write ONLY sections 1 through 5 below, calibrated for this user:
- Skin Depth: ${user.skinDepth}
- Undertone: ${user.undertone}
- Natural Brow Color: ${user.browColor}
- Facial Features/Occlusions to Respect: ${user.occlusionsAndFeatures}

CALIBRATION RULES:
1. Skin-Blended Zones (base, concealer, contour, bronzer, blush, brows, neutral/nude lips): Shift shades and hex codes to harmonize with ${user.skinDepth} ${user.undertone} skin so nothing looks grey, ashy, or chalky (e.g., match brow hex to her natural brow depth; warm up pale cool pinks/ivories on warm/olive tan skin).
2. Editorial Accents (graphic white/neon liner, bright blue/green shadow, jet-black/crimson lips, metallic glitter): Keep the reference hue faithful, and only deepen the surrounding transition/crease anchor so it sits naturally on her skin.
3. Preserve the reference look's exact placement, wing shape, and finish (matte/satin/glossy).
4. Output ONLY the 5 numbered sections below—no intro, no markdown fences, no extra rules.

1. BASE, CONCEALER & CONTOUR:
- [Base finish matched to user's skin depth/undertone preserving real pores, texture, and freckles/moles]
- [Concealer placement and calibrated tone]
- [Contour and highlighter shades with exact hex codes and placement, stopping cleanly around any occlusions]

2. CHEEKS (BLUSH):
- [Calibrated blush shade + hex code, finish, and exact placement/draping]

3. BROWS:
- [Grooming style and calibrated brow shade + hex code matching natural brow depth]

4. EYES (SHADOW, LINER & LASHES):
- [Transition/crease shade + hex code and blending direction]
- [Mobile lid primary shade + shimmer/glitter hex code and placement]
- [Outer-V depth + lower lash line shade + hex code, keeping waterline/eyeballs untouched]
- [Inner corner highlight + hex code]
- [Exact eyeliner style + hex code and lash style respecting natural eyelid anatomy]

5. LIPS:
- [Lip liner shade + hex code and perimeter style]
- [Lip fill shade + hex code, ombré/gradient blend if present, and exact finish]
''';
  }

  /// Sends only the reference look image + calibrated text prompt to
  /// `gemini-4-hydrogen` (`ThinkingLevel.high`) during Scan Look and returns the
  /// 5-section `$dynamicMakeupBlock` ready for `TryOnService`.
  Future<String> extractDynamicMakeupBlock({
    required Uint8List referenceImageBytes,
    required SelfieCalibration user,
    String mimeType = 'image/jpeg',
  }) async {
    final model = FirebaseAI.googleAI().generativeModel(
      model: defaultModel,
      generationConfig: GenerationConfig(
        thinkingConfig: ThinkingConfig.withThinkingLevel(ThinkingLevel.high),
      ),
    );

    final response = await model.generateContent([
      Content.multi([
        TextPart(buildVisionPrompt(user)),
        InlineDataPart(mimeType, referenceImageBytes),
      ]),
    ]);

    final text = response.text?.trim() ?? '';
    if (text.isEmpty) {
      throw StateError('Scan Look did not return a makeup breakdown.');
    }
    return text;
  }
}
