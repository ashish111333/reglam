import 'package:firebase_ai/firebase_ai.dart';
import 'package:flutter/foundation.dart';

import '../models/selfie_calibration.dart';
import 'ai_retry_helper.dart';
import 'user_profile_service.dart';

/// Thrown when a non-subscribed user attempts to run a Pro-only Try-On.
class PaywallRequiredException implements Exception {
  final String message;
  const PaywallRequiredException([
    this.message = 'Active subscription required to run Try-On.',
  ]);

  @override
  String toString() => message;
}

/// Per-zone strength sliders (0–100) injected into the `INTENSITY MIXER` block.
/// Defaults to 70% across base/blush/eyes and 100% on lips unless overridden.
class TryOnIntensity {
  final int base;
  final int blush;
  final int eyes;
  final int lips;

  const TryOnIntensity({
    this.base = 70,
    this.blush = 70,
    this.eyes = 70,
    this.lips = 100,
  });

  int get safeBase => base.clamp(0, 100);
  int get safeBlush => blush.clamp(0, 100);
  int get safeEyes => eyes.clamp(0, 100);
  int get safeLips => lips.clamp(0, 100);
}

/// Runs virtual makeup Try-On via Firebase AI Logic (`gemini-nano-banana-2.1`)
/// using a hardcoded pose/expression/occlusion/gaze-lock wrapper around a
/// dynamic 5-section makeup block (from Library DB or Scan Look).
class TryOnService {
  static const String defaultModel = 'gemini-nano-banana-2.1';

  final UserProfileService? _injectedProfileService;

  TryOnService({
    UserProfileService? profileService,
  }) : _injectedProfileService = profileService;

  /// Builds the deterministic Nano Banana 2.1 prompt by wrapping
  /// [dynamicMakeupBlock] with hardcoded pixel-lock constraints, [calibration],
  /// and [intensity] (defaulting to 70% across all zones).
  static String buildNb21Prompt({
    required String dynamicMakeupBlock,
    SelfieCalibration calibration = const SelfieCalibration(),
    TryOnIntensity? intensity,
  }) {
    final sliders = intensity ?? const TryOnIntensity();
    final cleanedBlock = dynamicMakeupBlock.trim();

    return '''
IN-PLACE PIXEL-LEVEL MAKEUP OVERLAY — STRICT POSE, EXPRESSION, OCCLUSION & GAZE LOCK:
Edit ONLY the makeup on the subject’s face in the input image to apply this exact makeup look, calibrated for her ${calibration.skinDepth}, ${calibration.undertone} skin tone. Apply cosmetics strictly as a surface layer onto the existing selfie without re-rendering or re-lighting the face.

STRICT STRUCTURAL & IDENTITY CONSTRAINTS:
- EYE GAZE & EYEBALLS: Keep the exact pixel position of the pupils, irises, catchlights, sclera, and eyelid openness/squint 100% untouched—do not shift eye gaze, tilt eyes, or redraw the eyeballs.
- MICRO-EXPRESSION & MUSCLE TENSION: Preserve every subtle facial expression exactly as-is (lip closure or parting, mouth corner curvature, cheek/smile creases, brow position/arch, and nostril alignment). Never relax, flatten, or neutralize the subject's expression.
- USER-SPECIFIC OCCLUSIONS & FEATURES TO LOCK: ${calibration.occlusionsAndFeatures} — keep all of these 100% unchanged and never paint makeup over hands, fingers, nails, piercings, glasses, baby hairs, or distinct facial moles.
- GEOMETRY & FRAME: Keep the exact original head angle, head tilt, camera perspective, framing, crop, zoom level, hair strands, clothing, accessories, and background 100% identical to the input photo.

INTENSITY MIXER (APPLY EACH ZONE BELOW AT THIS EXACT STRENGTH):
- Face Base, Concealer & Contour: ${sliders.safeBase}% strength
- Blush: ${sliders.safeBlush}% strength
- Eyebrows, Eyeshadow, Liner & Lashes: ${sliders.safeEyes}% strength
- Lips: ${sliders.safeLips}% strength

MAKEUP APPLICATION DETAILS:
$cleanedBlock

LIGHTING & PHOTOGRAPHIC REALISM:
- Ensure all shadows, metallic/pearl shimmer, and wet specular lip reflections strictly obey the original photo’s ${calibration.lightingSpec}, natural skin specular highlights, shadow falloff, and camera grain.
''';
  }

  /// Checks `users/{uid}.isPro` (unless [bypassProCheckInDebug] is true in
  /// debug mode), builds the locked NB 2.1 prompt around [dynamicMakeupBlock],
  /// and applies it onto [selfieBytes] (never passing any reference face photo).
  Future<Uint8List> generateTryOn({
    required Uint8List selfieBytes,
    required String dynamicMakeupBlock,
    SelfieCalibration? calibration,
    String mimeType = 'image/jpeg',
    TryOnIntensity? intensity,
    bool bypassProCheckInDebug = false,
  }) async {
    SelfieCalibration effectiveCalibration;
    if (kDebugMode && bypassProCheckInDebug) {
      effectiveCalibration = calibration ?? const SelfieCalibration();
    } else {
      final profileService = _injectedProfileService ?? UserProfileService();
      final profile = await profileService.ensureUserDocument();
      if (!profile.isPro) {
        throw const PaywallRequiredException();
      }
      effectiveCalibration =
          calibration ?? SelfieCalibration.fromUserProfile(profile);
    }
    final finalNb21Prompt = buildNb21Prompt(
      dynamicMakeupBlock: dynamicMakeupBlock,
      calibration: effectiveCalibration,
      intensity: intensity,
    );

    final model = FirebaseAI.agentPlatform().generativeModel(
      model: defaultModel,
      generationConfig: GenerationConfig(
        responseModalities: [ResponseModalities.image],
        thinkingConfig: ThinkingConfig.withThinkingLevel(ThinkingLevel.high),
      ),
    );

    final response = await withTransientAiRetry(
      () => model.generateContent([
        Content.multi([
          TextPart(finalNb21Prompt),
          InlineDataPart(mimeType, selfieBytes),
        ]),
      ]),
      label: 'TryOnService',
    );

    if (response.inlineDataParts.isEmpty) {
      throw StateError('Nano Banana 2.1 did not return an edited image.');
    }
    return response.inlineDataParts.first.bytes;
  }
}
