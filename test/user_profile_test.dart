import 'package:flutter_test/flutter_test.dart';
import 'package:reglam/models/user_profile.dart';

void main() {
  group('UserProfile schema contract', () {
    test('toCreateMap enforces server-protected defaults', () {
      final map = UserProfile.toCreateMap(
        skinTone: SkinTone.medium,
        undertone: Undertone.warm,
      );

      expect(map['skinTone'], 'medium');
      expect(map['undertone'], 'warm');
      expect(map['skinType'], isNull);
      expect(map['eyeShape'], isNull);
      expect(map['isPro'], false);
      expect(map['planType'], isNull);
      expect(map['tryOnCount'], 0);
      expect(map.containsKey('createdAt'), isTrue);
      expect(map.containsKey('updatedAt'), isTrue);
    });

    test('toUpdateMap excludes immutable server fields', () {
      final map = UserProfile.toUpdateMap(
        skinTone: SkinTone.tan,
        undertone: Undertone.olive,
        skinType: SkinType.combo,
        eyeShape: EyeShape.almond,
      );

      expect(map['skinTone'], 'tan');
      expect(map['undertone'], 'olive');
      expect(map['skinType'], 'combo');
      expect(map['eyeShape'], 'almond');
      expect(map.containsKey('updatedAt'), isTrue);
      expect(map.containsKey('isPro'), isFalse);
      expect(map.containsKey('planType'), isFalse);
      expect(map.containsKey('tryOnCount'), isFalse);
      expect(map.containsKey('createdAt'), isFalse);
    });

    test('fromMap parses enums and defaults safely', () {
      final profile = UserProfile.fromMap('uid_123', {
        'skinTone': 'deep',
        'undertone': 'cool',
        'skinType': 'oily',
        'eyeShape': 'hooded',
        'isPro': true,
        'planType': 'annual',
        'tryOnCount': 4,
      });

      expect(profile.uid, 'uid_123');
      expect(profile.skinTone, SkinTone.deep);
      expect(profile.undertone, Undertone.cool);
      expect(profile.skinType, SkinType.oily);
      expect(profile.eyeShape, EyeShape.hooded);
      expect(profile.isPro, isTrue);
      expect(profile.planType, 'annual');
      expect(profile.tryOnCount, 4);
      expect(profile.hasBeautyProfile, isTrue);
    });
  });
}
