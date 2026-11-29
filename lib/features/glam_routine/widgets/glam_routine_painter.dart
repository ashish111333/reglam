import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../engine/glam_step_baker.dart';
import '../models/glam_routine_models.dart';

/// High-frame-rate `CustomPainter` that composites pre-baked progressive
/// step images with smooth cubic cross-fades, smooth camera auto-zoom, and
/// adaptive MediaPipe landmark coaching animations — zero per-frame blur or
/// `saveLayer` cost.
class GlamRoutinePainter extends CustomPainter {
  static const Color _guideRose = Color(0xFFD86E87);
  static const Color _guidePearl = Color(0xFFFAF5F2);
  static const Color _guideChampagne = Color(0xFFF9E4E9);
  static const Color _guideInkHalo = Color(0xFF2F1D21);

  final BakedRoutineResult baked;
  final GlamRoutineStep currentStep;
  final int prevStepIndex;
  final int currStepIndex;
  final int totalSteps;

  /// Cross-fade progress `0.0 -> 1.0` from [prevStepIndex] to [currStepIndex].
  final double transitionT;

  /// Continuous `0.0 -> 1.0` loop driving brush sweeps and pulsing tap rings.
  final double animPhase;

  /// Current smoothly animated zoom scale (`1.0`, `2.35`, `2.55`).
  final double zoomFactor;

  /// Current smoothly animated normalized `[0..1]` focus point on `beforeImage`.
  final Offset zoomFocusNorm;

  final bool showGuides;
  final bool peekBare;
  final bool peekFinal;

