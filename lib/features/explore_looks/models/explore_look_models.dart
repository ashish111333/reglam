import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

/// Cumulative progressive reveal zones for deterministic Explore routines.
enum ExploreMaskRegion {
  foundationBase,
  contourAndGlow,
  cheeksBlush,
  eyeCreaseSmoke,
  eyeLidAndLiner,
  brows,
  lips,
  fullFinal,
}

/// Pure motion & placement MediaPipe animation primitives (irrespective of
/// product or shade).
enum ExploreAnimationType {
  // Complexion
  foundationBlend,
  underEyeConcealerTap,
  cheekHollowContourSweep,
  foreheadTempleBronzeArc,
  jawlineContourSweep,
  cheekboneAndNoseHighlight,

  // Cheeks
  blushAppleToTempleDrape,
  blushApplesTap,
  blushUnderEyeIgari,
  blushNoseBridgeKiss,

  // Eyes (Shadow)
  creaseWindshieldWiper,
  outerVSmokeTap,
  centerLidTap,
  innerCornerDot,
  lowerLashSmudge,
  aegyoSalHighlight,

  // Eyes (Liner & Lashes)
  smudgedUpperLashLiner,
  softOuterWingFlick,
  sirenInnerAndOuterWing,
  puppyDownwardWing,
  tightlineTrace,
  naturalLashLift,

  // Brows
  browFeatherUpArrows,
  browArchTailSculpt,

  // Lips
  lipPerimeterTraceWithBlur,
  lipBodyFillTaps,
  lipCenterGlazePulse,
}

/// Camera zoom framing mode per Explore routine step.
enum ExploreZoomTarget {
  full,
  eye,
  lip,
}

/// Crisp, scannable sub-placement cue inside a step card (zone + exact motion).
class ExploreMotionCue {
  final String label;
  final String instruction;

  const ExploreMotionCue({
    required this.label,
    required this.instruction,
  });
}

/// Single movement-focused tutorial step inside an Explore routine.
class ExploreLookStep {
  final int stepNumber;
  final String kicker;
  final String title;
  final String movementCue;
  final List<ExploreMotionCue> subCues;
  final ExploreZoomTarget zoomTarget;
  final List<ExploreMaskRegion> revealRegions;
  final List<ExploreAnimationType> animations;

  const ExploreLookStep({
    required this.stepNumber,
    required this.kicker,
    required this.title,
    required this.movementCue,
    this.subCues = const [],
    required this.zoomTarget,
    required this.revealRegions,
    required this.animations,
  });
}

/// Complete fixed Explore Look specification (cover, Try-On prompt, and
/// deterministic 5–7 step MediaPipe choreography).
class ExploreLookSpec {
  final String id;
  final String title;
  final String category;
  final String coverAsset;
  final String dynamicMakeupBlock;
  final List<ExploreLookStep> steps;

  const ExploreLookSpec({
    required this.id,
    required this.title,
    required this.category,
    required this.coverAsset,
    required this.dynamicMakeupBlock,
    required this.steps,
  });
}

/// Canonical MediaPipe 0..467 face mesh zones (compatible with 468 & 478 models).
class MpZones {
  MpZones._();

  static const List<int> faceOval = [
    10, 338, 297, 332, 284, 251, 389, 356, 454, 323, 361, 288, 397, 365, 379,
    378, 400, 377, 152, 148, 176, 149, 150, 136, 172, 58, 132, 93, 234, 127,
    162, 21, 54, 103, 67, 109,
  ];

  static const List<int> jawlineL = [234, 132, 58, 172, 136, 150, 149, 176, 148, 152];
  static const List<int> jawlineR = [454, 361, 288, 397, 365, 379, 378, 400, 377, 152];

  static const List<int> underEyeL = [
    33, 7, 163, 144, 145, 153, 154, 155, 133, 114, 121, 120, 119, 118, 117, 111,
  ];
  static const List<int> underEyeR = [
    263, 249, 390, 373, 374, 380, 381, 382, 362, 343, 350, 349, 348, 347, 346, 340,
  ];

  static const List<int> foreheadPerimeter = [103, 67, 109, 10, 338, 297, 332];

  static const List<int> noseBridge = [168, 6, 197, 195, 5, 4];
  static const int noseTip = 4;

  static const List<int> hollowPathL = [234, 137, 147, 213];
  static const List<int> hollowPathR = [454, 366, 376, 433];

