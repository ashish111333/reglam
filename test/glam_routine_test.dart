import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:reglam/features/glam_routine/models/glam_routine_models.dart';
import 'package:reglam/features/glam_routine/services/glam_routine_generator_service.dart';
import 'package:reglam/features/glam_routine/services/product_match_service.dart';
import 'package:reglam/models/selfie_calibration.dart';
import 'package:reglam/services/local_glam_store.dart';

void main() {
  group('Text-based GlamRoutineModels & JSON parsing', () {
    test('GlamRoutinePlan.fromJson parses 6 beginner steps cleanly', () {
      const jsonStr = '''
```json
{
  "lookTitle": "Soft Espresso Glow",
  "steps": [
    {
      "stepNumber": 1,
      "kicker": "Step 1 of 6 • Prep & Base",
      "title": "Prep & Brighten Under Eyes",
      "whereToApply": "Under your eyes and center of forehead.",
      "action": "Smooth on moisturizer first, then tap small dots of concealer under your eyes.",
      "tool": "Damp Sponge",
      "shadeName": "Caramel Warm",
      "shadeHex": "#c99778",
      "mistake": "Dragging sponge roughly",
      "fix": "Bounce gently to blend",
      "hack": "Warm with ring finger first",
      "productMatchName": "Soft-Focus Serum Concealer"
    },
    {
      "stepNumber": 2,
      "kicker": "Step 2 of 6 • Cheeks",
      "title": "High Cheek Blush",
      "whereToApply": "Upper cheekbones angled up toward hairline.",
      "action": "Tap blush lightly and blend upward until edges disappear.",
      "tool": "Fluffy Cheek Brush",
      "shadeName": "Toasted Rose",
      "shadeHex": "#B8606E",
      "mistake": "Placing below nose tip",
      "fix": "Lift edges with sponge",
      "hack": "Tap cream blush with fingers",
      "productMatchName": "Velvet Cream Cheek Tint"
    },
    {
      "stepNumber": 3,
      "kicker": "Step 3 of 6 • Eyes",
      "title": "Soft Eye Shading",
      "whereToApply": "In the fold above your eyelid.",
      "action": "Sweep soft brown shadow gently back and forth in your eyelid fold.",
      "tool": "Blending Brush",
      "shadeName": "Roast Cocoa",
      "shadeHex": "#6B4539",
      "mistake": "Bringing dark shadow to inner brow",
      "fix": "Buff top edge with clean brush",
      "hack": "Look straight ahead to map crease",
      "productMatchName": "Matte Cashmere Eyeshadow Quad"
    },
    {
      "stepNumber": 4,
      "kicker": "Step 4 of 6 • Shine & Lashes",
      "title": "Lid Shine & Wing",
      "whereToApply": "Middle of eyelid and outer eye corner.",
      "action": "Press shimmer onto center lid, add a tiny outer flick, and curl lashes.",
      "tool": "Finger + Fine Liner",
      "shadeName": "Espresso Ink",
      "shadeHex": "#261718",
      "mistake": "Pulling outer eyelid skin",
      "fix": "Refine edge with pointed swab",
      "hack": "Press shimmer with ring finger",
      "productMatchName": "Satin Shimmer & Espresso Liner"
    },
    {
      "stepNumber": 5,
      "kicker": "Step 5 of 6 • Brows",
      "title": "Fluffy Brow Tails",
      "whereToApply": "Through brow hairs and sparse tail spots.",
      "action": "Brush hairs upward and add tiny strokes where brows look thin.",
      "tool": "Spoolie + Micro Pencil",
      "shadeName": "Dark Brown",
      "shadeHex": "#3E2D28",
      "mistake": "Heavy boxy brow fronts",
      "fix": "Comb upward to soften",
      "hack": "Lock hairs with clear gel",
      "productMatchName": "Feather-Stroke Brow Pencil"
    },
    {
      "stepNumber": 6,
      "kicker": "Step 6 of 6 • Lips",
      "title": "Glossy Mauve Lips",
      "whereToApply": "Natural lip border and center of both lips.",
      "action": "Trace your lip border softly, dab mauve in the center, and top with gloss.",
      "tool": "Lip Liner + Gloss Wand",
      "shadeName": "Espresso Rose Glaze",
      "shadeHex": "#7A4546",
      "mistake": "Overlining far past corners",
      "fix": "Blur inner border with finger",
      "hack": "Press balm center first for slip",
      "productMatchName": "Plush Peptide Lip Gloss"
    }
  ]
}
```
''';

      final plan = GlamRoutineGeneratorService.parsePlanOrFallback(jsonStr);

      expect(plan.lookTitle, 'Soft Espresso Glow');
      expect(plan.steps, hasLength(6));
      expect(plan.steps[0].shadeHex, '#C99778');
      expect(plan.steps[0].whereToApply, contains('Under your eyes'));
      expect(plan.steps[5].title, 'Glossy Mauve Lips');
    });

    test('GlamRoutinePlan.fallback preserves hexes and keywords from NB prompt', () {
      const nbPrompt = '''
MAKEUP APPLICATION DETAILS:
Base #E3BE9E, Igari under-eye blush #E37D8B, siren fox-eye wing #1E1315, glass gloss #B44A5B.
''';
      final plan = GlamRoutinePlan.fallback(
        lookTitle: 'Strawberry Siren',
        nbMakeupPrompt: nbPrompt,
      );

      expect(plan.lookTitle, 'Strawberry Siren');
      expect(plan.steps, hasLength(6));
      expect(plan.steps[0].shadeHex, '#E3BE9E');
      expect(plan.steps[1].title, 'High Cheek Flush');
      expect(plan.steps[3].title, 'Lid Glow & Wing');
      expect(plan.steps[5].title, 'Shape & Gloss Lips');
    });
  });

  group('ProductMatchService', () {
    test('parseOrFallback parses 3 personalized tiers with packaging & hexes', () {
      final step = GlamRoutinePlan.fallback().steps[1];
      const jsonStr = '''
```json
{
  "products": [
    {
      "tier": "Hero Match",
      "brand": "Rare Beauty",
      "productName": "Soft Pinch Liquid Blush",
      "shadeRecommendation": "Encourage",
      "shadeHex": "#C86D84",
      "finish": "Dewy Liquid",
      "priceEstimate": "\$23",
      "retailer": "Sephora",
      "whyItFitsHer": "Flattering cool-neutral berry rose for medium olive skin.",
      "packaging": "wand"
    },
    {
      "tier": "Cult Favorite",
      "brand": "Patrick Ta",
      "productName": "Major Headlines Double-Take Blush",
      "shadeRecommendation": "She's That Girl",
      "shadeHex": "#D97C8E",
      "finish": "Cream + Powder",
      "priceEstimate": "\$36",
      "retailer": "Sephora",
      "whyItFitsHer": "Long-wear cream and powder duo stays fresh on combo skin.",
      "packaging": "compact"
    },
    {
      "tier": "Budget Dupe",
      "brand": "e.l.f. Cosmetics",
      "productName": "Camo Liquid Blush",
      "shadeRecommendation": "Suave Mauve",
      "shadeHex": "#BA657B",
      "finish": "Soft Satin",
      "priceEstimate": "\$7",
      "retailer": "Target",
      "whyItFitsHer": "Pigmented blendable dupe matching your rose blush step.",
      "packaging": "wand"
    }
  ]
}
```
''';
      final items = ProductMatchService.parseOrFallback(jsonStr, step: step);
      expect(items, hasLength(3));
      expect(items[0].brand, 'Rare Beauty');
      expect(items[0].packaging, ProductPackagingType.wand);
      expect(items[1].packaging, ProductPackagingType.compact);
      expect(items[2].priceEstimate, r'$7');
    });
  });

  group('LocalGlamStore', () {
    test('saves, loads newest-first, and deletes local Try-On & routine files', () async {
      final tempDir = await Directory.systemTemp.createTemp('reglam_store_test_');
      addTearDown(() async {
        if (await tempDir.exists()) {
          await tempDir.delete(recursive: true);
        }
      });

      final store = LocalGlamStore(rootDirectoryProvider: () async => tempDir);
      final plan = GlamRoutinePlan.fallback(lookTitle: 'Latte Glam');
      const cal = SelfieCalibration(
        skinDepth: 'medium',
        undertone: 'warm',
        skinType: 'combo',
      );

      final saved = await store.saveTryOn(
        beforeBytes: Uint8List.fromList([1, 2, 3, 4]),
        afterBytes: Uint8List.fromList([5, 6, 7, 8]),
        nbMakeupPrompt: 'Latte prompt',
        plan: plan,
        calibration: cal,
      );

      final loaded = await store.loadEntries();
      expect(loaded, hasLength(1));
      expect(loaded.first.id, saved.id);
      expect(loaded.first.lookTitle, 'Latte Glam');
      expect(loaded.first.calibration?.undertone, 'warm');
      expect(loaded.first.routinePlan.steps, hasLength(6));
      expect(await loaded.first.readAfterBytes(), [5, 6, 7, 8]);

      final stepMatches = ProductMatchService.fallbackForStep(
        step: plan.steps[0],
        calibration: cal,
      );
      await store.saveStepProducts(
        entryId: saved.id,
        stepNumber: 1,
        matches: stepMatches,
      );
      final reloaded = await store.loadEntries();
      expect(reloaded.first.productsByStep[1], hasLength(3));
      expect(
        reloaded.first.productsByStep[1]!.first.productName,
        stepMatches.first.productName,
      );

      await store.deleteEntry(saved.id);
      expect(await store.loadEntries(), isEmpty);
      expect(await File(saved.afterImagePath).exists(), isFalse);
    });
  });
}