  const GlamRoutinePainter({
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

    // Uncropped BoxFit.contain base stage so 1.0x shows the entire face clearly.
    final fitted = applyBoxFit(BoxFit.contain, imgSize, size);
    final baseRect = Alignment(0.0, -0.18).inscribe(
      fitted.destination,
      Offset.zero & size,
    );

    // Focus point in Stage Canvas space before zooming.
    final focusCanvas = Offset(
      baseRect.left + zoomFocusNorm.dx * baseRect.width,
      baseRect.top + zoomFocusNorm.dy * baseRect.height,
    );

    // Place zoomed target in upper-mid open window above the bottom card.
    final zoomedAnchorY = currentStep.zoomTarget == ZoomTarget.lip
        ? size.height * 0.42
        : size.height * 0.38;
    final restCenter = Offset(size.width * 0.5, size.height * 0.5);
    final zoomBlend = ((zoomFactor - 1.0) / 0.95).clamp(0.0, 1.0);
    final targetScreenCenter = Offset.lerp(
      restCenter,
      Offset(size.width * 0.5, zoomedAnchorY),
      zoomBlend,
    )!;
    final effectiveFocus = Offset.lerp(
      restCenter,
      focusCanvas,
      zoomBlend,
    )!;

    canvas.save();
    canvas.clipRect(Offset.zero & size);
    canvas.translate(targetScreenCenter.dx, targetScreenCenter.dy);
    canvas.scale(zoomFactor);
    canvas.translate(-effectiveFocus.dx, -effectiveFocus.dy);

    _paintStepImages(canvas, baseRect, imgSize);

    if (showGuides && !peekBare && !peekFinal && baked.geometry != null) {
      // Map MediaPipe face pixels (in 0..imgSize) into baseRect.
      final scaleToStage = baseRect.width / math.max(1.0, imgSize.width);
      canvas.save();
      canvas.translate(baseRect.left, baseRect.top);
      canvas.scale(scaleToStage);

      final geo = baked.geometry!;
      final unitPx = _computeUnitStroke(scaleToStage);
      _paintAnimations(
        canvas: canvas,
        geo: geo,
        step: currentStep,
        u: unitPx,
        t: animPhase,
      );

      canvas.restore();
    }

    canvas.restore();
  }

  /// Screen-consistent, zoom-attenuated stroke unit converted into FaceGeometry space.
  double _computeUnitStroke(double stageScale) {
    final targetScaleMult = switch (currentStep.zoomTarget) {
      ZoomTarget.full => 1.0,
      ZoomTarget.eye => 0.55,
      ZoomTarget.lip => 0.62,
    };
    final zoomT = ((zoomFactor - 1.0) / 1.35).clamp(0.0, 1.0);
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
      // No-mesh graceful fallback: smooth full cross-fade across steps.
      canvas.drawImageRect(baked.beforeImage, srcRect, destRect, basePaint);
      final denom = math.max(1, totalSteps - 1);
      final prevA = ((prevStepIndex) / denom).clamp(0.0, 1.0);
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

  void _paintAnimations({
    required Canvas canvas,
    required FaceGeometry geo,
    required GlamRoutineStep step,
    required double u,
    required double t,
  }) {
    final accent = _vividAccent(step.shadeColor);

    for (final anim in step.animations) {
      switch (anim) {
        // Complexion
        case GuideAnimationType.underEyeConcealerTap:
          _drawUnderEyeConcealerTap(canvas, geo, u, t, accent);
        case GuideAnimationType.cheekHollowContourSweep:
          _drawHollowContourSweep(canvas, geo, u, t, accent);
        case GuideAnimationType.foreheadBronzeArc:
          _drawForeheadBronzeArc(canvas, geo, u, t, accent);
        case GuideAnimationType.noseContourAndHighlight:
          _drawNoseContourAndHighlight(canvas, geo, u, t, accent);

        // Cheeks
        case GuideAnimationType.blushDrapeUpTemple:
          _drawBlushDrapeUpTemple(canvas, geo, u, t, accent);
        case GuideAnimationType.blushApplesTap:
          _drawBlushApplesTap(canvas, geo, u, t, accent);
        case GuideAnimationType.blushUnderEyeIgari:
          _drawBlushUnderEyeIgari(canvas, geo, u, t, accent);
        case GuideAnimationType.blushNoseBridgeKiss:
          _drawBlushNoseBridgeKiss(canvas, geo, u, t, accent);

        // Eyes (Shadow)
        case GuideAnimationType.creaseWindshieldWiper:
          _drawCreaseWindshieldWiper(canvas, geo, u, t, accent);
        case GuideAnimationType.outerVTap:
          _drawOuterVTap(canvas, geo, u, t, accent);
        case GuideAnimationType.innerLidShimmerTap:
          _drawInnerLidShimmerTap(canvas, geo, u, t, accent);
        case GuideAnimationType.lowerLashSmudge:
          _drawLowerLashSmudge(canvas, geo, u, t, accent);
        case GuideAnimationType.aegyoSalHighlight:
          _drawAegyoSalHighlight(canvas, geo, u, t, accent);

        // Eyes (Liner)
        case GuideAnimationType.softOuterWingFlick:
          _drawOuterWing(canvas, geo, u, t, accent, isSiren: false);
        case GuideAnimationType.sirenInnerAndOuterWing:
          _drawOuterWing(canvas, geo, u, t, accent, isSiren: true);
          _drawSirenInnerBeaks(canvas, geo, u, t, accent);
        case GuideAnimationType.puppyDownwardWing:
          _drawPuppyDownwardWing(canvas, geo, u, t, accent);
        case GuideAnimationType.tightlineTrace:
          _drawTightlineTrace(canvas, geo, u, t, accent);

        // Brows & Lashes
        case GuideAnimationType.browFeatherUpArrows:
          _drawBrowFeatherUpArrows(canvas, geo, u, t, accent);
        case GuideAnimationType.browArchTailSculpt:
          _drawBrowArchTailSculpt(canvas, geo, u, t, accent);
        case GuideAnimationType.outerLashCurlLift:
          _drawOuterLashCurlLift(canvas, geo, u, t, accent);

        // Lips
        case GuideAnimationType.lipPerimeterOutlineTrace:
          _drawLipPerimeterOutlineTrace(canvas, geo, u, t, accent);
        case GuideAnimationType.lipCenterOmbreTap:
          _drawLipCenterOmbreTap(canvas, geo, u, t, accent);
        case GuideAnimationType.lipGlossCenterPulse:
          _drawLipGlossCenterPulse(canvas, geo, u, t, accent);
      }
    }
  }

  // ---------------------------------------------------------------------------
  // 19 Adaptive MediaPipe Animation Primitives (0..467 + Tilt-Aware EyeGeo)
  // ---------------------------------------------------------------------------

  void _drawUnderEyeConcealerTap(
    Canvas canvas,
    FaceGeometry geo,
    double u,
    double t,
    Color accent,
  ) {
    for (final eye in [geo.leftEye, geo.rightEye]) {
      final path = FaceGeometry.smoothClosedPath(eye.underEye);
      _drawDashedPath(canvas, path, u * 0.85, _guidePearl.withValues(alpha: 0.72), dash: u * 3.0, gap: u * 2.2);
      final tapSpots = [
        eye.local(eye.innerCorner, 0.06, -0.26),
        Offset.lerp(eye.lower[5], eye.underEye[12], 0.55)!,
        eye.local(eye.outerCorner, 0.14, -0.22),
      ];
      _drawPulsingTapPoints(canvas, tapSpots, u, t, _guidePearl);
    }
  }

  void _drawHollowContourSweep(
    Canvas canvas,
    FaceGeometry geo,
    double u,
    double t,
    Color accent,
  ) {
    final pathL = FaceGeometry.smoothOpenPath(geo.hollowPathL);
    final pathR = FaceGeometry.smoothOpenPath(geo.hollowPathR);
    _drawAnimatedSweep(canvas, pathL, u, t, _guideChampagne, showArrow: true);
    _drawAnimatedSweep(canvas, pathR, u, t, _guideChampagne, showArrow: true);
  }

  void _drawForeheadBronzeArc(
    Canvas canvas,
    FaceGeometry geo,
    double u,
    double t,
    Color accent,
  ) {
    final pts = geo.foreheadPerimeter;
    final mid = pts.length ~/ 2;
    final leftArc = FaceGeometry.smoothOpenPath(pts.sublist(0, mid + 1).reversed.toList());
    final rightArc = FaceGeometry.smoothOpenPath(pts.sublist(mid));
    _drawAnimatedSweep(canvas, leftArc, u, t, _guideChampagne, showArrow: true);
    _drawAnimatedSweep(canvas, rightArc, u, t, _guideChampagne, showArrow: true);
  }

  void _drawNoseContourAndHighlight(
    Canvas canvas,
    FaceGeometry geo,
    double u,
    double t,
    Color accent,
  ) {
    final wOff = geo.faceW * 0.032;
    final bridge = geo.noseBridge;
    final railL = [for (final p in bridge) Offset(p.dx - wOff, p.dy)];
    final railR = [for (final p in bridge) Offset(p.dx + wOff, p.dy)];
    _drawAnimatedSweep(canvas, FaceGeometry.smoothOpenPath(railL), u * 0.9, t, _guidePearl, showArrow: false);
    _drawAnimatedSweep(canvas, FaceGeometry.smoothOpenPath(railR), u * 0.9, t, _guidePearl, showArrow: false);
    _drawGlowOrb(canvas, geo.noseTipPt, u * 3.0, t, _guidePearl);
    _drawGlowOrb(canvas, bridge[2], u * 2.2, (t + 0.35) % 1.0, _guideChampagne);
  }

  void _drawBlushDrapeUpTemple(
    Canvas canvas,
    FaceGeometry geo,
    double u,
    double t,
    Color accent,
  ) {
    _drawDashedPath(
      canvas,
      FaceGeometry.smoothClosedPath(geo.blushL, expand: 1.05),
      u * 0.85,
      accent.withValues(alpha: 0.65),
      dash: u * 3.2,
      gap: u * 2.2,
    );
    _drawDashedPath(
      canvas,
      FaceGeometry.smoothClosedPath(geo.blushR, expand: 1.05),
      u * 0.85,
      accent.withValues(alpha: 0.65),
      dash: u * 3.2,
      gap: u * 2.2,
    );
    _drawAnimatedSweep(
      canvas,
      FaceGeometry.smoothOpenPath(geo.blushPathL),
      u * 1.15,
      t,
      accent,
      showArrow: true,
    );
    _drawAnimatedSweep(
      canvas,
      FaceGeometry.smoothOpenPath(geo.blushPathR),
      u * 1.15,
      t,
      accent,
      showArrow: true,
    );
  }

  void _drawBlushApplesTap(
    Canvas canvas,
    FaceGeometry geo,
    double u,
    double t,
    Color accent,
  ) {
    _drawDashedPath(
      canvas,
      FaceGeometry.smoothClosedPath(geo.blushL, expand: 0.96),
      u * 0.9,
      accent.withValues(alpha: 0.70),
      dash: u * 2.8,
      gap: u * 2.0,
    );
    _drawDashedPath(
      canvas,
      FaceGeometry.smoothClosedPath(geo.blushR, expand: 0.96),
      u * 0.9,
      accent.withValues(alpha: 0.70),
      dash: u * 2.8,
      gap: u * 2.0,
    );
    _drawPulsingTapPoints(
      canvas,
      [geo.landmark(50), geo.landmark(117), geo.landmark(280), geo.landmark(346)],
      u * 1.1,
      t,
      accent,
    );
  }

  void _drawBlushUnderEyeIgari(
    Canvas canvas,
    FaceGeometry geo,
    double u,
    double t,
    Color accent,
  ) {
    for (final eye in [geo.leftEye, geo.rightEye]) {
      final path = FaceGeometry.smoothOpenPath([
        eye.underEye[10],
        eye.underEye[12],
        eye.underEye[14],
        eye.underEye[15],
      ]);
      _drawAnimatedSweep(canvas, path, u * 1.1, t, accent, showArrow: true);
    }
  }

  void _drawBlushNoseBridgeKiss(
    Canvas canvas,
    FaceGeometry geo,
    double u,
    double t,
    Color accent,
  ) {
    final kissPath = FaceGeometry.smoothOpenPath([
      geo.landmark(114),
      geo.landmark(197),
      geo.noseTipPt,
      geo.landmark(343),
    ]);
    _drawAnimatedSweep(canvas, kissPath, u * 1.0, t, accent, showArrow: false);
    _drawGlowOrb(canvas, geo.noseTipPt, u * 3.1, t, accent);
  }

  void _drawCreaseWindshieldWiper(
    Canvas canvas,
    FaceGeometry geo,
    double u,
    double t,
    Color accent,
  ) {
    final pingPong = 1.0 - (2.0 * t - 1.0).abs();
    for (final eye in [geo.leftEye, geo.rightEye]) {
      final path = FaceGeometry.smoothOpenPath(eye.creaseArcPoints);
      _drawDashedPath(
        canvas,
        path,
        u * 1.0,
        _guidePearl.withValues(alpha: 0.70),
        dash: u * 2.6,
        gap: u * 2.0,
      );
      _drawOscillatingBrushDot(canvas, path, pingPong, u * 1.25, accent);
    }
  }

  void _drawOuterVTap(
    Canvas canvas,
    FaceGeometry geo,
    double u,
    double t,
    Color accent,
  ) {
    for (final eye in [geo.leftEye, geo.rightEye]) {
      final vTop = eye.local(eye.outerCorner, -0.14, 0.24);
      final vVertex = eye.local(eye.outerCorner, 0.08, 0.11);
      final vBottom = eye.local(eye.outerCorner, -0.12, -0.02);
      final vPath = Path()
        ..moveTo(vTop.dx, vTop.dy)
        ..quadraticBezierTo(vVertex.dx, vVertex.dy, vVertex.dx, vVertex.dy)
        ..lineTo(vBottom.dx, vBottom.dy);
      _drawDashedPath(
        canvas,
        vPath,
        u * 1.0,
        _guidePearl.withValues(alpha: 0.85),
        dash: u * 2.0,
        gap: u * 1.6,
      );
      _drawPulsingTapPoints(
        canvas,
        [eye.local(eye.outerCorner, -0.03, 0.14), vVertex],
        u * 0.9,
        t,
        accent,
      );
    }
  }

  void _drawInnerLidShimmerTap(
    Canvas canvas,
    FaceGeometry geo,
    double u,
    double t,
    Color accent,
  ) {
    for (final eye in [geo.leftEye, geo.rightEye]) {
      final crease = eye.creaseArcPoints;
      final lidArc = FaceGeometry.smoothOpenPath([
        eye.local(eye.innerCorner, 0.04, 0.06),
        Offset.lerp(eye.upper[6], crease[3], 0.45)!,
        Offset.lerp(eye.upper[4], crease[2], 0.50)!,
        Offset.lerp(eye.upper[2], crease[1], 0.42)!,
      ]);
      _drawDashedPath(
        canvas,
        lidArc,
        u * 0.85,
        _guideChampagne.withValues(alpha: 0.78),
        dash: u * 2.0,
        gap: u * 1.6,
      );

      final innerLid = Offset.lerp(eye.upper[6], crease[3], 0.42)!;
      final centerLid = Offset.lerp(eye.upper[4], crease[2], 0.48)!;
      final tearDuct = eye.local(eye.innerCorner, -0.05, 0.0);
      _drawPulsingTapPoints(canvas, [innerLid, centerLid], u * 0.95, t, _guidePearl);
      _drawGlowOrb(canvas, tearDuct, u * 2.2, (t + 0.45) % 1.0, _guideChampagne);
    }
  }

  void _drawLowerLashSmudge(
    Canvas canvas,
    FaceGeometry geo,
    double u,
    double t,
    Color accent,
  ) {
    for (final eye in [geo.leftEye, geo.rightEye]) {
      final drop = -eye.upVec * (0.06 * eye.eyeW);
      final pts = [
        for (final p in eye.lower.sublist(1, 7).reversed) p + drop,
      ];
      _drawAnimatedSweep(
        canvas,
        FaceGeometry.smoothOpenPath(pts),
        u * 0.95,
        t,
        accent,
        showArrow: true,
      );
    }
  }

  void _drawAegyoSalHighlight(
    Canvas canvas,
    FaceGeometry geo,
    double u,
    double t,
    Color accent,
  ) {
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

  void _drawOuterWing(
    Canvas canvas,
    FaceGeometry geo,
    double u,
    double t,
    Color accent, {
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

  void _drawSirenInnerBeaks(
    Canvas canvas,
    FaceGeometry geo,
    double u,
    double t,
    Color accent,
  ) {
    for (final eye in [geo.leftEye, geo.rightEye]) {
      final beakPath = Path()
        ..moveTo(eye.upper[7].dx, eye.upper[7].dy)
        ..lineTo(eye.sirenInnerOrigin.dx, eye.sirenInnerOrigin.dy)
        ..lineTo(eye.sirenInnerTip.dx, eye.sirenInnerTip.dy);
      _drawAnimatedSweep(canvas, beakPath, u * 1.0, t, _guidePearl, showArrow: true);
    }
  }

  void _drawPuppyDownwardWing(
    Canvas canvas,
    FaceGeometry geo,
    double u,
    double t,
    Color accent,
  ) {
    for (final eye in [geo.leftEye, geo.rightEye]) {
      final tip = eye.puppyWingTip;
      final path = FaceGeometry.smoothOpenPath([
        eye.upper[3],
        eye.upper[1],
        eye.wingAnchor,
        tip,
      ]);
      _drawAnimatedSweep(canvas, path, u * 1.1, t, _guidePearl, showArrow: true);
    }
  }

  void _drawTightlineTrace(
    Canvas canvas,
    FaceGeometry geo,
    double u,
    double t,
    Color accent,
  ) {
    for (final eye in [geo.leftEye, geo.rightEye]) {
      final pts = eye.upper.sublist(1, eye.upper.length - 1);
      final path = FaceGeometry.smoothOpenPath(pts);
      _drawAnimatedSweep(canvas, path, u * 0.95, t, _guidePearl, showArrow: false);
    }
  }

  void _drawBrowFeatherUpArrows(
    Canvas canvas,
    FaceGeometry geo,
    double u,
    double t,
    Color accent,
  ) {
    for (final eye in [geo.leftEye, geo.rightEye]) {
      for (var k = 0; k < 4; k++) {
        final i = k + 1;
        final base = eye.browLower[i.clamp(0, eye.browLower.length - 1)];
        final tip = eye.browUpper[i.clamp(0, eye.browUpper.length - 1)] +
            eye.upVec * (0.04 * eye.eyeW);
        final path = Path()
          ..moveTo(base.dx, base.dy)
          ..lineTo(tip.dx, tip.dy);
        final localT = (t + k * 0.14) % 1.0;
        _drawAnimatedSweep(canvas, path, u * 0.95, localT, _guidePearl, showArrow: true);
      }
    }
  }

  void _drawBrowArchTailSculpt(
    Canvas canvas,
    FaceGeometry geo,
    double u,
    double t,
    Color accent,
  ) {
    for (final eye in [geo.leftEye, geo.rightEye]) {
      // browLower[2..0] sweeps from mid-arch out toward the tail.
      final path = FaceGeometry.smoothOpenPath([
        eye.browLower[3],
        eye.browLower[2],
        eye.browLower[1],
        eye.browLower[0],
      ]);
      _drawAnimatedSweep(canvas, path, u * 1.05, t, _guideChampagne, showArrow: true);
    }
  }

  void _drawOuterLashCurlLift(
    Canvas canvas,
    FaceGeometry geo,
    double u,
    double t,
    Color accent,
  ) {
    for (final eye in [geo.leftEye, geo.rightEye]) {
      for (var k = 0; k < 3; k++) {
        final start = eye.upper[k];
        final tip = start +
            (eye.upVec * 0.16 + eye.eyeOutVec * (0.12 - k * 0.03)) * eye.eyeW;
        final ctrl = start + eye.eyeOutVec * (0.06 * eye.eyeW);
        final path = Path()
          ..moveTo(start.dx, start.dy)
          ..quadraticBezierTo(ctrl.dx, ctrl.dy, tip.dx, tip.dy);
        _drawAnimatedSweep(
          canvas,
          path,
          u * 0.9,
          (t + k * 0.15) % 1.0,
          _guidePearl,
          showArrow: true,
        );
      }
    }
  }

  void _drawLipPerimeterOutlineTrace(
    Canvas canvas,
    FaceGeometry geo,
    double u,
    double t,
    Color accent,
  ) {
    final full = FaceGeometry.smoothClosedPath(geo.lipsOuter);
    _drawDashedPath(
      canvas,
      full,
      u * 0.90,
      _guidePearl.withValues(alpha: 0.72),
      dash: u * 2.4,
      gap: u * 1.9,
    );

    // Upper cupid's bow dual trace: apex (0) -> left corner (61) & right corner (291).
    final bow = geo.cupidsBowPath;
    final mid = bow.length ~/ 2;
    final leftBow = FaceGeometry.smoothOpenPath(bow.sublist(0, mid + 1).reversed.toList());
    final rightBow = FaceGeometry.smoothOpenPath(bow.sublist(mid));
    _drawAnimatedSweep(canvas, leftBow, u * 1.05, t, accent, showArrow: true);
    _drawAnimatedSweep(canvas, rightBow, u * 1.05, t, accent, showArrow: true);

    // Lower lip border dual trace: center (17) -> left (84..61) & right (314..291).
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
    _drawAnimatedSweep(canvas, lowerLeft, u * 1.05, lowerT, accent, showArrow: true);
    _drawAnimatedSweep(canvas, lowerRight, u * 1.05, lowerT, accent, showArrow: true);
  }

  void _drawLipCenterOmbreTap(
    Canvas canvas,
    FaceGeometry geo,
    double u,
    double t,
    Color accent,
  ) {
    // 1. Short inward blending sweeps from outer corners/edges toward the center
    //    showing "blend inward from the edges".
    final leftInward = FaceGeometry.smoothOpenPath([
      Offset.lerp(geo.landmark(61), geo.landmark(78), 0.35)!,
      Offset.lerp(geo.landmark(84), geo.landmark(87), 0.50)!,
    ]);
    final rightInward = FaceGeometry.smoothOpenPath([
      Offset.lerp(geo.landmark(291), geo.landmark(308), 0.35)!,
      Offset.lerp(geo.landmark(314), geo.landmark(317), 0.50)!,
    ]);
    final upperLeftInward = FaceGeometry.smoothOpenPath([
      Offset.lerp(geo.landmark(61), geo.landmark(185), 0.60)!,
      Offset.lerp(geo.landmark(37), geo.landmark(82), 0.50)!,
    ]);
    final upperRightInward = FaceGeometry.smoothOpenPath([
      Offset.lerp(geo.landmark(291), geo.landmark(409), 0.60)!,
      Offset.lerp(geo.landmark(267), geo.landmark(312), 0.50)!,
    ]);

    _drawAnimatedSweep(canvas, leftInward, u * 1.0, t, accent, showArrow: true);
    _drawAnimatedSweep(canvas, rightInward, u * 1.0, t, accent, showArrow: true);
    _drawAnimatedSweep(canvas, upperLeftInward, u * 0.95, t, accent, showArrow: true);
    _drawAnimatedSweep(canvas, upperRightInward, u * 0.95, t, accent, showArrow: true);

    // 2. Clear dashed center-ombre zone + bold rhythmic center tap ripples.
    final upperCenter = Offset.lerp(geo.landmark(0), geo.landmark(13), 0.56)!;
    final lowerCenter = Offset.lerp(geo.landmark(14), geo.landmark(17), 0.45)!;
    final centerZone = FaceGeometry.smoothClosedPath([
      Offset.lerp(geo.landmark(37), geo.landmark(82), 0.45)!,
      Offset.lerp(geo.landmark(267), geo.landmark(312), 0.45)!,
      Offset.lerp(geo.landmark(314), geo.landmark(317), 0.45)!,
      Offset.lerp(geo.landmark(84), geo.landmark(87), 0.45)!,
    ]);
    _drawDashedPath(
      canvas,
      centerZone,
      u * 0.85,
      _guideChampagne.withValues(alpha: 0.78),
      dash: u * 2.2,
      gap: u * 1.8,
    );

    _drawPulsingTapPoints(
      canvas,
      [upperCenter, lowerCenter],
      u * 1.35,
      t,
      _guidePearl,
    );
  }

  void _drawLipGlossCenterPulse(
    Canvas canvas,
    FaceGeometry geo,
    double u,
    double t,
    Color accent,
  ) {
    final p1 = geo.landmark(14);
    final p2 = geo.landmark(17);
    final glossCenter = Offset.lerp(p1, p2, 0.46)!;
    final glossLeft = Offset.lerp(geo.landmark(87), geo.landmark(84), 0.48)!;
    final glossRight = Offset.lerp(geo.landmark(317), geo.landmark(314), 0.48)!;
    final bowPeak = geo.landmark(0);

    final glossArc = FaceGeometry.smoothOpenPath([glossLeft, glossCenter, glossRight]);
    _drawAnimatedSweep(canvas, glossArc, u * 1.25, t, _guidePearl, showArrow: false);
    _drawGlowOrb(canvas, glossCenter, u * 3.1, t, _guidePearl);
    _drawGlowOrb(canvas, bowPeak, u * 2.0, (t + 0.45) % 1.0, _guideChampagne);
  }

  // ---------------------------------------------------------------------------
  // Shared Precision Rendering Primitives (Midpoint-Bezier + Halo Contrast)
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

    // Fade in smoothly at start and taper cleanly before restart.
    final headFrac = Curves.easeInOutCubic.transform(t.clamp(0.0, 1.0));
    final tailFrac = math.max(0.0, headFrac - 0.58);
    final fadeAlpha = t < 0.12
        ? t / 0.12
        : (t > 0.85 ? (1.0 - t) / 0.15 : 1.0);

    // Subtle anchor dotted rail underneath
    _drawDashedPath(
      canvas,
      path,
      u * 0.72,
      _guidePearl.withValues(alpha: 0.36 * fadeAlpha),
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
            ..strokeWidth = u * 2.4
            ..strokeCap = StrokeCap.round
            ..color = _guideInkHalo.withValues(alpha: 0.34 * fadeAlpha),
        );
        canvas.drawPath(
          trail,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = u * 1.35
            ..strokeCap = StrokeCap.round
            ..color = color.withValues(alpha: 0.94 * fadeAlpha),
        );
      }

      final tangent = metric.getTangentForOffset(headD.clamp(0.0, metric.length));
      if (tangent != null) {
        final tip = tangent.position;
        final dir = tangent.vector;
        if (showArrow && headFrac > 0.18) {
          _drawArrowHead(canvas, tip, dir, u * 3.0, color.withValues(alpha: fadeAlpha));
        } else {
          canvas.drawCircle(
            tip,
            u * 2.1,
            Paint()..color = color.withValues(alpha: fadeAlpha),
          );
          canvas.drawCircle(
            tip,
            u * 1.0,
            Paint()..color = Colors.white.withValues(alpha: fadeAlpha),
          );
        }
      }
    }
  }

  void _drawOscillatingBrushDot(
    Canvas canvas,
    Path path,
    double frac,
    double u,
    Color color,
  ) {
    for (final metric in path.computeMetrics()) {
      final tangent = metric.getTangentForOffset(
        (metric.length * frac).clamp(0.0, metric.length),
      );
      if (tangent == null) continue;
      final p = tangent.position;
      canvas.drawCircle(
        p,
        u * 3.6,
        Paint()..color = _guideInkHalo.withValues(alpha: 0.30),
      );
      canvas.drawCircle(
        p,
        u * 2.6,
        Paint()..color = color.withValues(alpha: 0.88),
      );
      canvas.drawCircle(
        p,
        u * 1.2,
        Paint()..color = Colors.white,
      );
    }
  }

  void _drawPulsingTapPoints(
    Canvas canvas,
    List<Offset> points,
    double u,
    double t,
    Color color,
  ) {
    for (var i = 0; i < points.length; i++) {
      final phase = (t + i * 0.22) % 1.0;
      final ripple = Curves.easeOut.transform(phase);
      final alpha = (1.0 - ripple).clamp(0.0, 1.0);
      final center = points[i];

      // Soft pulsing fill + expanding ripple ring
      canvas.drawCircle(
        center,
        u * (2.2 + 6.8 * ripple),
        Paint()..color = color.withValues(alpha: 0.24 * alpha),
      );
      canvas.drawCircle(
        center,
        u * (2.2 + 6.8 * ripple),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = u * 1.45
          ..color = color.withValues(alpha: 0.92 * alpha),
      );

      // Core tap dot with subtle contrast halo
      canvas.drawCircle(
        center,
        u * 2.2,
        Paint()..color = _guideInkHalo.withValues(alpha: 0.35),
      );
      canvas.drawCircle(
        center,
        u * 1.6,
        Paint()..color = Colors.white.withValues(alpha: 0.94),
      );
      canvas.drawCircle(
        center,
        u * 0.95,
        Paint()..color = color,
      );
    }
  }

  void _drawGlowOrb(
    Canvas canvas,
    Offset center,
    double radiusBase,
    double t,
    Color color,
  ) {
    final pulse = 0.72 + 0.28 * math.sin(t * math.pi * 2);
    canvas.drawCircle(
      center,
      radiusBase * (1.1 + 0.4 * pulse),
      Paint()..color = color.withValues(alpha: 0.25 * pulse),
    );
    canvas.drawCircle(
      center,
      radiusBase * 0.62,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = radiusBase * 0.28
        ..color = Colors.white.withValues(alpha: 0.92),
    );
    canvas.drawCircle(
      center,
      radiusBase * 0.28,
      Paint()..color = color,
    );
  }

  void _drawArrowHead(
    Canvas canvas,
    Offset tip,
    Offset forward,
    double size,
    Color color,
  ) {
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

  Color _vividAccent(Color shade) {
    final hsl = HSLColor.fromColor(shade);
    if (hsl.saturation < 0.22 || hsl.lightness < 0.22) {
      return _guideRose;
    }
    return hsl
        .withSaturation(math.max(0.45, hsl.saturation))
        .withLightness(hsl.lightness.clamp(0.42, 0.72))
        .toColor();
  }

  @override
  bool shouldRepaint(covariant GlamRoutinePainter oldDelegate) {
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