  static const List<int> blushL = [
    116, 117, 118, 101, 50, 205, 187, 147, 123, 137, 234, 127,
  ];
  static const List<int> blushPathL = [50, 117, 116, 127];

  static const List<int> blushR = [
    345, 346, 347, 330, 280, 425, 411, 376, 352, 366, 454, 356,
  ];
  static const List<int> blushPathR = [280, 346, 345, 356];

  static const List<int> eyeUpperL = [33, 246, 161, 160, 159, 158, 157, 173, 133];
  static const List<int> eyeLowerL = [33, 7, 163, 144, 145, 153, 154, 155, 133];
  static const int canthusL = 130;

  static const List<int> eyeUpperR = [263, 466, 388, 387, 386, 385, 384, 398, 362];
  static const List<int> eyeLowerR = [263, 249, 390, 373, 374, 380, 381, 382, 362];
  static const int canthusR = 359;

  static const List<int> browLowerL = [46, 53, 52, 65, 55];
  static const List<int> browUpperL = [70, 63, 105, 66, 107];
  static const List<int> browFullL = [70, 63, 105, 66, 107, 55, 65, 52, 53, 46];

  static const List<int> browLowerR = [276, 283, 282, 295, 285];
  static const List<int> browUpperR = [300, 293, 334, 296, 336];
  static const List<int> browFullR = [300, 293, 334, 296, 336, 285, 295, 282, 283, 276];

  static const List<int> lipsOuter = [
    61, 185, 40, 39, 37, 0, 267, 269, 270, 409, 291, 375, 321, 405, 314, 17, 84, 181, 91, 146,
  ];
  static const List<int> cupidsBowPath = [61, 185, 40, 39, 37, 0, 267, 269, 270, 409, 291];

  static const int zoomEyeLandmark = 386;
  static const int zoomLipLandmark = 14;
}

/// Sub-pixel 2D similarity alignment mapping [afterImage] onto [beforeImage]
/// computed from eye centers `(33, 133)` and `(263, 362)`.
class AfterAlignment {
  final Offset beforePivot;
  final Offset afterPivot;
  final double scale;
  final double rotationRad;
  final bool isFallbackAspectFit;

  const AfterAlignment({
    required this.beforePivot,
    required this.afterPivot,
    required this.scale,
    required this.rotationRad,
    this.isFallbackAspectFit = false,
  });

  factory AfterAlignment.fromNormalizedLandmarks({
    required List<Offset>? beforeNorm,
    required List<Offset>? afterNorm,
    required Size beforeSize,
    required Size afterSize,
  }) {
    if (beforeNorm == null ||
        beforeNorm.length < 468 ||
        afterNorm == null ||
        afterNorm.length < 468) {
      return AfterAlignment.aspectFit(
        srcSize: afterSize,
        dstSize: beforeSize,
      );
    }

    Offset px(List<Offset> norm, Size sz, int idx) =>
        Offset(norm[idx].dx * sz.width, norm[idx].dy * sz.height);

    final bLeft = (px(beforeNorm, beforeSize, 33) + px(beforeNorm, beforeSize, 133)) * 0.5;
    final bRight = (px(beforeNorm, beforeSize, 263) + px(beforeNorm, beforeSize, 362)) * 0.5;
    final aLeft = (px(afterNorm, afterSize, 33) + px(afterNorm, afterSize, 133)) * 0.5;
    final aRight = (px(afterNorm, afterSize, 263) + px(afterNorm, afterSize, 362)) * 0.5;

    final vb = bRight - bLeft;
    final va = aRight - aLeft;
    final distB = vb.distance;
    final distA = va.distance;
    if (distB < 1.0 || distA < 1.0) {
      return AfterAlignment.aspectFit(srcSize: afterSize, dstSize: beforeSize);
    }

    final expectedRatio = math.max(
      beforeSize.width / math.max(1.0, afterSize.width),
      beforeSize.height / math.max(1.0, afterSize.height),
    );
    var scale = distB / distA;
    final relScale = scale / math.max(1e-3, expectedRatio);
    if (relScale < 0.72 || relScale > 1.35) {
      scale = expectedRatio;
    }

    var angle = math.atan2(vb.dy, vb.dx) - math.atan2(va.dy, va.dx);
    while (angle > math.pi) {
      angle -= math.pi * 2;
    }
    while (angle < -math.pi) {
      angle += math.pi * 2;
    }
    angle = angle.clamp(-0.28, 0.28);

    return AfterAlignment(
      beforePivot: (bLeft + bRight) * 0.5,
      afterPivot: (aLeft + aRight) * 0.5,
      scale: scale,
      rotationRad: angle,
      isFallbackAspectFit: false,
    );
  }

