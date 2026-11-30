import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:reglam/features/explore_looks/data/explore_looks_catalog.dart';
import 'package:reglam/features/explore_looks/models/explore_look_models.dart';

void main() {
  group('ExploreLooksCatalog.toastedCopperCaramelGlam', () {
    const look = ExploreLooksCatalog.toastedCopperCaramelGlam;

    test('has 7 movement-focused steps with fullFinal on the final step', () {
      expect(look.id, 'toasted_copper_caramel_glam');
      expect(look.steps.length, 7);

      for (var i = 0; i < look.steps.length; i++) {
        final step = look.steps[i];
        expect(step.stepNumber, i + 1);
        expect(step.kicker, isNotEmpty);
        expect(step.title, isNotEmpty);
        expect(step.movementCue, isNotEmpty);
        expect(step.revealRegions, isNotEmpty);
        expect(step.animations, isNotEmpty);
      }

      // First step covers foundation base
      expect(
        look.steps.first.revealRegions,
        contains(ExploreMaskRegion.foundationBase),
      );
      expect(
        look.steps.first.animations,
        contains(ExploreAnimationType.foundationBlend),
      );

      // Second step covers contour & highlight
      expect(
        look.steps[1].revealRegions,
        contains(ExploreMaskRegion.contourAndGlow),
      );
      expect(
        look.steps[1].animations,
        containsAll([
          ExploreAnimationType.cheekHollowContourSweep,
          ExploreAnimationType.foreheadTempleBronzeArc,
          ExploreAnimationType.jawlineContourSweep,
          ExploreAnimationType.cheekboneAndNoseHighlight,
        ]),
      );

      // Final step includes fullFinal for 100% after-image convergence
      expect(
        look.steps.last.revealRegions,
        contains(ExploreMaskRegion.fullFinal),
      );
      expect(look.steps.last.zoomTarget, ExploreZoomTarget.lip);
    });

    test('keeps step movement cues free of shade/color jargon', () {
      const forbiddenColorTokens = [
        'terracotta',
        'cinnamon',
        'caramel',
        'copper',
        'espresso',
        'champagne',
        'chestnut',
        'almond',
      ];

      for (final step in look.steps) {
        final cueLower = step.movementCue.toLowerCase();
        for (final token in forbiddenColorTokens) {
          expect(
            cueLower.contains(token),
            isFalse,
            reason:
                'Step ${step.stepNumber} movementCue should not contain "$token": ${step.movementCue}',
          );
        }
        for (final sub in step.subCues) {
          final subLower = '${sub.label} ${sub.instruction}'.toLowerCase();
          for (final token in forbiddenColorTokens) {
            expect(
              subLower.contains(token),
              isFalse,
              reason:
                  'Step ${step.stepNumber} subCue should not contain "$token": ${sub.instruction}',
            );
          }
        }
      }
    });
  });

  group('MpZones canonical indices', () {
    test('all landmark indices stay within 468 canonical MediaPipe range', () {
      final allLists = <List<int>>[
        MpZones.faceOval,
        MpZones.jawlineL,
        MpZones.jawlineR,
        MpZones.underEyeL,
        MpZones.underEyeR,
        MpZones.foreheadPerimeter,
        MpZones.noseBridge,
        MpZones.hollowPathL,
        MpZones.hollowPathR,
        MpZones.blushL,
        MpZones.blushR,
        MpZones.blushPathL,
        MpZones.blushPathR,
        MpZones.eyeUpperL,
        MpZones.eyeLowerL,
        MpZones.eyeUpperR,
        MpZones.eyeLowerR,
        MpZones.browLowerL,
        MpZones.browUpperL,
        MpZones.browFullL,
        MpZones.browLowerR,
        MpZones.browUpperR,
        MpZones.browFullR,
        MpZones.lipsOuter,
        MpZones.cupidsBowPath,
      ];

      for (final list in allLists) {
        expect(list, isNotEmpty);
        for (final idx in list) {
          expect(idx, inInclusiveRange(0, 467));
        }
      }

      expect(MpZones.canthusL, 130);
      expect(MpZones.canthusR, 359);
      expect(MpZones.zoomEyeLandmark, 386);
      expect(MpZones.zoomLipLandmark, 14);
    });
  });

  group('AfterAlignment', () {
    test('aspectFit fallback maps identical sizes cleanly', () {
      final a = AfterAlignment.aspectFit(
        srcSize: const Size(500, 700),
        dstSize: const Size(500, 700),
      );
      expect(a.isFallbackAspectFit, isTrue);
      expect(a.scale, closeTo(1.0, 0.001));
      expect(a.rotationRad, 0.0);
      expect(a.transformPoint(const Offset(120, 240)), const Offset(120, 240));
    });

    test('fromNormalizedLandmarks computes eye-anchored similarity transform', () {
      final beforeNorm = List<Offset>.filled(468, const Offset(0.5, 0.5));
      final afterNorm = List<Offset>.filled(468, const Offset(0.5, 0.5));

      beforeNorm[33] = const Offset(0.35, 0.40);
      beforeNorm[133] = const Offset(0.41, 0.40);
      beforeNorm[263] = const Offset(0.65, 0.40);
      beforeNorm[362] = const Offset(0.59, 0.40);

      afterNorm[33] = const Offset(0.35, 0.40);
      afterNorm[133] = const Offset(0.41, 0.40);
      afterNorm[263] = const Offset(0.65, 0.40);
      afterNorm[362] = const Offset(0.59, 0.40);

      final a = AfterAlignment.fromNormalizedLandmarks(
        beforeNorm: beforeNorm,
        afterNorm: afterNorm,
        beforeSize: const Size(400, 600),
        afterSize: const Size(400, 600),
      );

      expect(a.isFallbackAspectFit, isFalse);
      expect(a.scale, closeTo(1.0, 0.01));
      expect(a.rotationRad, closeTo(0.0, 0.01));
    });
  });

  group('FaceGeometry', () {
    List<Offset> makeMockLandmarks() {
      final pts = List<Offset>.filled(478, const Offset(0.5, 0.5));
      pts[10] = const Offset(0.50, 0.18);
      pts[152] = const Offset(0.50, 0.85);
      pts[234] = const Offset(0.24, 0.50);
      pts[454] = const Offset(0.76, 0.50);

      // Left eye landmarks
      pts[33] = const Offset(0.34, 0.42);
      pts[130] = const Offset(0.32, 0.42);
      pts[133] = const Offset(0.42, 0.425);
      pts[159] = const Offset(0.38, 0.405);
      pts[145] = const Offset(0.38, 0.438);

      // Right eye landmarks
      pts[362] = const Offset(0.58, 0.425);
      pts[263] = const Offset(0.66, 0.42);
      pts[359] = const Offset(0.68, 0.42);
      pts[386] = const Offset(0.62, 0.405);
      pts[374] = const Offset(0.62, 0.438);

      // Lips
      pts[14] = const Offset(0.50, 0.70);
      pts[0] = const Offset(0.50, 0.66);
      pts[17] = const Offset(0.50, 0.74);

      return pts;
    }

    test('computes eye anchor, crease points, jawline paths, and zoom targets', () {
      final geo = FaceGeometry.fromNormalized(
        normalizedLandmarks: makeMockLandmarks(),
        canvasSize: const Size(100, 100),
      );

      expect(geo.leftEye.wingAnchor.dx, inInclusiveRange(32.0, 34.0));
      expect(geo.rightEye.wingAnchor.dx, inInclusiveRange(66.0, 68.0));
      expect(geo.leftEye.creaseArcPoints.length, 5);
      expect(geo.rightEye.creaseArcPoints.length, 5);
      expect(geo.jawlineL.length, MpZones.jawlineL.length);
      expect(geo.jawlineR.length, MpZones.jawlineR.length);

      expect(
        geo.zoomCenterNormalized(ExploreZoomTarget.full),
        const Offset(0.5, 0.5),
      );
      expect(
        geo.zoomCenterNormalized(ExploreZoomTarget.eye),
        const Offset(0.62, 0.405),
      );
      expect(
        geo.zoomCenterNormalized(ExploreZoomTarget.lip),
        const Offset(0.50, 0.70),
      );
    });
  });
}
