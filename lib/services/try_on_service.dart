import 'package:firebase_ai/firebase_ai.dart';
import 'package:flutter/foundation.dart';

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

/// Optional per-zone strength overrides (0–100) for the `INTENSITY MIXER` block.
/// Defaults to 70% across all zones unless overridden from upstream.
class TryOnIntensity {
  final int base;
  final int blush;
  final int eyes;
  final int lips;

  const TryOnIntensity({
    this.base = 70,
    this.blush = 70,
    this.eyes = 70,
    this.lips = 70,
  });

  String toMixerBlock() {
    return [
      'INTENSITY MIXER (APPLY EACH ZONE BELOW AT THIS EXACT STRENGTH):',
      '- Face Base, Concealer & Contour: ${base.clamp(0, 100)}% strength',
      '- Blush & Freckles: ${blush.clamp(0, 100)}% strength',
      '- Eyebrows, Eyeshadow, Liner & Lashes: ${eyes.clamp(0, 100)}% strength',
      '- Lips: ${lips.clamp(0, 100)}% strength',
    ].join('\n');
  }
}

/// Runs virtual makeup Try-On via Firebase AI Logic (`gemini-nano-banana-2.1`)
/// after verifying `isPro` entitlement on `users/{uid}`.
class TryOnService {
  static const String defaultModel = 'gemini-nano-banana-2.1';

  final UserProfileService? _injectedProfileService;

  TryOnService({
    UserProfileService? profileService,
  }) : _injectedProfileService = profileService;

  /// Checks `users/{uid}.isPro` first, then edits [selfieBytes] in-place
  /// using `gemini-nano-banana-2.1` and returns the generated image bytes.
  Future<Uint8List> generateTryOn({
    required Uint8List selfieBytes,
    required String prompt,
    String mimeType = 'image/jpeg',
    TryOnIntensity? intensity,
    bool bypassProCheckInDebug = false,
  }) async {
    final profileService = _injectedProfileService ?? UserProfileService();
    final profile = await profileService.ensureUserDocument();
    if (!profile.isPro && !(kDebugMode && bypassProCheckInDebug)) {
      throw const PaywallRequiredException();
    }

    final finalPrompt = applyIntensity(prompt, intensity);
    final model = FirebaseAI.googleAI().generativeModel(
      model: defaultModel,
      generationConfig: GenerationConfig(
        responseModalities: [ResponseModalities.image],
        thinkingConfig: ThinkingConfig.withThinkingLevel(ThinkingLevel.high),
      ),
    );

    final response = await model.generateContent([
      Content.multi([
        TextPart(finalPrompt),
        InlineDataPart(mimeType, selfieBytes),
      ]),
    ]);

    if (response.inlineDataParts.isEmpty) {
      throw StateError('Nano Banana 2.1 did not return an edited image.');
    }
    return response.inlineDataParts.first.bytes;
  }

  /// Applies [intensity] (defaulting to 70% across all zones) to [prompt].
  static String applyIntensity(String prompt, [TryOnIntensity? intensity]) {
    final effective = intensity ?? const TryOnIntensity();
    final mixerBlock = effective.toMixerBlock();
    final mixerRegex = RegExp(
      r'INTENSITY MIXER[\s\S]*?- Lips:\s*\d+%\s*strength',
      caseSensitive: false,
    );
    if (mixerRegex.hasMatch(prompt)) {
      return prompt.replaceFirst(mixerRegex, mixerBlock);
    }
    return '$mixerBlock\n\n$prompt';
  }
}