  factory AfterAlignment.aspectFit({
    required Size srcSize,
    required Size dstSize,
  }) {
    final sx = dstSize.width / math.max(1.0, srcSize.width);
    final sy = dstSize.height / math.max(1.0, srcSize.height);
    final scale = math.max(sx, sy);
    return AfterAlignment(
      beforePivot: Offset(dstSize.width * 0.5, dstSize.height * 0.5),
      afterPivot: Offset(srcSize.width * 0.5, srcSize.height * 0.5),
      scale: scale,
      rotationRad: 0.0,
      isFallbackAspectFit: true,
    );
  }

  Offset transformPoint(Offset src) {
    final d = src - afterPivot;
    final c = math.cos(rotationRad);
    final s = math.sin(rotationRad);
    return Offset(
      beforePivot.dx + scale * (d.dx * c - d.dy * s),
      beforePivot.dy + scale * (d.dx * s + d.dy * c),
    );
  }

  void applyToCanvas(ui.Canvas canvas) {
    canvas.translate(beforePivot.dx, beforePivot.dy);
    if (rotationRad.abs() > 1e-6) {
      canvas.rotate(rotationRad);
    }
    canvas.scale(scale);
    canvas.translate(-afterPivot.dx, -afterPivot.dy);
  }
}

/// Tilt-aware local eye coordinate frame derived strictly from `0..467`.
class EyeGeo {
  final bool isLeftSubject;
  final Offset outerCorner;
  final Offset innerCorner;
  final Offset canthusPt;
  final Offset eyeMid;
  final Offset eyeOutVec;
  final Offset upVec;
  final double eyeW;
  final Offset wingAnchor;

  final List<Offset> upper;
  final List<Offset> lower;
  final List<Offset> browLower;
  final List<Offset> browUpper;
  final List<Offset> browFull;
  final List<Offset> underEye;

  const EyeGeo._({
    required this.isLeftSubject,
    required this.outerCorner,
    required this.innerCorner,
    required this.canthusPt,
    required this.eyeMid,
    required this.eyeOutVec,
    required this.upVec,
    required this.eyeW,
    required this.wingAnchor,
    required this.upper,
    required this.lower,
    required this.browLower,
    required this.browUpper,
    required this.browFull,
    required this.underEye,
  });

  factory EyeGeo.build({
    required bool isLeftSubject,
    required Offset Function(int) pt,
    required List<int> upperIdx,
    required List<int> lowerIdx,
    required int canthusIdx,
    required List<int> browLowerIdx,
    required List<int> browUpperIdx,
    required List<int> browFullIdx,
    required List<int> underEyeIdx,
  }) {
    final upper = upperIdx.map(pt).toList(growable: false);
    final lower = lowerIdx.map(pt).toList(growable: false);
    final browLower = browLowerIdx.map(pt).toList(growable: false);
    final browUpper = browUpperIdx.map(pt).toList(growable: false);
    final browFull = browFullIdx.map(pt).toList(growable: false);
    final underEye = underEyeIdx.map(pt).toList(growable: false);

    final outer = upper.first;
    final inner = upper.last;
    final eyeMid = (outer + inner) * 0.5;
    final eyeVec = outer - inner;
    final eyeW = math.max(1.0, eyeVec.distance);
    final eyeOutVec = eyeVec / eyeW;

    final rawUp = browLower[2] - eyeMid;
    final proj = eyeOutVec * (rawUp.dx * eyeOutVec.dx + rawUp.dy * eyeOutVec.dy);
    final orthoUp = rawUp - proj;
    final orthoLen = orthoUp.distance;
    final upVec = orthoLen > 1e-3
        ? orthoUp / orthoLen
        : Offset(-eyeOutVec.dy, eyeOutVec.dx);

    final canthusPt = pt(canthusIdx);
    final canthusOut =
        (canthusPt.dx - outer.dx) * eyeOutVec.dx +
        (canthusPt.dy - outer.dy) * eyeOutVec.dy;
    final outStep = math.max(0.03 * eyeW, 0.11 * eyeW - math.max(0.0, canthusOut));
    final wingAnchor = outer + eyeOutVec * outStep - upVec * (0.015 * eyeW);

    return EyeGeo._(
      isLeftSubject: isLeftSubject,
      outerCorner: outer,
      innerCorner: inner,
      canthusPt: canthusPt,
      eyeMid: eyeMid,
      eyeOutVec: eyeOutVec,
      upVec: upVec,
      eyeW: eyeW,
      wingAnchor: wingAnchor,
      upper: upper,
      lower: lower,
      browLower: browLower,
      browUpper: browUpper,
      browFull: browFull,
      underEye: underEye,
    );
  }

