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

  factory SelfieCalibration.fromJson(Map<String, dynamic> json) {
    return SelfieCalibration(
      skinDepth: json['skinDepth']?.toString() ?? 'medium',
      undertone: json['undertone']?.toString() ?? 'neutral',
      skinType: json['skinType']?.toString() ?? 'normal',
      eyeShape: json['eyeShape']?.toString() ?? 'almond',
      browColor: json['browColor']?.toString() ?? 'natural dark brown',
      occlusionsAndFeatures: json['occlusionsAndFeatures']?.toString() ??
          'no foreground occlusions; preserve distinct moles, hairline, and natural lashes',
      lightingSpec:
          json['lightingSpec']?.toString() ?? 'soft natural ambient lighting',
    );
  }

  Map<String, dynamic> toJson() => {
    'skinDepth': skinDepth,
    'undertone': undertone,
    'skinType': skinType,
    'eyeShape': eyeShape,
    'browColor': browColor,
    'occlusionsAndFeatures': occlusionsAndFeatures,
    'lightingSpec': lightingSpec,
  };
}
