import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../engine/explore_step_baker.dart';
import '../models/explore_look_models.dart';

/// High-frame-rate 60fps `CustomPainter` rendering pre-baked progressive
/// makeup reveals, smooth auto-zoom, and movement-only MediaPipe guides.
class ExploreRoutinePainter extends CustomPainter {
  static const Color _guideRose = Color(0xFFE0537E);
  static const Color _guidePearl = Color(0xFFFAF5F2);
  static const Color _guideChampagne = Color(0xFFFDECEF);
  static const Color _guideInkHalo = Color(0xFF382321);

  final ExploreBakedResult baked;
  final ExploreLookStep currentStep;
  final int prevStepIndex;
  final int currStepIndex;
  final int totalSteps;
  final double transitionT;
  final double animPhase;
  final double zoomFactor;
  final Offset zoomFocusNorm;
  final bool showGuides;
  final bool peekBare;
  final bool peekFinal;

  const ExploreRoutinePainter({
    required this.baked,
    required this.currentStep,
    required this.prevStepIndex,
    required this.currStepIndex,
    required this.totalSteps,
    required this.transitionT,
    required this.animPhase,
    required this.zoomFactor,
    required this.zoomFocusNorm,
    required this.showGuides,
    required this.peekBare,
    required this.peekFinal,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;

    final imgSize = Size(
      baked.beforeImage.width.toDouble(),
      baked.beforeImage.height.toDouble(),
    );

    // Subtle full-bleed ambient backdrop (zero blur cost) behind contain portrait.
    final coverFit = applyBoxFit(BoxFit.cover, imgSize, size);
    final coverRect = Alignment.center.inscribe(coverFit.destination, Offset.zero & size);
    canvas.drawImageRect(
      baked.beforeImage,
      Offset.zero & imgSize,
      coverRect,
      Paint()
        ..filterQuality = FilterQuality.low
        ..color = const Color.fromRGBO(255, 255, 255, 0.22),
    );

    final fitted = applyBoxFit(BoxFit.contain, imgSize, size);
    final baseRect = const Alignment(0.0, -0.18).inscribe(
      fitted.destination,
      Offset.zero & size,
    );

    final focusCanvas = Offset(
      baseRect.left + zoomFocusNorm.dx * baseRect.width,
      baseRect.top + zoomFocusNorm.dy * baseRect.height,
    );

    final zoomedAnchorY = currentStep.zoomTarget == ExploreZoomTarget.lip
        ? size.height * 0.42
        : size.height * 0.38;
    final restCenter = Offset(size.width * 0.5, size.height * 0.5);
    final zoomBlend = ((zoomFactor - 1.0) / 0.85).clamp(0.0, 1.0);
    final targetScreenCenter = Offset.lerp(
      restCenter,
      Offset(size.width * 0.5, zoomedAnchorY),
      zoomBlend,
    )!;
    final effectiveFocus = Offset.lerp(restCenter, focusCanvas, zoomBlend)!;

    canvas.save();
    canvas.clipRect(Offset.zero & size);
    canvas.translate(targetScreenCenter.dx, targetScreenCenter.dy);
    canvas.scale(zoomFactor);
    canvas.translate(-effectiveFocus.dx, -effectiveFocus.dy);

    _paintStepImages(canvas, baseRect, imgSize);

    if (showGuides && !peekBare && !peekFinal && baked.geometry != null) {
      final scaleToStage = baseRect.width / math.max(1.0, imgSize.width);
      canvas.save();
      canvas.translate(baseRect.left, baseRect.top);
      canvas.scale(scaleToStage);

      final unitPx = _computeUnitStroke(scaleToStage);
      _paintAnimations(
        canvas: canvas,
        geo: baked.geometry!,
        step: currentStep,
        u: unitPx,
        t: animPhase,
      );

      canvas.restore();
    }

    canvas.restore();
  }

  double _computeUnitStroke(double stageScale) {
    final targetScaleMult = switch (currentStep.zoomTarget) {
      ExploreZoomTarget.full => 1.0,
      ExploreZoomTarget.eye => 0.55,
      ExploreZoomTarget.lip => 0.62,
    };
    final zoomT = ((zoomFactor - 1.0) / 0.85).clamp(0.0, 1.0);
    final strokeMult = ui.lerpDouble(1.0, targetScaleMult, zoomT) ?? 1.0;
    const screenNominalDp = 2.4;
    final screenPx = screenNominalDp * strokeMult;
    final totalCanvasScale = math.max(0.1, zoomFactor * stageScale);
    return screenPx / totalCanvasScale;
  }

  void _paintStepImages(Canvas canvas, Rect destRect, Size imgSize) {
    final srcRect = Offset.zero & imgSize;
    final basePaint = Paint()..filterQuality = FilterQuality.high;

    if (peekBare) {
      canvas.drawImageRect(baked.beforeImage, srcRect, destRect, basePaint);
      return;
    }

    if (peekFinal) {
      canvas.drawImageRect(baked.beforeImage, srcRect, destRect, basePaint);
      _drawAlignedAfter(canvas, destRect, imgSize, 1.0);
      return;
    }

    final steps = baked.bakedSteps;
    if (steps.isEmpty) {
      canvas.drawImageRect(baked.beforeImage, srcRect, destRect, basePaint);
      final denom = math.max(1, totalSteps - 1);
      final prevA = (prevStepIndex / denom).clamp(0.0, 1.0);
      final currA = (currStepIndex == totalSteps - 1)
          ? 1.0
          : (currStepIndex / denom).clamp(0.0, 1.0);
      final alpha = ui.lerpDouble(prevA, currA, transitionT) ?? currA;
      _drawAlignedAfter(canvas, destRect, imgSize, alpha);
      return;
    }

    final prevImg = steps[prevStepIndex.clamp(0, steps.length - 1)];
    final currImg = steps[currStepIndex.clamp(0, steps.length - 1)];

    if (identical(prevImg, currImg) || transitionT >= 0.999) {
      canvas.drawImageRect(currImg, srcRect, destRect, basePaint);
      return;
    }

    canvas.drawImageRect(prevImg, srcRect, destRect, basePaint);
    final fadePaint = Paint()
      ..filterQuality = FilterQuality.high
      ..color = Color.fromRGBO(255, 255, 255, transitionT.clamp(0.0, 1.0));
    canvas.drawImageRect(currImg, srcRect, destRect, fadePaint);
  }

  void _drawAlignedAfter(
    Canvas canvas,
    Rect destRect,
    Size beforeImgSize,
    double alpha,
  ) {
    if (alpha <= 0.001) return;
    final afterImg = baked.afterImage;
    final afterSrc = Offset.zero &
        Size(afterImg.width.toDouble(), afterImg.height.toDouble());
    final scaleToStage = destRect.width / math.max(1.0, beforeImgSize.width);

    canvas.save();
    canvas.clipRect(destRect);
    canvas.translate(destRect.left, destRect.top);
    canvas.scale(scaleToStage);
    baked.alignment.applyToCanvas(canvas);
    canvas.drawImageRect(
      afterImg,
      afterSrc,
      afterSrc,
      Paint()
        ..filterQuality = FilterQuality.high
        ..color = Color.fromRGBO(255, 255, 255, alpha.clamp(0.0, 1.0)),
    );
    canvas.restore();
  }

  static double _subPhase(double t, double start, double end) {
    if (end <= start) return t;
    final span = end - start;
    return ((t - start) / span).clamp(0.0, 1.0);
  }

  static double _subVisibility(double t, double start, double end) {
    if (t < start || t > end) return 0.0;
    final local = (t - start) / math.max(0.01, end - start);
    if (local < 0.14) return local / 0.14;
    if (local > 0.84) return (1.0 - local) / 0.16;
    return 1.0;
  }

  void _paintAnimations({
    required Canvas canvas,
    required FaceGeometry geo,
    required ExploreLookStep step,
    required double u,
    required double t,
  }) {
    final isSculptStep =
        step.animations.contains(ExploreAnimationType.cheekHollowContourSweep) &&
        step.animations.contains(ExploreAnimationType.cheekboneAndNoseHighlight);
    final isCheekStep =
        step.animations.contains(ExploreAnimationType.blushAppleToTempleDrape) &&
        step.animations.contains(ExploreAnimationType.blushNoseBridgeKiss);
    final isCreaseStep =
        step.animations.contains(ExploreAnimationType.creaseWindshieldWiper) &&
        step.animations.contains(ExploreAnimationType.outerVSmokeTap);
    final isLidStep =
        step.animations.contains(ExploreAnimationType.centerLidTap) &&
        step.animations.contains(ExploreAnimationType.smudgedUpperLashLiner);
    final isLipStep =
        step.animations.contains(ExploreAnimationType.lipPerimeterTraceWithBlur) &&
        step.animations.contains(ExploreAnimationType.lipCenterGlazePulse);

    for (final anim in step.animations) {
      switch (anim) {
        case ExploreAnimationType.foundationBlend:
          _drawFoundationBlend(canvas, geo, u, t);
        case ExploreAnimationType.underEyeConcealerTap:
          _drawUnderEyeConcealerTap(canvas, geo, u, t);
        case ExploreAnimationType.cheekHollowContourSweep:
          final subT = isSculptStep ? _subPhase(t, 0.0, 0.68) : t;
          final vis = isSculptStep ? _subVisibility(t, 0.0, 0.72) : 1.0;
          if (vis > 0.01) {
            _drawHollowContourSweep(canvas, geo, u, subT, opacity: vis);
          }
        case ExploreAnimationType.foreheadTempleBronzeArc:
          final subT = isSculptStep ? _subPhase(t, 0.0, 0.68) : t;
          final vis = isSculptStep ? _subVisibility(t, 0.0, 0.72) : 1.0;
          if (vis > 0.01) {
            _drawForeheadTempleBronzeArc(canvas, geo, u, subT, opacity: vis);
          }
        case ExploreAnimationType.jawlineContourSweep:
          final subT = isSculptStep ? _subPhase(t, 0.08, 0.74) : t;
          final vis = isSculptStep ? _subVisibility(t, 0.04, 0.78) : 1.0;
          if (vis > 0.01) {
            _drawJawlineContourSweep(canvas, geo, u, subT, opacity: vis);
          }
        case ExploreAnimationType.cheekboneAndNoseHighlight:
          final subT = isSculptStep ? _subPhase(t, 0.48, 1.0) : t;
          final vis = isSculptStep ? _subVisibility(t, 0.44, 1.0) : 1.0;
          if (vis > 0.01) {
            _drawCheekboneAndNoseHighlight(canvas, geo, u, subT, opacity: vis);
          }
        case ExploreAnimationType.blushAppleToTempleDrape:
          final subT = isCheekStep ? _subPhase(t, 0.0, 0.74) : t;
          final vis = isCheekStep ? _subVisibility(t, 0.0, 0.78) : 1.0;
          if (vis > 0.01) {
            _drawBlushAppleToTempleDrape(canvas, geo, u, subT, opacity: vis);
          }
        case ExploreAnimationType.blushApplesTap:
          _drawBlushApplesTap(canvas, geo, u, t);
        case ExploreAnimationType.blushUnderEyeIgari:
          _drawBlushUnderEyeIgari(canvas, geo, u, t);
        case ExploreAnimationType.blushNoseBridgeKiss:
          final subT = isCheekStep ? _subPhase(t, 0.52, 1.0) : t;
          final vis = isCheekStep ? _subVisibility(t, 0.48, 1.0) : 1.0;
          if (vis > 0.01) {
            _drawBlushNoseBridgeKiss(canvas, geo, u, subT, opacity: vis);
          }
        case ExploreAnimationType.creaseWindshieldWiper:
          final subT = isCreaseStep ? _subPhase(t, 0.0, 0.64) : t;
          final vis = isCreaseStep ? _subVisibility(t, 0.0, 0.68) : 1.0;
          if (vis > 0.01) {
            _drawCreaseWindshieldWiper(canvas, geo, u, subT, opacity: vis);
          }
        case ExploreAnimationType.outerVSmokeTap:
          final subT = isCreaseStep ? _subPhase(t, 0.40, 1.0) : t;
          final vis = isCreaseStep ? _subVisibility(t, 0.36, 1.0) : 1.0;
          if (vis > 0.01) {
            _drawOuterVSmokeTap(canvas, geo, u, subT, opacity: vis);
          }
        case ExploreAnimationType.centerLidTap:
          final subT = isLidStep ? _subPhase(t, 0.0, 0.56) : t;
          final vis = isLidStep ? _subVisibility(t, 0.0, 0.60) : 1.0;
          if (vis > 0.01) {
            _drawCenterLidTap(canvas, geo, u, subT, opacity: vis);
          }
        case ExploreAnimationType.innerCornerDot:
          _drawInnerCornerDot(canvas, geo, u, t);
        case ExploreAnimationType.lowerLashSmudge:
          final subT = isCreaseStep ? _subPhase(t, 0.44, 1.0) : t;
          final vis = isCreaseStep ? _subVisibility(t, 0.40, 1.0) : 1.0;
          if (vis > 0.01) {
            _drawLowerLashSmudge(canvas, geo, u, subT, opacity: vis);
          }
        case ExploreAnimationType.aegyoSalHighlight:
          _drawAegyoSalHighlight(canvas, geo, u, t);
        case ExploreAnimationType.smudgedUpperLashLiner:
          final subT = isLidStep ? _subPhase(t, 0.36, 0.92) : t;
          final vis = isLidStep ? _subVisibility(t, 0.32, 0.96) : 1.0;
          if (vis > 0.01) {
            _drawSmudgedUpperLashLiner(canvas, geo, u, subT, opacity: vis);
          }
        case ExploreAnimationType.softOuterWingFlick:
          _drawOuterWing(canvas, geo, u, t, isSiren: false);
        case ExploreAnimationType.sirenInnerAndOuterWing:
          _drawOuterWing(canvas, geo, u, t, isSiren: true);
          _drawSirenInnerBeaks(canvas, geo, u, t);
        case ExploreAnimationType.puppyDownwardWing:
          _drawPuppyDownwardWing(canvas, geo, u, t);
        case ExploreAnimationType.tightlineTrace:
          _drawTightlineTrace(canvas, geo, u, t);
        case ExploreAnimationType.naturalLashLift:
          final subT = isLidStep ? _subPhase(t, 0.48, 1.0) : t;
          final vis = isLidStep ? _subVisibility(t, 0.44, 1.0) : 1.0;
          if (vis > 0.01) {
            _drawNaturalLashLift(canvas, geo, u, subT, opacity: vis);
          }
        case ExploreAnimationType.browFeatherUpArrows:
          _drawBrowFeatherUpArrows(canvas, geo, u, t);
        case ExploreAnimationType.browArchTailSculpt:
          _drawBrowArchTailSculpt(canvas, geo, u, t);
        case ExploreAnimationType.lipPerimeterTraceWithBlur:
          final subT = isLipStep ? _subPhase(t, 0.0, 0.50) : t;
          final vis = isLipStep ? _subVisibility(t, 0.0, 0.54) : 1.0;
          if (vis > 0.01) {
            _drawLipPerimeterTraceWithBlur(canvas, geo, u, subT, opacity: vis);
          }
        case ExploreAnimationType.lipBodyFillTaps:
          final subT = isLipStep ? _subPhase(t, 0.30, 0.78) : t;
          final vis = isLipStep ? _subVisibility(t, 0.26, 0.82) : 1.0;
          if (vis > 0.01) {
            _drawLipBodyFillTaps(canvas, geo, u, subT, opacity: vis);
          }
        case ExploreAnimationType.lipCenterGlazePulse:
          final subT = isLipStep ? _subPhase(t, 0.56, 1.0) : t;
          final vis = isLipStep ? _subVisibility(t, 0.52, 1.0) : 1.0;
          if (vis > 0.01) {
            _drawLipCenterGlazePulse(canvas, geo, u, subT, opacity: vis);
          }
      }
    }
  }

  // ---------------------------------------------------------------------------
  // Pure-Motion MediaPipe Animation Primitives
  // ---------------------------------------------------------------------------

  void _drawFoundationBlend(Canvas canvas, FaceGeometry geo, double u, double t) {
    // 1. Full-face dashed boundary + soft wash showing the exact spread area
    //    (matching how blush uses a dashed outline to mark spread boundaries).
    final faceZone = FaceGeometry.smoothClosedPath(geo.faceOval, expand: 0.99);
    final zonePulse = 0.65 + 0.35 * math.sin(t * math.pi * 2);
    _drawSoftZoneWash(
      canvas,
      faceZone,
      u * 5.0,
      _guideChampagne.withValues(alpha: 0.14 * zonePulse),
    );
    _drawDashedPath(
      canvas,
      faceZone,
      u * 0.9,
      _guidePearl.withValues(alpha: 0.72),
      dash: u * 3.2,
      gap: u * 2.2,
    );

    // 2. Center tap dots where foundation starts.
    final tapVis = _subVisibility(t, 0.0, 0.56);
    if (tapVis > 0.01) {
      _drawPulsingTapPoints(
        canvas,
        [
          geo.landmark(9),
          geo.landmark(197),
          geo.landmark(50),
          geo.landmark(280),
          geo.landmark(152),
        ],
        u * 1.15,
        _subPhase(t, 0.0, 0.52),
        _guidePearl.withValues(alpha: tapVis),
      );
    }

    // 3. Fanning outward buffing strokes from center dots to the faceOval border.
    final buffT = _subPhase(t, 0.24, 1.0);
    final buffVis = _subVisibility(t, 0.20, 1.0);
    if (buffVis > 0.01) {
      final foreheadCenter = geo.landmark(9);
      final foreheadUp = FaceGeometry.smoothOpenPath([foreheadCenter, geo.landmark(10)]);
      final foreheadL = FaceGeometry.smoothOpenPath([foreheadCenter, geo.landmark(103)]);
      final foreheadR = FaceGeometry.smoothOpenPath([foreheadCenter, geo.landmark(332)]);
      final cheekHighL = FaceGeometry.smoothOpenPath([geo.landmark(50), geo.landmark(127)]);
      final cheekHighR = FaceGeometry.smoothOpenPath([geo.landmark(280), geo.landmark(356)]);
      final cheekOutL = FaceGeometry.smoothOpenPath([geo.landmark(50), geo.landmark(234)]);
      final cheekOutR = FaceGeometry.smoothOpenPath([geo.landmark(280), geo.landmark(454)]);
      final chinL = FaceGeometry.smoothOpenPath([geo.landmark(152), geo.landmark(172)]);
      final chinR = FaceGeometry.smoothOpenPath([geo.landmark(152), geo.landmark(397)]);

      for (final p in [
        foreheadUp,
        foreheadL,
        foreheadR,
        cheekHighL,
        cheekHighR,
        cheekOutL,
        cheekOutR,
        chinL,
        chinR,
      ]) {
        _drawSoftBandRibbon(
          canvas,
          p,
          u * 5.2,
          _guideChampagne.withValues(alpha: 0.16 * buffVis),
        );
        _drawAnimatedSweep(
          canvas,
          p,
          u * 1.0,
          buffT,
          _guidePearl.withValues(alpha: buffVis),
          showArrow: true,
        );
      }
    }
  }

  void _drawUnderEyeConcealerTap(Canvas canvas, FaceGeometry geo, double u, double t) {
    for (final eye in [geo.leftEye, geo.rightEye]) {
      final path = FaceGeometry.smoothClosedPath(eye.underEye);
      _drawDashedPath(canvas, path, u * 0.85, _guidePearl.withValues(alpha: 0.72), dash: u * 3.0, gap: u * 2.2);
      final spots = [
        eye.local(eye.innerCorner, 0.06, -0.26),
        Offset.lerp(eye.lower[5], eye.underEye[12], 0.55)!,
        eye.local(eye.outerCorner, 0.14, -0.22),
      ];
      _drawPulsingTapPoints(canvas, spots, u, t, _guidePearl);
    }
  }

  void _drawHollowContourSweep(
    Canvas canvas,
    FaceGeometry geo,
    double u,
    double t, {
    double opacity = 1.0,
  }) {
    final pL = FaceGeometry.smoothOpenPath(geo.hollowPathL);
    final pR = FaceGeometry.smoothOpenPath(geo.hollowPathR);
    _drawSoftBandRibbon(canvas, pL, u * 6.5, _guideInkHalo.withValues(alpha: 0.24 * opacity));
    _drawSoftBandRibbon(canvas, pR, u * 6.5, _guideInkHalo.withValues(alpha: 0.24 * opacity));
    _drawAnimatedSweep(canvas, pL, u * 1.05, t, _guideChampagne.withValues(alpha: opacity), showArrow: true);
    _drawAnimatedSweep(canvas, pR, u * 1.05, t, _guideChampagne.withValues(alpha: opacity), showArrow: true);
  }

  void _drawForeheadTempleBronzeArc(
    Canvas canvas,
    FaceGeometry geo,
    double u,
    double t, {
    double opacity = 1.0,
  }) {
    final pts = geo.foreheadPerimeter;
    final mid = pts.length ~/ 2;
    final leftArc = FaceGeometry.smoothOpenPath(pts.sublist(0, mid + 1).reversed.toList());
    final rightArc = FaceGeometry.smoothOpenPath(pts.sublist(mid));
    _drawSoftBandRibbon(canvas, leftArc, u * 6.0, _guideInkHalo.withValues(alpha: 0.22 * opacity));
    _drawSoftBandRibbon(canvas, rightArc, u * 6.0, _guideInkHalo.withValues(alpha: 0.22 * opacity));
    _drawAnimatedSweep(canvas, leftArc, u * 1.05, t, _guideChampagne.withValues(alpha: opacity), showArrow: true);
    _drawAnimatedSweep(canvas, rightArc, u * 1.05, t, _guideChampagne.withValues(alpha: opacity), showArrow: true);
  }

  void _drawJawlineContourSweep(
    Canvas canvas,
    FaceGeometry geo,
    double u,
    double t, {
    double opacity = 1.0,
  }) {
    final jL = FaceGeometry.smoothOpenPath(geo.jawlineL.sublist(2, 8));
    final jR = FaceGeometry.smoothOpenPath(geo.jawlineR.sublist(2, 8));
    _drawSoftBandRibbon(canvas, jL, u * 5.4, _guideInkHalo.withValues(alpha: 0.20 * opacity));
    _drawSoftBandRibbon(canvas, jR, u * 5.4, _guideInkHalo.withValues(alpha: 0.20 * opacity));
    _drawAnimatedSweep(canvas, jL, u * 0.95, t, _guideChampagne.withValues(alpha: opacity), showArrow: true);
    _drawAnimatedSweep(canvas, jR, u * 0.95, t, _guideChampagne.withValues(alpha: opacity), showArrow: true);
  }

  void _drawCheekboneAndNoseHighlight(
    Canvas canvas,
    FaceGeometry geo,
    double u,
    double t, {
    double opacity = 1.0,
  }) {
    final highL = FaceGeometry.smoothOpenPath([
      geo.landmark(118),
      geo.landmark(117),
      geo.landmark(111),
      geo.landmark(127),
    ]);
    final highR = FaceGeometry.smoothOpenPath([
      geo.landmark(347),
      geo.landmark(346),
      geo.landmark(340),
      geo.landmark(356),
    ]);
    final nose = FaceGeometry.smoothOpenPath(geo.noseBridge.sublist(0, 5));

    for (final p in [highL, highR, nose]) {
      _drawSoftBandRibbon(canvas, p, u * 4.6, _guidePearl.withValues(alpha: 0.26 * opacity));
      _drawAnimatedSweep(canvas, p, u * 0.95, t, _guidePearl.withValues(alpha: opacity), showArrow: false);
    }
    _drawGlowOrb(canvas, geo.landmark(197), u * 2.8, t, _guidePearl.withValues(alpha: opacity));
    _drawGlowOrb(canvas, geo.landmark(117), u * 2.5, (t + 0.25) % 1.0, _guidePearl.withValues(alpha: opacity));
    _drawGlowOrb(canvas, geo.landmark(346), u * 2.5, (t + 0.25) % 1.0, _guidePearl.withValues(alpha: opacity));
  }

  void _drawBlushAppleToTempleDrape(
    Canvas canvas,
    FaceGeometry geo,
    double u,
    double t, {
    double opacity = 1.0,
  }) {
    final cloudL = FaceGeometry.smoothClosedPath(geo.blushL, expand: 1.04);
    final cloudR = FaceGeometry.smoothClosedPath(geo.blushR, expand: 1.04);
    final pulse = 0.72 + 0.28 * math.sin(t * math.pi * 2);

    _drawSoftZoneWash(canvas, cloudL, u * 4.5, _guideRose.withValues(alpha: 0.22 * pulse * opacity));
    _drawSoftZoneWash(canvas, cloudR, u * 4.5, _guideRose.withValues(alpha: 0.22 * pulse * opacity));
    _drawDashedPath(canvas, cloudL, u * 0.85, _guideRose.withValues(alpha: 0.65 * opacity), dash: u * 3.0, gap: u * 2.1);
    _drawDashedPath(canvas, cloudR, u * 0.85, _guideRose.withValues(alpha: 0.65 * opacity), dash: u * 3.0, gap: u * 2.1);

    _drawAnimatedSweep(canvas, FaceGeometry.smoothOpenPath(geo.blushPathL), u * 1.2, t, _guideRose.withValues(alpha: opacity), showArrow: true);
    _drawAnimatedSweep(canvas, FaceGeometry.smoothOpenPath(geo.blushPathR), u * 1.2, t, _guideRose.withValues(alpha: opacity), showArrow: true);
  }

  void _drawBlushApplesTap(Canvas canvas, FaceGeometry geo, double u, double t) {
    _drawDashedPath(
      canvas,
      FaceGeometry.smoothClosedPath(geo.blushL, expand: 0.96),
      u * 0.9,
      _guideRose.withValues(alpha: 0.75),
      dash: u * 2.8,
      gap: u * 2.0,
    );
    _drawDashedPath(
      canvas,
      FaceGeometry.smoothClosedPath(geo.blushR, expand: 0.96),
      u * 0.9,
      _guideRose.withValues(alpha: 0.75),
      dash: u * 2.8,
      gap: u * 2.0,
    );
    _drawPulsingTapPoints(
      canvas,
      [geo.landmark(50), geo.landmark(117), geo.landmark(280), geo.landmark(346)],
      u * 1.15,
      t,
      _guideRose,
    );
  }

  void _drawBlushUnderEyeIgari(Canvas canvas, FaceGeometry geo, double u, double t) {
    for (final eye in [geo.leftEye, geo.rightEye]) {
      final path = FaceGeometry.smoothOpenPath([
        eye.underEye[10],
        eye.underEye[12],
        eye.underEye[14],
        eye.underEye[15],
      ]);
      _drawAnimatedSweep(canvas, path, u * 1.1, t, _guideRose, showArrow: true);
    }
  }

  void _drawBlushNoseBridgeKiss(
    Canvas canvas,
    FaceGeometry geo,
    double u,
    double t, {
    double opacity = 1.0,
  }) {
    final kissPath = FaceGeometry.smoothOpenPath([
      geo.landmark(114),
      geo.landmark(197),
      geo.noseTipPt,
      geo.landmark(343),
    ]);
    _drawSoftBandRibbon(canvas, kissPath, u * 4.8, _guideRose.withValues(alpha: 0.24 * opacity));
    _drawAnimatedSweep(canvas, kissPath, u * 1.1, t, _guideRose.withValues(alpha: opacity), showArrow: true);
    _drawGlowOrb(canvas, geo.noseTipPt, u * 2.8, t, _guideRose.withValues(alpha: opacity));
  }

  void _drawCreaseWindshieldWiper(
    Canvas canvas,
    FaceGeometry geo,
    double u,
    double t, {
    double opacity = 1.0,
  }) {
    final pingPong = 1.0 - (2.0 * t - 1.0).abs();
    for (final eye in [geo.leftEye, geo.rightEye]) {
      final path = FaceGeometry.smoothOpenPath(eye.creaseArcPoints);
      _drawSoftBandRibbon(canvas, path, u * 5.0, _guideRose.withValues(alpha: 0.24 * opacity));
      _drawDashedPath(canvas, path, u * 0.95, _guidePearl.withValues(alpha: 0.78 * opacity), dash: u * 2.4, gap: u * 1.9);
      _drawOscillatingBrushDot(canvas, path, pingPong, u * 1.3, _guideRose.withValues(alpha: opacity));
    }
  }

  void _drawOuterVSmokeTap(
    Canvas canvas,
    FaceGeometry geo,
    double u,
    double t, {
    double opacity = 1.0,
  }) {
    for (final eye in [geo.leftEye, geo.rightEye]) {
      final vTop = eye.local(eye.outerCorner, -0.14, 0.24);
      final vVertex = eye.local(eye.outerCorner, 0.08, 0.11);
      final vBottom = eye.local(eye.outerCorner, -0.12, -0.02);
      final vPath = Path()
        ..moveTo(vTop.dx, vTop.dy)
        ..quadraticBezierTo(vVertex.dx, vVertex.dy, vVertex.dx, vVertex.dy)
        ..lineTo(vBottom.dx, vBottom.dy);
      _drawSoftBandRibbon(canvas, vPath, u * 4.2, _guideInkHalo.withValues(alpha: 0.25 * opacity));
      _drawDashedPath(canvas, vPath, u * 1.0, _guidePearl.withValues(alpha: 0.85 * opacity), dash: u * 2.0, gap: u * 1.6);
      _drawPulsingTapPoints(canvas, [eye.local(eye.outerCorner, -0.03, 0.14), vVertex], u * 1.05, t, _guideRose.withValues(alpha: opacity));
      final outSmoke = FaceGeometry.smoothOpenPath([
        eye.local(eye.outerCorner, 0.02, 0.10),
        eye.local(eye.outerCorner, 0.20, 0.16),
      ]);
      _drawAnimatedSweep(canvas, outSmoke, u * 0.95, t, _guideChampagne.withValues(alpha: opacity), showArrow: true);
    }
  }

  void _drawCenterLidTap(
    Canvas canvas,
    FaceGeometry geo,
    double u,
    double t, {
    double opacity = 1.0,
  }) {
    for (final eye in [geo.leftEye, geo.rightEye]) {
      final crease = eye.creaseArcPoints;
      final centerLid = Offset.lerp(eye.upper[4], crease[2], 0.48)!;
      final midL = Offset.lerp(eye.upper[5], crease[3], 0.45)!;
      final midR = Offset.lerp(eye.upper[3], crease[1], 0.45)!;
      final lidPatch = FaceGeometry.smoothClosedPath([
        eye.upper[5],
        eye.upper[4],
        eye.upper[3],
        crease[1],
        crease[2],
        crease[3],
      ]);
      _drawSoftZoneWash(canvas, lidPatch, u * 3.0, _guidePearl.withValues(alpha: 0.26 * opacity));
      _drawPulsingTapPoints(canvas, [midL, centerLid, midR], u * 1.1, t, _guidePearl.withValues(alpha: opacity));
    }
  }

  void _drawInnerCornerDot(Canvas canvas, FaceGeometry geo, double u, double t) {
    for (final eye in [geo.leftEye, geo.rightEye]) {
      _drawGlowOrb(canvas, eye.local(eye.innerCorner, -0.05, 0.0), u * 2.2, t, _guideChampagne);
    }
  }

  void _drawLowerLashSmudge(
    Canvas canvas,
    FaceGeometry geo,
    double u,
    double t, {
    double opacity = 1.0,
  }) {
    for (final eye in [geo.leftEye, geo.rightEye]) {
      final drop = -eye.upVec * (0.06 * eye.eyeW);
      final pts = [
        for (final p in eye.lower.sublist(1, 7).reversed) p + drop,
      ];
      final smudgePath = FaceGeometry.smoothOpenPath(pts);
      _drawSoftBandRibbon(canvas, smudgePath, u * 3.2, _guideRose.withValues(alpha: 0.22 * opacity));
      _drawAnimatedSweep(canvas, smudgePath, u * 0.95, t, _guideRose.withValues(alpha: opacity), showArrow: true);
    }
  }

  void _drawAegyoSalHighlight(Canvas canvas, FaceGeometry geo, double u, double t) {
    for (final eye in [geo.leftEye, geo.rightEye]) {
      final drop = -eye.upVec * (0.13 * eye.eyeW);
      final pts = [
        for (final p in eye.lower.sublist(2, 7)) p + drop,
      ];
      final path = FaceGeometry.smoothOpenPath(pts);
      _drawAnimatedSweep(canvas, path, u * 0.95, t, _guidePearl, showArrow: false);
      _drawGlowOrb(canvas, pts[pts.length ~/ 2], u * 2.1, t, _guidePearl);
    }
  }

  void _drawSmudgedUpperLashLiner(
    Canvas canvas,
    FaceGeometry geo,
    double u,
    double t, {
    double opacity = 1.0,
  }) {
    for (final eye in [geo.leftEye, geo.rightEye]) {
      final smokedEnd = eye.wingAnchor + eye.eyeOutVec * (0.10 * eye.eyeW) + eye.upVec * (0.04 * eye.eyeW);
      final pts = [
        ...eye.upper.sublist(2, 7).reversed,
        eye.upper[1],
        eye.wingAnchor,
        smokedEnd,
      ];
      final linerPath = FaceGeometry.smoothOpenPath(pts);
      _drawSoftBandRibbon(canvas, linerPath, u * 3.0, _guideInkHalo.withValues(alpha: 0.28 * opacity));
      _drawAnimatedSweep(canvas, linerPath, u * 1.05, t, _guidePearl.withValues(alpha: opacity), showArrow: true);
    }
  }

  void _drawOuterWing(
    Canvas canvas,
    FaceGeometry geo,
    double u,
    double t, {
    required bool isSiren,
  }) {
    for (final eye in [geo.leftEye, geo.rightEye]) {
      final tip = isSiren ? eye.sirenOuterWingTip : eye.softWingTip;
      final ctrl = Offset.lerp(eye.wingAnchor, tip, 0.52)! -
          eye.upVec * (0.012 * eye.eyeW);
      final wingPath = FaceGeometry.smoothOpenPath([
        eye.upper[2],
        eye.upper[1],
        eye.wingAnchor,
        ctrl,
        tip,
      ]);
      _drawAnimatedSweep(canvas, wingPath, u * 1.1, t, _guidePearl, showArrow: true);
    }
  }

  void _drawSirenInnerBeaks(Canvas canvas, FaceGeometry geo, double u, double t) {
    for (final eye in [geo.leftEye, geo.rightEye]) {
      final beakPath = Path()
        ..moveTo(eye.upper[7].dx, eye.upper[7].dy)
        ..lineTo(eye.sirenInnerOrigin.dx, eye.sirenInnerOrigin.dy)
        ..lineTo(eye.sirenInnerTip.dx, eye.sirenInnerTip.dy);
      _drawAnimatedSweep(canvas, beakPath, u * 1.0, t, _guidePearl, showArrow: true);
    }
  }

  void _drawPuppyDownwardWing(Canvas canvas, FaceGeometry geo, double u, double t) {
    for (final eye in [geo.leftEye, geo.rightEye]) {
      final path = FaceGeometry.smoothOpenPath([
        eye.upper[3],
        eye.upper[1],
        eye.wingAnchor,
        eye.puppyWingTip,
      ]);
      _drawAnimatedSweep(canvas, path, u * 1.1, t, _guidePearl, showArrow: true);
    }
  }

  void _drawTightlineTrace(Canvas canvas, FaceGeometry geo, double u, double t) {
    for (final eye in [geo.leftEye, geo.rightEye]) {
      final pts = eye.upper.sublist(1, eye.upper.length - 1);
      _drawAnimatedSweep(canvas, FaceGeometry.smoothOpenPath(pts), u * 0.95, t, _guidePearl, showArrow: false);
    }
  }

  void _drawNaturalLashLift(
    Canvas canvas,
    FaceGeometry geo,
    double u,
    double t, {
    double opacity = 1.0,
  }) {
    for (final eye in [geo.leftEye, geo.rightEye]) {
      for (var k = 0; k < 4; k++) {
        final start = eye.upper[k + 1];
        final tip = start + (eye.upVec * 0.14 + eye.eyeOutVec * (0.08 - k * 0.025)) * eye.eyeW;
        final ctrl = start + eye.eyeOutVec * (0.04 * eye.eyeW);
        final path = Path()
          ..moveTo(start.dx, start.dy)
          ..quadraticBezierTo(ctrl.dx, ctrl.dy, tip.dx, tip.dy);
        _drawAnimatedSweep(
          canvas,
          path,
          u * 0.85,
          (t + k * 0.12) % 1.0,
          _guideChampagne.withValues(alpha: opacity),
          showArrow: true,
        );
      }
    }
  }

  void _drawBrowFeatherUpArrows(Canvas canvas, FaceGeometry geo, double u, double t) {
    for (final eye in [geo.leftEye, geo.rightEye]) {
      final browCloud = FaceGeometry.smoothClosedPath(eye.browFull, expand: 1.05);
      _drawSoftZoneWash(canvas, browCloud, u * 3.0, _guidePearl.withValues(alpha: 0.16));
      for (var k = 0; k < 4; k++) {
        final i = k + 1;
        final base = eye.browLower[i.clamp(0, eye.browLower.length - 1)];
        final tip = eye.browUpper[i.clamp(0, eye.browUpper.length - 1)] +
            eye.upVec * (0.04 * eye.eyeW);
        final path = Path()
          ..moveTo(base.dx, base.dy)
          ..lineTo(tip.dx, tip.dy);
        _drawAnimatedSweep(canvas, path, u * 0.95, (t + k * 0.14) % 1.0, _guidePearl, showArrow: true);
      }
    }
  }

  void _drawBrowArchTailSculpt(Canvas canvas, FaceGeometry geo, double u, double t) {
    for (final eye in [geo.leftEye, geo.rightEye]) {
      final path = FaceGeometry.smoothOpenPath([
        eye.browLower[3],
        eye.browLower[2],
        eye.browLower[1],
        eye.browLower[0],
      ]);
      _drawAnimatedSweep(canvas, path, u * 1.05, t, _guideChampagne, showArrow: true);
    }
  }

  void _drawLipPerimeterTraceWithBlur(
    Canvas canvas,
    FaceGeometry geo,
    double u,
    double t, {
    double opacity = 1.0,
  }) {
    final full = FaceGeometry.smoothClosedPath(geo.lipsOuter);
    _drawDashedPath(canvas, full, u * 0.90, _guidePearl.withValues(alpha: 0.72 * opacity), dash: u * 2.4, gap: u * 1.9);

    final bow = geo.cupidsBowPath;
    final mid = bow.length ~/ 2;
    final leftBow = FaceGeometry.smoothOpenPath(bow.sublist(0, mid + 1).reversed.toList());
    final rightBow = FaceGeometry.smoothOpenPath(bow.sublist(mid));
    _drawAnimatedSweep(canvas, leftBow, u * 1.05, t, _guideRose.withValues(alpha: opacity), showArrow: true);
    _drawAnimatedSweep(canvas, rightBow, u * 1.05, t, _guideRose.withValues(alpha: opacity), showArrow: true);

    final lowerLeft = FaceGeometry.smoothOpenPath([
      geo.landmark(17),
      geo.landmark(84),
      geo.landmark(181),
      geo.landmark(91),
      geo.landmark(146),
      geo.landmark(61),
    ]);
    final lowerRight = FaceGeometry.smoothOpenPath([
      geo.landmark(17),
      geo.landmark(314),
      geo.landmark(405),
      geo.landmark(321),
      geo.landmark(375),
      geo.landmark(291),
    ]);
    final lowerT = (t + 0.15) % 1.0;
    _drawAnimatedSweep(canvas, lowerLeft, u * 1.05, lowerT, _guideRose.withValues(alpha: opacity), showArrow: true);
    _drawAnimatedSweep(canvas, lowerRight, u * 1.05, lowerT, _guideRose.withValues(alpha: opacity), showArrow: true);

    final blurL = FaceGeometry.smoothOpenPath([
      Offset.lerp(geo.landmark(61), geo.landmark(78), 0.35)!,
      Offset.lerp(geo.landmark(84), geo.landmark(87), 0.50)!,
    ]);
    final blurR = FaceGeometry.smoothOpenPath([
      Offset.lerp(geo.landmark(291), geo.landmark(308), 0.35)!,
      Offset.lerp(geo.landmark(314), geo.landmark(317), 0.50)!,
    ]);
    _drawAnimatedSweep(canvas, blurL, u * 0.90, t, _guideChampagne.withValues(alpha: opacity), showArrow: true);
    _drawAnimatedSweep(canvas, blurR, u * 0.90, t, _guideChampagne.withValues(alpha: opacity), showArrow: true);
  }

  void _drawLipBodyFillTaps(
    Canvas canvas,
    FaceGeometry geo,
    double u,
    double t, {
    double opacity = 1.0,
  }) {
    final full = FaceGeometry.smoothClosedPath(geo.lipsOuter);
    _drawSoftZoneWash(canvas, full, u * 3.2, _guideRose.withValues(alpha: 0.22 * opacity));

    final upperCenter = Offset.lerp(geo.landmark(0), geo.landmark(13), 0.56)!;
    final upperL = Offset.lerp(geo.landmark(37), geo.landmark(82), 0.50)!;
    final upperR = Offset.lerp(geo.landmark(267), geo.landmark(312), 0.50)!;
    final lowerL = Offset.lerp(geo.landmark(87), geo.landmark(84), 0.45)!;
    final lowerR = Offset.lerp(geo.landmark(317), geo.landmark(314), 0.45)!;

    _drawPulsingTapPoints(canvas, [upperCenter, upperL, upperR, lowerL, lowerR], u * 1.15, t, _guideRose.withValues(alpha: opacity));
  }

  void _drawLipCenterGlazePulse(
    Canvas canvas,
    FaceGeometry geo,
    double u,
    double t, {
    double opacity = 1.0,
  }) {
    final p1 = geo.landmark(14);
    final p2 = geo.landmark(17);
    final glossCenter = Offset.lerp(p1, p2, 0.46)!;
    final glossLeft = Offset.lerp(geo.landmark(87), geo.landmark(84), 0.48)!;
    final glossRight = Offset.lerp(geo.landmark(317), geo.landmark(314), 0.48)!;
    final bowPeak = geo.landmark(0);

    final glossArc = FaceGeometry.smoothOpenPath([glossLeft, glossCenter, glossRight]);
    _drawSoftBandRibbon(canvas, glossArc, u * 4.5, _guidePearl.withValues(alpha: 0.28 * opacity));
    _drawAnimatedSweep(canvas, glossArc, u * 1.25, t, _guidePearl.withValues(alpha: opacity), showArrow: false);
    _drawGlowOrb(canvas, glossCenter, u * 3.1, t, _guidePearl.withValues(alpha: opacity));
    _drawGlowOrb(canvas, bowPeak, u * 2.0, (t + 0.45) % 1.0, _guideChampagne.withValues(alpha: opacity));
  }

  // ---------------------------------------------------------------------------
  // Shared Precision Drawing Primitives
  // ---------------------------------------------------------------------------

  void _drawDashedPath(
    Canvas canvas,
    Path path,
    double strokeW,
    Color color, {
    required double dash,
    required double gap,
  }) {
    final haloPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeW * 1.9
      ..strokeCap = StrokeCap.round
      ..color = _guideInkHalo.withValues(alpha: 0.28);

    final mainPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeW
      ..strokeCap = StrokeCap.round
      ..color = color;

    for (final metric in path.computeMetrics()) {
      var dist = 0.0;
      while (dist < metric.length) {
        final end = math.min(dist + dash, metric.length);
        final seg = metric.extractPath(dist, end);
        canvas.drawPath(seg, haloPaint);
        canvas.drawPath(seg, mainPaint);
        dist += dash + gap;
      }
    }
  }

  void _drawSoftZoneWash(
    Canvas canvas,
    Path closedZone,
    double blurSigma,
    Color color,
  ) {
    if (color.a <= 0.005) return;
    canvas.drawPath(
      closedZone,
      Paint()
        ..style = PaintingStyle.fill
        ..color = color
        ..maskFilter = ui.MaskFilter.blur(ui.BlurStyle.normal, blurSigma),
    );
  }

  void _drawSoftBandRibbon(
    Canvas canvas,
    Path openPath,
    double width,
    Color color,
  ) {
    if (color.a <= 0.005) return;
    canvas.drawPath(
      openPath,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = width
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..color = color
        ..maskFilter = ui.MaskFilter.blur(ui.BlurStyle.normal, width * 0.42),
    );
  }

  void _drawBrushHead(
    Canvas canvas,
    Offset tip,
    double u,
    Color color,
    double alpha,
  ) {
    if (alpha <= 0.01) return;
    canvas.drawCircle(
      tip,
      u * 4.4,
      Paint()
        ..color = color.withValues(alpha: 0.26 * alpha)
        ..maskFilter = ui.MaskFilter.blur(ui.BlurStyle.normal, u * 1.4),
    );
    canvas.drawCircle(
      tip,
      u * 2.9,
      Paint()..color = _guideInkHalo.withValues(alpha: 0.42 * alpha),
    );
    canvas.drawCircle(
      tip,
      u * 2.2,
      Paint()..color = color.withValues(alpha: 0.96 * alpha),
    );
    canvas.drawCircle(
      tip,
      u * 1.0,
      Paint()..color = Colors.white.withValues(alpha: alpha),
    );
  }

  void _drawAnimatedSweep(
    Canvas canvas,
    Path path,
    double u,
    double t,
    Color color, {
    bool showArrow = true,
  }) {
    final metrics = path.computeMetrics().toList();
    if (metrics.isEmpty) return;

    final headFrac = Curves.easeInOutCubic.transform(t.clamp(0.0, 1.0));
    final tailFrac = math.max(0.0, headFrac - 0.62);
    final fadeAlpha = t < 0.12
        ? t / 0.12
        : (t > 0.85 ? (1.0 - t) / 0.15 : 1.0);
    final effectiveAlpha = (fadeAlpha * color.a).clamp(0.0, 1.0);
    final baseColor = color.withValues(alpha: 1.0);

    _drawDashedPath(
      canvas,
      path,
      u * 0.72,
      _guidePearl.withValues(alpha: 0.34 * effectiveAlpha),
      dash: u * 2.4,
      gap: u * 2.4,
    );

    for (final metric in metrics) {
      if (metric.length < 1.0) continue;

      final tailD = metric.length * tailFrac;
      final headD = metric.length * headFrac;
      if (headD > tailD) {
        final trail = metric.extractPath(tailD, headD);
        canvas.drawPath(
          trail,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = u * 3.2
            ..strokeCap = StrokeCap.round
            ..color = baseColor.withValues(alpha: 0.24 * effectiveAlpha)
            ..maskFilter = ui.MaskFilter.blur(ui.BlurStyle.normal, u * 1.2),
        );
        canvas.drawPath(
          trail,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = u * 2.5
            ..strokeCap = StrokeCap.round
            ..color = _guideInkHalo.withValues(alpha: 0.36 * effectiveAlpha),
        );
        canvas.drawPath(
          trail,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = u * 1.5
            ..strokeCap = StrokeCap.round
            ..color = baseColor.withValues(alpha: 0.96 * effectiveAlpha),
        );
      }

      final tangent = metric.getTangentForOffset(headD.clamp(0.0, metric.length));
      if (tangent != null) {
        final tip = tangent.position;
        final dir = tangent.vector;
        _drawBrushHead(canvas, tip, u, baseColor, effectiveAlpha);
        if (showArrow && headFrac > 0.18) {
          final arrowTip = tip + (dir / math.max(1e-4, dir.distance)) * (u * 3.6);
          _drawArrowHead(canvas, arrowTip, dir, u * 2.8, baseColor.withValues(alpha: effectiveAlpha));
        }
      }
    }
  }

  void _drawOscillatingBrushDot(Canvas canvas, Path path, double frac, double u, Color color) {
    final alpha = color.a;
    final baseColor = color.withValues(alpha: 1.0);
    for (final metric in path.computeMetrics()) {
      final tangent = metric.getTangentForOffset((metric.length * frac).clamp(0.0, metric.length));
      if (tangent == null) continue;
      _drawBrushHead(canvas, tangent.position, u * 1.15, baseColor, alpha);
    }
  }

  void _drawPulsingTapPoints(Canvas canvas, List<Offset> points, double u, double t, Color color) {
    final baseAlpha = color.a;
    final baseColor = color.withValues(alpha: 1.0);
    for (var i = 0; i < points.length; i++) {
      final phase = (t + i * 0.20) % 1.0;
      final ripple = Curves.easeOut.transform(phase);
      final alpha = ((1.0 - ripple) * baseAlpha).clamp(0.0, 1.0);
      final center = points[i];

      canvas.drawCircle(
        center,
        u * (2.2 + 6.4 * ripple),
        Paint()..color = baseColor.withValues(alpha: 0.24 * alpha),
      );
      canvas.drawCircle(
        center,
        u * (2.2 + 6.4 * ripple),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = u * 1.4
          ..color = baseColor.withValues(alpha: 0.92 * alpha),
      );
      canvas.drawCircle(center, u * 2.2, Paint()..color = _guideInkHalo.withValues(alpha: 0.35 * baseAlpha));
      canvas.drawCircle(center, u * 1.6, Paint()..color = Colors.white.withValues(alpha: 0.94 * baseAlpha));
      canvas.drawCircle(center, u * 0.95, Paint()..color = baseColor.withValues(alpha: baseAlpha));
    }
  }

  void _drawGlowOrb(Canvas canvas, Offset center, double radiusBase, double t, Color color) {
    final baseAlpha = color.a;
    final baseColor = color.withValues(alpha: 1.0);
    final pulse = 0.72 + 0.28 * math.sin(t * math.pi * 2);
    canvas.drawCircle(
      center,
      radiusBase * (1.1 + 0.4 * pulse),
      Paint()..color = baseColor.withValues(alpha: 0.25 * pulse * baseAlpha),
    );
    canvas.drawCircle(
      center,
      radiusBase * 0.62,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = radiusBase * 0.28
        ..color = Colors.white.withValues(alpha: 0.92 * baseAlpha),
    );
    canvas.drawCircle(center, radiusBase * 0.28, Paint()..color = baseColor.withValues(alpha: baseAlpha));
  }

  void _drawArrowHead(Canvas canvas, Offset tip, Offset forward, double size, Color color) {
    final len = forward.distance;
    if (len < 1e-4) return;
    final dir = forward / len;
    final back = tip - dir * size;
    final ortho = Offset(-dir.dy, dir.dx) * (size * 0.56);
    final p1 = back + ortho;
    final p2 = back - ortho;

    final arrow = Path()
      ..moveTo(p1.dx, p1.dy)
      ..lineTo(tip.dx, tip.dy)
      ..lineTo(p2.dx, p2.dy);

    canvas.drawPath(
      arrow,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = size * 0.58
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..color = _guideInkHalo.withValues(alpha: 0.38),
    );
    canvas.drawPath(
      arrow,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = size * 0.32
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..color = color,
    );
  }

  @override
  bool shouldRepaint(covariant ExploreRoutinePainter oldDelegate) {
    return oldDelegate.baked != baked ||
        oldDelegate.currStepIndex != currStepIndex ||
        oldDelegate.prevStepIndex != prevStepIndex ||
        oldDelegate.transitionT != transitionT ||
        oldDelegate.animPhase != animPhase ||
        oldDelegate.zoomFactor != zoomFactor ||
        oldDelegate.zoomFocusNorm != zoomFocusNorm ||
        oldDelegate.showGuides != showGuides ||
        oldDelegate.peekBare != peekBare ||
        oldDelegate.peekFinal != peekFinal;
  }
}
