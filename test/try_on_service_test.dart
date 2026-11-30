import 'package:flutter_test/flutter_test.dart';
import 'package:reglam/models/selfie_calibration.dart';
import 'package:reglam/models/user_profile.dart';
import 'package:reglam/services/scan_look_service.dart';
import 'package:reglam/services/selfie_scan_service.dart';
import 'package:reglam/services/try_on_service.dart';

void main() {
  group('TryOnService deterministic prompt builder', () {
    test('defaults base/blush/eyes to 70% and lips to 100% when omitted', () {
      const intensity = TryOnIntensity();
      expect(intensity.safeBase, 70);
      expect(intensity.safeBlush, 70);
      expect(intensity.safeEyes, 70);
      expect(intensity.safeLips, 100);

      final prompt = TryOnService.buildNb21Prompt(
        dynamicMakeupBlock: '1. BASE, CONCEALER & CONTOUR:\n- Satin finish.',
      );

      expect(prompt, contains('- Face Base, Concealer & Contour: 70% strength'));
      expect(prompt, contains('- Blush: 70% strength'));
      expect(prompt, contains('- Eyebrows, Eyeshadow, Liner & Lashes: 70% strength'));
      expect(prompt, contains('- Lips: 100% strength'));
    });

    test('injects user calibration, occlusions, lighting, and custom sliders', () {
      const calibration = SelfieCalibration(
        skinDepth: 'tan',
        undertone: 'warm olive',
        browColor: 'soft espresso',
        occlusionsAndFeatures: 'hand resting under chin, gold nose stud',
        lightingSpec: 'warm golden-hour window side-light',
      );
      const dynamicBlock = '1. BASE:\n- Warm olive skin tint.';

      final prompt = TryOnService.buildNb21Prompt(
        dynamicMakeupBlock: dynamicBlock,
        calibration: calibration,
        intensity: const TryOnIntensity(base: 40, blush: 60, eyes: 85, lips: 100),
      );

      expect(prompt, contains('calibrated for her tan, warm olive skin tone'));
      expect(prompt, contains('hand resting under chin, gold nose stud'));
      expect(prompt, contains('warm golden-hour window side-light'));
      expect(prompt, contains('- Face Base, Concealer & Contour: 40% strength'));
      expect(prompt, contains('- Blush: 60% strength'));
      expect(prompt, contains('- Eyebrows, Eyeshadow, Liner & Lashes: 85% strength'));
      expect(prompt, contains('- Lips: 100% strength'));
      expect(prompt, contains('MAKEUP APPLICATION DETAILS:\n$dynamicBlock'));
      expect(prompt, contains('STRICT POSE, EXPRESSION, OCCLUSION & GAZE LOCK'));
    });

    test('SelfieCalibration.fromUserProfile maps UserProfile fields', () {
      const profile = UserProfile(
        uid: 'u1',
        skinTone: SkinTone.deep,
        undertone: Undertone.warm,
      );
      final calibration = SelfieCalibration.fromUserProfile(profile);

      expect(calibration.skinDepth, 'deep');
      expect(calibration.undertone, 'warm');
    });
  });

  group('ScanLookService vision prompt builder', () {
    test('calibrates reference analysis using cached user profile', () {
      const calibration = SelfieCalibration(
        skinDepth: 'light-medium',
        undertone: 'cool',
        skinType: 'oily',
        eyeShape: 'hooded',
        browColor: 'ash brown',
        occlusionsAndFeatures: 'wire-frame glasses',
      );

      final prompt = ScanLookService.buildVisionPrompt(calibration);

      expect(prompt, contains('- Skin Depth: light-medium'));
      expect(prompt, contains('- Undertone: cool'));
      expect(prompt, contains('- Skin Type: oily'));
      expect(prompt, contains('- Eye Shape: hooded'));
      expect(prompt, contains('- Natural Brow Color: ash brown'));
      expect(prompt, contains('- Facial Features/Occlusions to Respect: wire-frame glasses'));
      expect(prompt, contains('Skin Prep & Foundation:'));
      expect(prompt, contains('Concealer & Brightening:'));
      expect(prompt, contains('Setting Powder & Finish Lock:'));
      expect(prompt, contains('Highlighter & Skin Details:'));
      expect(prompt, contains('Lip Fill, Gradient & Top Coat:'));
      expect(prompt, contains('1. BASE, CONCEALER & CONTOUR:'));
      expect(prompt, contains('5. LIPS:'));
    });

    test('SelfieAnalysisResult parses JSON and builds SelfieCalibration', () {
      final result = SelfieAnalysisResult.fromJson({
        'skinTone': 'tan',
        'undertone': 'olive',
        'skinType': 'combo',
        'eyeShape': 'hooded',
        'browColor': 'cool espresso brown',
        'occlusionsAndFeatures': 'left cheek mole, gold hoop earrings',
        'lightingSpec': 'soft front window daylight',
      });

      expect(result.skinTone, SkinTone.tan);
      expect(result.undertone, Undertone.olive);
      expect(result.skinType, SkinType.combo);
      expect(result.eyeShape, EyeShape.hooded);

      final calibration = result.toCalibration();
      expect(calibration.skinDepth, 'tan');
      expect(calibration.undertone, 'olive');
      expect(calibration.browColor, 'cool espresso brown');
      expect(
        calibration.occlusionsAndFeatures,
        'left cheek mole, gold hoop earrings',
      );
      expect(calibration.lightingSpec, 'soft front window daylight');
    });
  });
}
