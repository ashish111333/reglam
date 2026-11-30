import 'dart:convert';
import 'dart:typed_data';

import 'package:firebase_ai/firebase_ai.dart';

import '../models/selfie_calibration.dart';
import '../models/user_profile.dart';
import 'ai_retry_helper.dart';
import 'user_profile_service.dart';

/// Structured output returned when scanning a user's bare selfie during onboarding.
class SelfieAnalysisResult {
  final SkinTone skinTone;
  final Undertone undertone;
  final SkinType skinType;
  final EyeShape eyeShape;
  final String browColor;
  final String occlusionsAndFeatures;
  final String lightingSpec;

  const SelfieAnalysisResult({
    required this.skinTone,
    required this.undertone,
    required this.skinType,
    required this.eyeShape,
    required this.browColor,
    required this.occlusionsAndFeatures,
    required this.lightingSpec,
  });

  factory SelfieAnalysisResult.fromJson(Map<String, dynamic> json) {
    return SelfieAnalysisResult(
      skinTone: SkinTone.fromValue(json['skinTone']) ?? SkinTone.medium,
      undertone: Undertone.fromValue(json['undertone']) ?? Undertone.neutral,
      skinType: SkinType.fromValue(json['skinType']) ?? SkinType.normal,
      eyeShape: EyeShape.fromValue(json['eyeShape']) ?? EyeShape.almond,
      browColor: (json['browColor'] as String?)?.trim().isNotEmpty == true
          ? (json['browColor'] as String).trim()
          : 'natural dark brown',
      occlusionsAndFeatures:
          (json['occlusionsAndFeatures'] as String?)?.trim().isNotEmpty == true
              ? (json['occlusionsAndFeatures'] as String).trim()
              : 'no foreground occlusions; preserve natural moles and hairline',
      lightingSpec:
          (json['lightingSpec'] as String?)?.trim().isNotEmpty == true
              ? (json['lightingSpec'] as String).trim()
              : 'soft natural ambient lighting',
    );
  }

  SelfieCalibration toCalibration() {
    return SelfieCalibration(
      skinDepth: skinTone.value,
      undertone: undertone.value,
      skinType: skinType.value,
      eyeShape: eyeShape.value,
      browColor: browColor,
      occlusionsAndFeatures: occlusionsAndFeatures,
      lightingSpec: lightingSpec,
    );
  }
}

/// Scans the user's bare selfie during onboarding (`gemini-4-hydrogen`,
/// `ThinkingLevel.medium`) to populate `users/{uid}` and cache [SelfieCalibration].
class SelfieScanService {
  static const String defaultModel = 'gemini-4-hydrogen';

  final UserProfileService? _injectedProfileService;

  SelfieScanService({UserProfileService? profileService})
      : _injectedProfileService = profileService;

  static final Schema _selfieSchema = Schema.object(
    properties: {
      'skinTone': Schema.enumString(
        enumValues: SkinTone.values.map((e) => e.value).toList(),
      ),
      'undertone': Schema.enumString(
        enumValues: Undertone.values.map((e) => e.value).toList(),
      ),
      'skinType': Schema.enumString(
        enumValues: SkinType.values.map((e) => e.value).toList(),
      ),
      'eyeShape': Schema.enumString(
        enumValues: EyeShape.values.map((e) => e.value).toList(),
      ),
      'browColor': Schema.string(
        description: 'Natural eyebrow color and depth, e.g. dark ash brown.',
      ),
      'occlusionsAndFeatures': Schema.string(
        description:
            'Foreground occlusions or permanent features to lock (hands, glasses, piercings, baby hairs, distinct moles).',
      ),
      'lightingSpec': Schema.string(
        description:
            'Short description of the selfie lighting direction, warmth, and softness.',
      ),
    },
  );

  /// Analyzes [selfieBytes] and returns structured profile + calibration traits.
  Future<SelfieAnalysisResult> analyzeUserSelfie({
    required Uint8List selfieBytes,
    String mimeType = 'image/jpeg',
  }) async {
    final model = FirebaseAI.agentPlatform().generativeModel(
      model: defaultModel,
      generationConfig: GenerationConfig(
        responseMimeType: 'application/json',
        responseSchema: _selfieSchema,
        thinkingConfig: ThinkingConfig.withThinkingLevel(ThinkingLevel.medium),
      ),
    );

    const prompt = '''
Analyze the attached user selfie for personalized makeup calibration.
Classify her skinTone, undertone, visible skinType, eyeShape, natural browColor, any foreground occlusions or distinct facial features to preserve untouched (hands, fingers, glasses, piercings, baby hairs, moles/freckles), and the photo's lightingSpec (direction, color temperature, softness).
Return strictly valid JSON matching the schema.
''';

    final response = await withTransientAiRetry(
      () => model.generateContent([
        Content.multi([
          TextPart(prompt),
          InlineDataPart(mimeType, selfieBytes),
        ]),
      ]),
      label: 'SelfieScanService',
    );

    final raw = response.text?.trim() ?? '';
    if (raw.isEmpty) {
      throw StateError('Selfie scan did not return calibration JSON.');
    }
    final decoded = jsonDecode(raw) as Map<String, dynamic>;
    return SelfieAnalysisResult.fromJson(decoded);
  }

  /// Scans [selfieBytes] and saves `skinTone`, `undertone`, `skinType`, and
  /// `eyeShape` directly into Firestore `users/{uid}` for onboarding.
  Future<SelfieAnalysisResult> scanAndPopulateProfile({
    required Uint8List selfieBytes,
    String mimeType = 'image/jpeg',
  }) async {
    final result = await analyzeUserSelfie(
      selfieBytes: selfieBytes,
      mimeType: mimeType,
    );
    final profileService = _injectedProfileService ?? UserProfileService();
    await profileService.updateBeautyProfile(
      skinTone: result.skinTone,
      undertone: result.undertone,
      skinType: result.skinType,
      eyeShape: result.eyeShape,
    );
    return result;
  }
}
