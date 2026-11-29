import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:reglam/features/glam_routine/models/glam_routine_models.dart';
import 'package:reglam/features/glam_routine/services/glam_routine_generator_service.dart';
import 'package:reglam/features/glam_routine/services/product_match_service.dart';

/// Builds a synthetic 478-landmark face at optional roll angle & eye separation
/// to verify exact canonical index geometry (`0..467` only, no iris dependence).
List<Offset> _syntheticNormalizedFace({
  Offset center = const Offset(0.5, 0.5),
  double eyeHalfSpan = 0.14,
  double rollRad = 0.0,
  double scale = 1.0,
}) {
  final pts = List<Offset>.filled(478, center);
  final c = math.cos(rollRad);
  final s = math.sin(rollRad);

  Offset mapLocal(double lx, double ly) {
    final sx = lx * scale;
    final sy = ly * scale;
    return Offset(
      center.dx + (sx * c - sy * s),
      center.dy + (sx * s + sy * c),
    );
  }

  // Eyes (viewer left = subject right 33..133, viewer right = subject left 263..362)
  pts[33] = mapLocal(-eyeHalfSpan * 1.35, -0.08);
  pts[133] = mapLocal(-eyeHalfSpan * 0.55, -0.08);
  pts[130] = mapLocal(-eyeHalfSpan * 1.44, -0.082);
  const upperL = [246, 161, 160, 159, 158, 157, 173];
  for (var i = 0; i < upperL.length; i++) {
    final t = (i + 1) / (upperL.length + 1);
    pts[upperL[i]] = mapLocal(-eyeHalfSpan * (1.35 - 0.80 * t), -0.10);
  }
  for (final idx in [7, 163, 144, 145, 153, 154, 155]) {
    pts[idx] = mapLocal(-eyeHalfSpan * 0.95, -0.06);
  }

  pts[263] = mapLocal(eyeHalfSpan * 1.35, -0.08);
  pts[362] = mapLocal(eyeHalfSpan * 0.55, -0.08);
  pts[359] = mapLocal(eyeHalfSpan * 1.44, -0.082);
  const upperR = [466, 388, 387, 386, 385, 384, 398];
  for (var i = 0; i < upperR.length; i++) {
    final t = (i + 1) / (upperR.length + 1);
    pts[upperR[i]] = mapLocal(eyeHalfSpan * (1.35 - 0.80 * t), -0.10);
  }
  for (final idx in [249, 390, 373, 374, 380, 381, 382]) {
    pts[idx] = mapLocal(eyeHalfSpan * 0.95, -0.06);
  }

  // Brows (outer -> inner)
  for (var i = 0; i < MpZones.browLowerL.length; i++) {
    final t = i / (MpZones.browLowerL.length - 1);
    pts[MpZones.browLowerL[i]] = mapLocal(-eyeHalfSpan * (1.40 - 0.85 * t), -0.16);
  }
  for (final idx in MpZones.browUpperL) {
    pts[idx] = mapLocal(-eyeHalfSpan * 0.95, -0.19);
  }
  for (var i = 0; i < MpZones.browLowerR.length; i++) {
    final t = i / (MpZones.browLowerR.length - 1);
    pts[MpZones.browLowerR[i]] = mapLocal(eyeHalfSpan * (1.40 - 0.85 * t), -0.16);
  }
  for (final idx in MpZones.browUpperR) {
    pts[idx] = mapLocal(eyeHalfSpan * 0.95, -0.19);
  }

  // Face oval key bounds + nose + lips
  pts[234] = mapLocal(-0.28, 0.0);
  pts[454] = mapLocal(0.28, 0.0);
  pts[10] = mapLocal(0.0, -0.35);
  pts[152] = mapLocal(0.0, 0.38);
  pts[4] = mapLocal(0.0, 0.04);
  pts[13] = mapLocal(0.0, 0.17);
  pts[14] = mapLocal(0.0, 0.21);
  pts[0] = mapLocal(0.0, 0.14);
  pts[61] = mapLocal(-0.09, 0.18);
  pts[291] = mapLocal(0.09, 0.18);

  return pts;
}