  Offset local(Offset origin, double outRatio, double upRatio) =>
      origin + eyeOutVec * (outRatio * eyeW) + upVec * (upRatio * eyeW);

  Offset get softWingTip {
    final dir = _norm(eyeOutVec * 0.92 + upVec * 0.38);
    return wingAnchor + dir * (eyeW * 0.24);
  }

  Offset get sirenOuterWingTip {
    final dir = _norm(eyeOutVec * 0.88 + upVec * 0.45);
    return wingAnchor + dir * (eyeW * 0.28);
  }

  Offset get sirenInnerOrigin => innerCorner;
  Offset get sirenInnerTip {
    final dir = _norm(-eyeOutVec * 0.86 - upVec * 0.48);
    return sirenInnerOrigin + dir * (eyeW * 0.15);
  }

  Offset get puppyWingTip {
    final dir = _norm(eyeOutVec * 0.96 - upVec * 0.22);
    return wingAnchor + dir * (eyeW * 0.20);
  }

  /// Crease arc running outer -> inner parallel to [upper] & [browLower].
  List<Offset> get creaseArcPoints {
    const midIdx = [1, 2, 4, 6, 7];
    final pts = <Offset>[];
    for (var k = 0; k < midIdx.length; k++) {
      final lidPt = upper[midIdx[k]];
      final browPt = browLower[k];
      pts.add(Offset.lerp(lidPt, browPt, 0.48)!);
    }
    return pts;
  }

  List<Offset> get fullEyeMaskPoly {
    final bStart = local(browLower.first, 0.26, -0.08);
    final b1 = browLower[1] - upVec * (0.04 * eyeW);
    final b2 = browLower[2] - upVec * (0.03 * eyeW);
    final b3 = browLower[3] - upVec * (0.04 * eyeW);
    final bEnd = local(browLower.last, -0.14, -0.10);
    final innerFlare = local(innerCorner, -0.22, -0.04);
    final lowInner = local(lower[6], -0.02, -0.20);
    final lowMid = local(lower[4], 0.0, -0.22);
    final lowOuter = local(lower[2], 0.06, -0.22);
    final wingFlare = wingAnchor + eyeOutVec * (0.38 * eyeW) + upVec * (0.28 * eyeW);
    return [
      bStart,
      b1,
      b2,
      b3,
      bEnd,
      innerFlare,
      lowInner,
      lowMid,
      lowOuter,
      wingFlare,
    ];
  }

  List<Offset> get innerLidAndLinerCutout {
    final creasePts = creaseArcPoints;
    final wingPeak = wingAnchor + eyeOutVec * (0.36 * eyeW) + upVec * (0.30 * eyeW);
    final wingBase = wingAnchor + eyeOutVec * (0.34 * eyeW) - upVec * (0.06 * eyeW);
    return [
      local(innerCorner, -0.20, -0.05),
      local(upper[6], 0.0, 0.14),
      Offset.lerp(upper[4], creasePts[2], 0.42)!,
      Offset.lerp(upper[2], creasePts[1], 0.35)!,
      wingPeak,
      wingBase,
      local(lower[2], 0.02, -0.09),
      local(lower[4], 0.0, -0.08),
      local(lower[6], -0.02, -0.08),
    ];
  }
}

/// Complete canvas-space face geometry built from normalized `[0.0, 1.0]` MediaPipe
/// landmarks `0..467` and target [canvasSize].
class FaceGeometry {
  final Size canvasSize;
  final List<Offset> pixels;
  final double faceW;
  final double faceH;
  final Offset noseTipPt;
  final List<Offset> faceOval;
  final List<Offset> jawlineL;
  final List<Offset> jawlineR;
  final List<Offset> foreheadPerimeter;
  final List<Offset> noseBridge;
  final List<Offset> hollowPathL;
  final List<Offset> hollowPathR;
  final List<Offset> blushL;
  final List<Offset> blushR;
  final List<Offset> blushPathL;
  final List<Offset> blushPathR;
  final List<Offset> lipsOuter;
  final List<Offset> cupidsBowPath;
  final EyeGeo leftEye;
  final EyeGeo rightEye;

