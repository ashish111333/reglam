import 'user_profile.dart';

/// Cached selfie-specific calibration details passed into both
/// Scan Look (to calibrate shades) and NB 2.1 Try-On (to lock occlusions/lighting).
class SelfieCalibration {
  final String skinDepth;
  final String undertone;
  final String skinType;
  final String eyeShape;
  final String browColor;
  final String occlusionsAndFeatures;
  final String lightingSpec;

  const SelfieCalibration({
    this.skinDepth = 'medium',
    this.undertone = 'neutral',
    this.skinType = 'normal',
    this.eyeShape = 'almond',
    this.browColor = 'natural dark brown',
    this.occlusionsAndFeatures =
        'no foreground occlusions; preserve distinct moles, hairline, and natural lashes',
    this.lightingSpec = 'soft natural ambient lighting',
  });

  factory SelfieCalibration.fromUserProfile(
    UserProfile? profile, {
    String? browColor,
    String? occlusionsAndFeatures,
    String? lightingSpec,
  }) {
    return SelfieCalibration(
      skinDepth: profile?.skinTone?.value ?? 'medium',
      undertone: profile?.undertone?.value ?? 'neutral',
      skinType: profile?.skinType?.value ?? 'normal',
      eyeShape: profile?.eyeShape?.value ?? 'almond',
      browColor: browColor ?? 'natural dark brown',
      occlusionsAndFeatures: occlusionsAndFeatures ??
          'no foreground occlusions; preserve distinct moles, hairline, and natural lashes',
      lightingSpec: lightingSpec ?? 'soft natural ambient lighting',
    );
  }
}