void main() {
  group('GlamRoutineModels & JSON parsing', () {
    test('GlamRoutinePlan.fromJson parses 6 steps, strict enums, and fullFinal', () {
      const jsonStr = '''
```json
{
  "lookTitle": "Espresso Siren",
  "steps": [
    {
      "stepNumber": 1,
      "kicker": "Step 1 of 6 • Complexion",
      "title": "Silk Base & Sculpt",
      "action": "Tap luminous concealer under the eyes and sculpt cheek hollows.",
      "tool": "Damp Sponge",
      "shadeName": "Caramel Warm Base",
      "shadeHex": "#c99778",
      "zoomTarget": "full",
      "revealRegions": ["baseComplexion"],
      "animations": ["underEyeConcealerTap", "cheekHollowContourSweep"],
      "mistake": "Pulling sponge roughly",
      "fix": "Bounce gently to blend",
      "hack": "Warm with ring finger first",
      "productMatchName": "Soft-Focus Serum Concealer"
    },
    {
      "stepNumber": 2,
      "kicker": "Step 2 of 6 • Cheeks",
      "title": "Drape Warm Rose Blush",
      "action": "Sweep blush upward toward the outer temples.",
      "tool": "Fluffy Cheek Brush",
      "shadeName": "Toasted Rose",
      "shadeHex": "#B8606E",
      "zoomTarget": "full",
      "revealRegions": ["cheeksBlush"],
      "animations": ["blushDrapeUpTemple"],
      "mistake": "Placing below nose tip",
      "fix": "Lift edges with concealer sponge",
      "hack": "Tap cream blush with fingers",
      "productMatchName": "Velvet Cream Cheek Tint"
    },
    {
      "stepNumber": 3,
      "kicker": "Step 3 of 6 • Eyes",
      "title": "Smoke The Crease",
      "action": "Blend espresso-taupe through the crease and outer V.",
      "tool": "Blending Brush",
      "shadeName": "Roast Cocoa",
      "shadeHex": "#6B4539",
      "zoomTarget": "eye",
      "revealRegions": ["eyeCreaseSmoke"],
      "animations": ["creaseWindshieldWiper", "outerVTap"],
      "mistake": "Bringing dark shadow to inner brow",
      "fix": "Buff top edge with clean brush",
      "hack": "Look straight ahead to map crease",
      "productMatchName": "Matte Cashmere Eyeshadow Quad"
    },
    {
      "stepNumber": 4,
      "kicker": "Step 4 of 6 • Liner",
      "title": "Trace Siren Wing",
      "action": "Extend a razor outer wing and sharp inner tear-duct beak.",
      "tool": "Fine Felt Liner",
      "shadeName": "Espresso Ink",
      "shadeHex": "#261718",
      "zoomTarget": "eye",
      "revealRegions": ["eyeLidAndLiner"],
      "animations": ["sirenInnerAndOuterWing", "outerLashCurlLift"],
      "mistake": "Tugging outer eyelid skin",
      "fix": "Refine edge with pointed swab",
      "hack": "Dot outer angle before connecting",
      "productMatchName": "Micro-Precision Espresso Liner"
    },
    {
      "stepNumber": 5,
      "kicker": "Step 5 of 6 • Brows",
      "title": "Feather Brow Tails",
      "action": "Brush brows up cleanly and sharpen only the arch tail.",
      "tool": "Spoolie + Micro Pencil",
      "shadeName": "Dark Brown",
      "shadeHex": "#3E2D28",
      "zoomTarget": "eye",
      "revealRegions": ["brows"],
      "animations": ["browFeatherUpArrows", "browArchTailSculpt"],
      "mistake": "Heavy boxy brow fronts",
      "fix": "Comb upward to diffuse pigment",
      "hack": "Clean spoolie with mist sets hairs",
      "productMatchName": "Feather-Stroke Brow Pencil"
    },
    {
      "stepNumber": 6,
      "kicker": "Step 6 of 6 • Lips",
      "title": "Glossy Cocoa Ombré",
      "action": "Outline perimeter cleanly and tap rose gloss onto the center.",
      "tool": "Lip Liner + Gloss Wand",
      "shadeName": "Espresso Rose Glaze",
      "shadeHex": "#7A4546",
      "zoomTarget": "lip",
      "revealRegions": ["lips"],
      "animations": ["lipPerimeterOutlineTrace", "lipGlossCenterPulse"],
      "mistake": "Connecting liner sharp above corners",
      "fix": "Blur inner border with finger",
      "hack": "Press balm center first for slip",
      "productMatchName": "Plush Peptide Lip Gloss"
    }
  ]
}
```
''';

      final plan = GlamRoutineGeneratorService.parsePlanOrFallback(jsonStr);

      expect(plan.lookTitle, 'Espresso Siren');
      expect(plan.steps, hasLength(6));
      expect(plan.steps[0].shadeHex, '#C99778');
      expect(plan.steps[0].revealRegions, [MaskRegion.baseComplexion]);
      expect(
        plan.steps[0].animations,
        [
          GuideAnimationType.underEyeConcealerTap,
          GuideAnimationType.cheekHollowContourSweep,
        ],
      );
      expect(plan.steps[3].zoomTarget, ZoomTarget.eye);
      expect(
        plan.steps[3].animations,
        contains(GuideAnimationType.sirenInnerAndOuterWing),
      );
      expect(plan.steps[5].zoomTarget, ZoomTarget.lip);
      // Enforces fullFinal automatically on last step even if omitted in raw JSON.
      expect(
        plan.steps[5].revealRegions,
        containsAll([MaskRegion.lips, MaskRegion.fullFinal]),
      );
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
      expect(plan.steps.length, 6);
      expect(plan.steps.last.revealRegions, contains(MaskRegion.fullFinal));
      expect(
        plan.steps[1].animations,
        contains(GuideAnimationType.blushUnderEyeIgari),
      );
      expect(
        plan.steps[3].animations,
        contains(GuideAnimationType.sirenInnerAndOuterWing),
      );
      expect(plan.steps[0].shadeHex, '#E3BE9E');
    });
  });

  group('MediaPipe AfterAlignment & FaceGeometry', () {
    test('Canonical MpZones indices stay strictly inside 0..467', () {
      final all = <int>[
        ...MpZones.faceOval,
        ...MpZones.underEyeL,
        ...MpZones.underEyeR,
        ...MpZones.foreheadPerimeter,
        ...MpZones.noseBridge,
        MpZones.noseTip,
        ...MpZones.hollowPathL,
        ...MpZones.hollowPathR,
        ...MpZones.blushL,
        ...MpZones.blushR,
        ...MpZones.eyeUpperL,
        ...MpZones.eyeLowerL,
        MpZones.canthusL,
        ...MpZones.eyeUpperR,
        ...MpZones.eyeLowerR,
        MpZones.canthusR,
        ...MpZones.browLowerL,
        ...MpZones.browUpperL,
        ...MpZones.browFullL,
        ...MpZones.browLowerR,
        ...MpZones.browUpperR,
        ...MpZones.browFullR,
        ...MpZones.lipsOuter,
        ...MpZones.cupidsBowPath,
        MpZones.zoomEyeLandmark,
        MpZones.zoomLipLandmark,
      ];
      for (final idx in all) {
        expect(idx, inInclusiveRange(0, 467));
      }
    });

    test('AfterAlignment aligns scaled and slightly shifted afterImage onto beforeImage', () {
      final beforeNorm = _syntheticNormalizedFace(
        center: const Offset(0.50, 0.50),
        scale: 1.0,
      );
      final afterNorm = _syntheticNormalizedFace(
        center: const Offset(0.505, 0.495),
        scale: 1.0,
      );

      final alignment = AfterAlignment.fromNormalizedLandmarks(
        beforeNorm: beforeNorm,
        afterNorm: afterNorm,
        beforeSize: const Size(1080, 1440),
        afterSize: const Size(768, 1024),
      );

      expect(alignment.isFallbackAspectFit, isFalse);
      final beforeEyeMid = Offset(
        ((beforeNorm[33].dx + beforeNorm[133].dx + beforeNorm[263].dx + beforeNorm[362].dx) / 4) *
            1080,
        ((beforeNorm[33].dy + beforeNorm[133].dy + beforeNorm[263].dy + beforeNorm[362].dy) / 4) *
            1440,
      );
      final afterEyeMid = Offset(
        ((afterNorm[33].dx + afterNorm[133].dx + afterNorm[263].dx + afterNorm[362].dx) / 4) *
            768,
        ((afterNorm[33].dy + afterNorm[133].dy + afterNorm[263].dy + afterNorm[362].dy) / 4) *
            1024,
      );

      final mapped = alignment.transformPoint(afterEyeMid);
      expect((mapped - beforeEyeMid).distance, lessThan(0.5));
    });

    test('AfterAlignment falls back to centered aspectFit when afterNorm is null', () {
      final beforeNorm = _syntheticNormalizedFace();
      final alignment = AfterAlignment.fromNormalizedLandmarks(
        beforeNorm: beforeNorm,
        afterNorm: null,
        beforeSize: const Size(1000, 1000),
        afterSize: const Size(500, 500),
      );

      expect(alignment.isFallbackAspectFit, isTrue);
      expect(alignment.scale, closeTo(2.0, 1e-4));
      final mapped = alignment.transformPoint(const Offset(250, 250));
      expect((mapped - const Offset(500, 500)).distance, lessThan(1e-4));
    });

    test('EyeGeo uses exterior canthus 130/359 and maintains tilt-aware orthogonal frame', () {
      const roll = 0.22; // tilted selfie head (~12.6 deg)
      final norm = _syntheticNormalizedFace(rollRad: roll);
      final geo = FaceGeometry.fromNormalized(
        normalizedLandmarks: norm,
        canvasSize: const Size(1000, 1000),
      );

      // Left eye (viewer left, outerCorner=33) and right eye (viewer right, outerCorner=263)
      for (final eye in [geo.leftEye, geo.rightEye]) {
        final dot = eye.eyeOutVec.dx * eye.upVec.dx + eye.eyeOutVec.dy * eye.upVec.dy;
        expect(dot.abs(), lessThan(1e-4));
        expect(eye.wingAnchor, isNot(eye.outerCorner));
        // wingAnchor must sit strictly outward beyond sclera outerCorner
        final outDist =
            (eye.wingAnchor.dx - eye.outerCorner.dx) * eye.eyeOutVec.dx +
            (eye.wingAnchor.dy - eye.outerCorner.dy) * eye.eyeOutVec.dy;
        expect(outDist, greaterThan(0.0));
      }

      final eyeZoom = geo.zoomCenterNormalized(ZoomTarget.eye);
      final lipZoom = geo.zoomCenterNormalized(ZoomTarget.lip);
      expect((eyeZoom - norm[386]).distance, lessThan(1e-5));
      expect((lipZoom - norm[14]).distance, lessThan(1e-5));

      // Verify creaseArcPoints runs outer -> inner without X-crossing browLower.
      for (final eye in [geo.leftEye, geo.rightEye]) {
        final crease = eye.creaseArcPoints;
        expect(
          (crease.first - eye.outerCorner).distance,
          lessThan((crease.first - eye.innerCorner).distance),
        );
        expect(
          (crease.last - eye.innerCorner).distance,
          lessThan((crease.last - eye.outerCorner).distance),
        );
      }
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
}