  const FaceGeometry._({
    required this.canvasSize,
    required this.pixels,
    required this.faceW,
    required this.faceH,
    required this.noseTipPt,
    required this.faceOval,
    required this.jawlineL,
    required this.jawlineR,
    required this.foreheadPerimeter,
    required this.noseBridge,
    required this.hollowPathL,
    required this.hollowPathR,
    required this.blushL,
    required this.blushR,
    required this.blushPathL,
    required this.blushPathR,
    required this.lipsOuter,
    required this.cupidsBowPath,
    required this.leftEye,
    required this.rightEye,
  });

  factory FaceGeometry.fromNormalized({
    required List<Offset> normalizedLandmarks,
    required Size canvasSize,
  }) {
    assert(
      normalizedLandmarks.length >= 468,
      'FaceGeometry requires at least 468 canonical landmarks.',
    );
    final pixels = List<Offset>.generate(
      normalizedLandmarks.length,
      (i) => Offset(
        normalizedLandmarks[i].dx * canvasSize.width,
        normalizedLandmarks[i].dy * canvasSize.height,
      ),
      growable: false,
    );

    Offset pt(int index) => pixels[index.clamp(0, 467)];
    List<Offset> mapIdx(List<int> indices) =>
        indices.map(pt).toList(growable: false);

    final leftCheekEdge = pt(234);
    final rightCheekEdge = pt(454);
    final topHead = pt(10);
    final chin = pt(152);
    final faceW = math.max(20.0, (rightCheekEdge - leftCheekEdge).distance);
    final faceH = math.max(20.0, (chin - topHead).distance);

    return FaceGeometry._(
      canvasSize: canvasSize,
      pixels: pixels,
      faceW: faceW,
      faceH: faceH,
      noseTipPt: pt(MpZones.noseTip),
      faceOval: mapIdx(MpZones.faceOval),
      jawlineL: mapIdx(MpZones.jawlineL),
      jawlineR: mapIdx(MpZones.jawlineR),
      foreheadPerimeter: mapIdx(MpZones.foreheadPerimeter),
      noseBridge: mapIdx(MpZones.noseBridge),
      hollowPathL: mapIdx(MpZones.hollowPathL),
      hollowPathR: mapIdx(MpZones.hollowPathR),
      blushL: _sortPolygonAroundCentroid(mapIdx(MpZones.blushL)),
      blushR: _sortPolygonAroundCentroid(mapIdx(MpZones.blushR)),
      blushPathL: mapIdx(MpZones.blushPathL),
      blushPathR: mapIdx(MpZones.blushPathR),
      lipsOuter: mapIdx(MpZones.lipsOuter),
      cupidsBowPath: mapIdx(MpZones.cupidsBowPath),
      leftEye: EyeGeo.build(
        isLeftSubject: true,
        pt: pt,
        upperIdx: MpZones.eyeUpperL,
        lowerIdx: MpZones.eyeLowerL,
        canthusIdx: MpZones.canthusL,
        browLowerIdx: MpZones.browLowerL,
        browUpperIdx: MpZones.browUpperL,
        browFullIdx: MpZones.browFullL,
        underEyeIdx: MpZones.underEyeL,
      ),
      rightEye: EyeGeo.build(
        isLeftSubject: false,
        pt: pt,
        upperIdx: MpZones.eyeUpperR,
        lowerIdx: MpZones.eyeLowerR,
        canthusIdx: MpZones.canthusR,
        browLowerIdx: MpZones.browLowerR,
        browUpperIdx: MpZones.browUpperR,
        browFullIdx: MpZones.browFullR,
        underEyeIdx: MpZones.underEyeR,
      ),
    );
  }

  Offset landmark(int index) => pixels[index.clamp(0, 467)];

