import 'package:flutter_test/flutter_test.dart';
import 'package:reglam/services/try_on_service.dart';

void main() {
  group('TryOnIntensity defaults', () {
    test('defaults all zones to 70% when omitted', () {
      const intensity = TryOnIntensity();
      final block = intensity.toMixerBlock();

      expect(block, contains('70% strength'));
      expect(block, contains('- Face Base, Concealer & Contour: 70% strength'));
      expect(block, contains('- Blush & Freckles: 70% strength'));
      expect(block, contains('- Eyebrows, Eyeshadow, Liner & Lashes: 70% strength'));
      expect(block, contains('- Lips: 70% strength'));
    });

    test('injects 70% default into prompt even when upstream intensity is null', () {
      const rawPrompt = '''
INTENSITY MIXER (APPLY EACH ZONE BELOW AT THIS EXACT STRENGTH):
- Face Base, Concealer & Contour: 100% strength
- Blush & Freckles: 100% strength
- Eyebrows, Eyeshadow, Liner & Lashes: 100% strength
- Lips: 100% strength

BASE & SKIN: Satin finish.''';

      final updated = TryOnService.applyIntensity(rawPrompt);
      expect(updated, contains('- Face Base, Concealer & Contour: 70% strength'));
      expect(updated, contains('- Lips: 70% strength'));
      expect(updated, isNot(contains('100% strength')));
    });

    test('respects explicit upstream intensity overrides', () {
      final updated = TryOnService.applyIntensity(
        'BASE & SKIN: Satin finish.',
        const TryOnIntensity(base: 35, blush: 40, eyes: 50, lips: 100),
      );

      expect(updated, contains('- Face Base, Concealer & Contour: 35% strength'));
      expect(updated, contains('- Blush & Freckles: 40% strength'));
      expect(updated, contains('- Eyebrows, Eyeshadow, Liner & Lashes: 50% strength'));
      expect(updated, contains('- Lips: 100% strength'));
    });
  });
}
