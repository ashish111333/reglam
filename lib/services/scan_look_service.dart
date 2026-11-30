import 'dart:typed_data';

import 'package:firebase_ai/firebase_ai.dart';

import '../models/selfie_calibration.dart';
import 'ai_retry_helper.dart';

/// Generates ONLY the calibrated 5-section `$dynamicMakeupBlock` from a
/// reference makeup image + cached user [SelfieCalibration] during Scan Look.
///
/// The emitted block serves both as the exact application spec for Nano Banana
/// 2.1 (`TryOnService`) and as the color/finish source of truth for the
/// downstream step-by-step Glam Routine & Product Match.
class ScanLookService {
  static const String defaultModel = 'gemini-4-hydrogen';

  /// Builds the vision LLM prompt instructing the model to emit deep,
  /// product-grade sections 1–5 calibrated for [user] (while pixel/pose locks
  /// stay hardcoded in [TryOnService]).
  static String buildVisionPrompt(SelfieCalibration user) {
    return '''
You are a celebrity makeup artist writing ultra-precise, product-grade surface-application instructions for an AI makeup overlay engine AND for the user's downstream step-by-step Glam Routine.

Analyze every micro-detail of the attached REFERENCE MAKEUP IMAGE and write ONLY sections 1 through 5 below, calibrated for this exact user:
- Skin Depth: ${user.skinDepth}
- Undertone: ${user.undertone}
- Skin Type: ${user.skinType}
- Eye Shape: ${user.eyeShape}
- Natural Brow Color: ${user.browColor}
- Facial Features/Occlusions to Respect: ${user.occlusionsAndFeatures}

CALIBRATION & DETAIL RULES:
1. Skin-Blended Zones (foundation, concealer, bronzer, contour, blush, brows, neutral/nude lips): Calibrate every shade name, pigment depth, and #HEX code specifically for ${user.skinDepth} ${user.undertone} skin so nothing turns grey, chalky, or muddy (e.g., adapt base/concealer/contour hexes to her exact depth & undertone; adapt brow hex to ${user.browColor}; warm up pale cool pinks/beiges if she is warm/olive).
2. Skin-Type Finish Alignment: Respect the reference look's base vibe (dewy skin-tint / candlelit satin / airbrushed velvet-matte) while noting finish tweaks suitable for ${user.skinType} skin (e.g. soft-matte T-zone oil control for oily/combo skin, hydrating satin sheen for dry skin).
3. Editorial Accents (cobalt/icy blue shadow, crimson/oxblood lips, graphic liner, metallic shimmer/glitter): Keep the signature hue faithful to the reference look, and adjust only the surrounding crease/transition shades so they sit seamlessly on ${user.skinDepth} ${user.undertone} skin.
4. Eye-Shape Geometry: Keep the reference look's exact placement, wing angle, and finish, calibrated to flatter ${user.eyeShape} eyes without distorting her eyelid anatomy.
5. Be exhaustive and concrete: every zone MUST specify exact finish/formula (matte, satin, liquid, cream, velvet, glossy, micro-glitter, chunky glitter), exact #HEX codes, exact placement boundaries, and any micro-details (faux freckles, button-nose contour, aegyo-sal, cupid's bow shadow, waterline state) because both the Try-On image and the next-step Glam Routine depend directly on these colors and placements.
6. Output ONLY the 5 numbered sections below—no intro, no markdown fences, no extra rules.

1. BASE, CONCEALER & CONTOUR:
- Skin Prep & Foundation: [Skincare prep tuned for ${user.skinType} skin (lightweight gel moisturizer vs. rich barrier cream) + primer strategy (none / blurring matte / hydrating glass-glow grip); coverage level (none—bare skin with spot-conceal only / sheer skin-tint / BB / medium satin / full velvet-matte), calibrated base shade + #HEX for ${user.skinDepth} ${user.undertone} skin (or "none" if bare-skin look), keeping real pores, micro-texture, and natural moles/freckles visible]
- Concealer & Brightening: [Calibrated concealer shade + #HEX, finish, and exact placement (brightening undereye triangle, inner corner, subtle spot coverage) without erasing natural expression lines]
- Setting Powder & Finish Lock: [Finish-lock strategy (no powder—dewy setting mist only / translucent matte T-zone only / bright soft-focus under-eye bake) tuned for ${user.skinType} skin]
- Bronzer & Contour: [Formula (melting cream bronzer vs. sculpted matte powder), calibrated shade + #HEX, exact placement on cheek hollows, temples, jawline, and nose bridge/button-tip contour, stopping cleanly around ${user.occlusionsAndFeatures}]
- Highlighter & Skin Details: [Finish (wet-look balm / finely milled pearl / zero glitter), exact #HEX, exact placement points (upper cheekbones, nose bridge, nose tip, cupid's bow), plus faux freckles (shade + #HEX + spacing) if present in the reference look]

2. CHEEKS (BLUSH):
- Formula & Shade: [Cream/liquid/velvet-matte/baked powder formula, calibrated blush shade name + #HEX harmonized for ${user.skinDepth} ${user.undertone} skin]
- Placement & Blend: [Exact placement (apples of cheeks / high outer cheekbone drape toward temples / high under-eye Douyin-Igari / sun-kissed blonzer across nose bridge) and edge blend (softly diffused vs. bold circular), stopping cleanly around occlusions]

3. BROWS:
- Shape & Grooming: [Exact styling from reference (feathered laminated upward / softly arched / straight soft Korean strokes / softly bleached or concealed if editorial) preserving her natural brow height and arch]
- Shade & Gradient: [Calibrated brow shade + #HEX matching ${user.browColor}, noting inner-front softness vs. tail definition and whether brows stay uncovered above eyeshadow]

4. EYES (SHADOW, LINER & LASHES):
- Crease & Transition: [Calibrated matte transition shade + #HEX, architecture (soft smoked blend / crisp cut-crease / halo eye), and blending direction tailored for ${user.eyeShape} eyes]
- Mobile Lid & Sparkle: [Primary lid shade + #HEX, finish, plus exact sparkle/shimmer type (none / fine satin sheen / sparse starry micro-glitter / chunky glitter / duochrome) + #HEX and placement]
- Outer-V & Lower Lash / Aegyo-Sal: [Outer corner depth shade + #HEX, lower lash line smudge shade + #HEX, aegyo-sal shadow/highlight if present, and exact waterline state (bare / tightlined jet-black / slate / nude or white brightening), keeping eyeballs/gaze 100% untouched]
- Inner Corner Highlight: [Exact inner tear-duct shade + #HEX and finish (silky pearl vs. chunky sparkle)]
- Eyeliner & Lashes: [Exact liner color + #HEX, style (tightline / smoked kohl / sharp cat-wing / downturned puppy liner / graphic floating liner / inner-corner siren point), plus upper/lower lash style (spiky manga clusters / outer-flared wispy / plush falsies / curled natural mascara) in #0A0A0A]

5. LIPS:
- Lip Liner & Shape: [Calibrated lip liner shade + #HEX (or liner-free), perimeter style (crisp defined cupid's bow / softly blurred cloud edge / subtly overlined rounded cupids bow / under-lip & bow contour shadow)]
- Lip Fill, Gradient & Top Coat: [Primary lip fill + #HEX, style (solid pigment / Korean inner-to-outer blurred stain / high-contrast 90s or vamp ombré with exact outer-vs-center #HEX), and finish (velvet matte with zero gloss / hydrated satin balm / sheer tinted lip oil / mirror-shine clear glass gloss / frosted metallic pearl gloss)]
''';
  }

  /// Sends only the reference look image + calibrated text prompt to
  /// `gemini-4-hydrogen` (`ThinkingLevel.high`) during Scan Look and returns the
  /// 5-section `$dynamicMakeupBlock` ready for `TryOnService` and Glam Routine.
  ///
  /// Explore Library looks already store their `$dynamicMakeupBlock` on the
  /// server and bypass this call.
  Future<String> extractDynamicMakeupBlock({
    required Uint8List referenceImageBytes,
    required SelfieCalibration user,
    String mimeType = 'image/jpeg',
  }) async {
    final model = FirebaseAI.agentPlatform().generativeModel(
      model: defaultModel,
      generationConfig: GenerationConfig(
        thinkingConfig: ThinkingConfig.withThinkingLevel(ThinkingLevel.high),
      ),
    );

    final response = await withTransientAiRetry(
      () => model.generateContent([
        Content.multi([
          TextPart(buildVisionPrompt(user)),
          InlineDataPart(mimeType, referenceImageBytes),
        ]),
      ]),
      label: 'ScanLookService',
    );

    final text = response.text?.trim() ?? '';
    if (text.isEmpty) {
      throw StateError('Scan Look did not return a makeup breakdown.');
    }
    return text;
  }
}