  Offset zoomCenterNormalized(ExploreZoomTarget target) {
    final px = switch (target) {
      ExploreZoomTarget.full =>
        Offset(canvasSize.width * 0.5, canvasSize.height * 0.5),
      ExploreZoomTarget.eye => landmark(MpZones.zoomEyeLandmark),
      ExploreZoomTarget.lip => landmark(MpZones.zoomLipLandmark),
    };
    return Offset(
      (px.dx / math.max(1.0, canvasSize.width)).clamp(0.0, 1.0),
      (px.dy / math.max(1.0, canvasSize.height)).clamp(0.0, 1.0),
    );
  }

  List<Offset> get noseKissPatch {
    final tip = noseTipPt;
    final bridgeMid = landmark(195);
    final w = faceW * 0.085;
    final h = faceW * 0.055;
    return [
      Offset(tip.dx - w, tip.dy - h * 0.35),
      Offset(bridgeMid.dx, bridgeMid.dy - h * 0.15),
      Offset(tip.dx + w, tip.dy - h * 0.35),
      Offset(tip.dx + w * 0.75, tip.dy + h * 0.55),
      Offset(tip.dx - w * 0.75, tip.dy + h * 0.55),
    ];
  }

  /// Outer cheek/temple/jaw contour ring inside [faceOval] (used when revealing
  /// contour & glow cleanly on Step 2 after foundation Step 1).
  List<Offset> get centerFaceFoundationCore {
    return [
      landmark(9), // brow center
      landmark(108),
      landmark(67),
      landmark(109),
      landmark(338),
      landmark(297),
      landmark(337),
      landmark(280),
      landmark(425),
      landmark(395),
      landmark(152),
      landmark(170),
      landmark(205),
      landmark(50),
    ];
  }

  static ui.Path smoothClosedPath(List<Offset> pts, {double expand = 1.0}) {
    final path = ui.Path();
    if (pts.isEmpty) return path;
    if (pts.length == 1) {
      path.addOval(Rect.fromCircle(center: pts.first, radius: 1));
      return path;
    }

    var scaled = pts;
    if ((expand - 1.0).abs() > 1e-4) {
      var cx = 0.0;
      var cy = 0.0;
      for (final p in pts) {
        cx += p.dx;
        cy += p.dy;
      }
      cx /= pts.length;
      cy /= pts.length;
      final center = Offset(cx, cy);
      scaled = [
        for (final p in pts) center + (p - center) * expand,
      ];
    }

    if (scaled.length == 2) {
      path
        ..moveTo(scaled[0].dx, scaled[0].dy)
        ..lineTo(scaled[1].dx, scaled[1].dy)
        ..close();
      return path;
    }

    final n = scaled.length;
    final firstMid = (scaled.last + scaled.first) * 0.5;
    path.moveTo(firstMid.dx, firstMid.dy);
    for (var i = 0; i < n; i++) {
      final pCurr = scaled[i];
      final pNext = scaled[(i + 1) % n];
      final mid = (pCurr + pNext) * 0.5;
      path.quadraticBezierTo(pCurr.dx, pCurr.dy, mid.dx, mid.dy);
    }
    path.close();
    return path;
  }

  static ui.Path smoothOpenPath(List<Offset> pts) {
    final path = ui.Path();
    if (pts.isEmpty) return path;
    path.moveTo(pts.first.dx, pts.first.dy);
    if (pts.length == 1) return path;
    if (pts.length == 2) {
      path.lineTo(pts[1].dx, pts[1].dy);
      return path;
    }
    for (var i = 1; i < pts.length - 1; i++) {
      final mid = (pts[i] + pts[i + 1]) * 0.5;
      path.quadraticBezierTo(pts[i].dx, pts[i].dy, mid.dx, mid.dy);
    }
    path.lineTo(pts.last.dx, pts.last.dy);
    return path;
  }
}

Offset _norm(Offset v) {
  final d = v.distance;
  return d > 1e-6 ? v / d : const Offset(1, 0);
}

List<Offset> _sortPolygonAroundCentroid(List<Offset> pts) {
  if (pts.length <= 3) return pts;
  var cx = 0.0;
  var cy = 0.0;
  for (final p in pts) {
    cx += p.dx;
    cy += p.dy;
  }
  cx /= pts.length;
  cy /= pts.length;
  final sorted = List<Offset>.of(pts);
  sorted.sort(
    (a, b) => math.atan2(a.dy - cy, a.dx - cx).compareTo(
      math.atan2(b.dy - cy, b.dx - cx),
    ),
  );
  return sorted;
}
