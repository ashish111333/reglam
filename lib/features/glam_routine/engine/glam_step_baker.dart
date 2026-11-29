import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;
import 'dart:ui' show Offset, Size;

import 'package:flutter/foundation.dart';
import 'package:image/image.dart' as img;
import 'package:mediapipe_face_mesh/mediapipe_face_mesh.dart';

import '../models/glam_routine_models.dart';

/// Pre-baked step frames and landmark alignment ready for zero-jank 60fps rendering.
class BakedRoutineResult {
  final ui.Image beforeImage;
  final ui.Image afterImage;
  final List<ui.Image> bakedSteps;
  final FaceGeometry? geometry;
  final AfterAlignment alignment;

  bool _disposed = false;

  BakedRoutineResult({
    required this.beforeImage,
    required this.afterImage,
    required this.bakedSteps,
    required this.geometry,
    required this.alignment,
  });

  bool get hasMesh => geometry != null && bakedSteps.isNotEmpty;

  void dispose() {
    if (_disposed) return;
    _disposed = true;
    beforeImage.dispose();
    afterImage.dispose();
    for (final step in bakedSteps) {
      step.dispose();
    }
  }
}

class _PreparedRgbaFrame {
  final Uint8List rgbaBytes;
  final int width;
  final int height;

  const _PreparedRgbaFrame({
    required this.rgbaBytes,
    required this.width,
    required this.height,
  });
}

class _DecodedUiFrame {
  final ui.Image image;
  final Uint8List rgbaBytes;
  final int width;
  final int height;

  const _DecodedUiFrame({
    required this.image,
    required this.rgbaBytes,
    required this.width,
    required this.height,
  });

  Size get size => Size(width.toDouble(), height.toDouble());
}

/// Top-level isolate entrypoint: decodes image bytes, bakes EXIF orientation
/// upright, caps the long edge at `1080px`, and emits contiguous RGBA8888 bytes.
_PreparedRgbaFrame? _prepareUprightRgbaIsolate(Uint8List rawBytes) {
  final decoded = img.decodeImage(rawBytes);
  if (decoded == null) return null;

  var upright = img.bakeOrientation(decoded);
  final maxEdge = math.max(upright.width, upright.height);
  if (maxEdge > GlamStepBaker.maxLongEdge) {
    final scale = GlamStepBaker.maxLongEdge / maxEdge;
    final targetW = math.max(1, (upright.width * scale).round());
    final targetH = math.max(1, (upright.height * scale).round());
    upright = img.copyResize(
      upright,
      width: targetW,
      height: targetH,
      interpolation: img.Interpolation.linear,
    );
  }

  final normalized = upright.convert(
    format: img.Format.uint8,
    numChannels: 4,
    alpha: 255,
  );
  final rgba = normalized.getBytes(order: img.ChannelOrder.rgba);
  return _PreparedRgbaFrame(
    rgbaBytes: rgba,
    width: normalized.width,
    height: normalized.height,
  );
}

/// Extracts MediaPipe 478 landmarks once on [beforeBytes] and [afterBytes],
/// computes eye-locked sub-pixel [AfterAlignment], and pre-bakes all 5–6
/// progressive makeup reveal frames offscreen via `ui.PictureRecorder`.
class GlamStepBaker {
  static const int maxLongEdge = 1080;

  /// Decodes, EXIF-normalizes, extracts MediaPipe landmarks, and bakes every
  /// step in [plan] cleanly at up to 1080px long-edge resolution.
  Future<BakedRoutineResult> bake({
    required Uint8List beforeBytes,
    required Uint8List afterBytes,
    required GlamRoutinePlan plan,
  }) async {
    final decoded = await Future.wait<_DecodedUiFrame>([
      _decodeUprightFrame(beforeBytes),
      _decodeUprightFrame(afterBytes),
    ]);
    final beforeFrame = decoded[0];
    final afterFrame = decoded[1];

    List<Offset>? beforeNorm;
    List<Offset>? afterNorm;

    try {
      final landmarks = await _extractLandmarksBoth(beforeFrame, afterFrame);
      beforeNorm = landmarks.$1;
      afterNorm = landmarks.$2;
    } catch (e) {
      debugPrint('GlamStepBaker MediaPipe extraction failed cleanly: $e');
    }

    final beforeSize = beforeFrame.size;
    final afterSize = afterFrame.size;
    final alignment = AfterAlignment.fromNormalizedLandmarks(
      beforeNorm: beforeNorm,
      afterNorm: afterNorm,
      beforeSize: beforeSize,
      afterSize: afterSize,
    );

    final geometry = (beforeNorm != null && beforeNorm.length >= 468)
        ? FaceGeometry.fromNormalized(
            normalizedLandmarks: beforeNorm,
            canvasSize: beforeSize,
          )
        : null;

    if (geometry == null) {
      // Safe fallback when beforeLandmarks fail: painter smoothly cross-fades.
      return BakedRoutineResult(
        beforeImage: beforeFrame.image,
        afterImage: afterFrame.image,
        bakedSteps: const [],
        geometry: null,
        alignment: alignment,
      );
    }

    final hasNoseKiss = plan.steps.any(
      (s) => s.animations.contains(GuideAnimationType.blushNoseBridgeKiss),
    );

    final unlocked = <MaskRegion>{};
    final bakedSteps = <ui.Image>[];

    try {
      for (final step in plan.steps) {
        unlocked.addAll(step.revealRegions);
        final stepImg = await _bakeSingleStep(
          beforeImage: beforeFrame.image,
          afterImage: afterFrame.image,
          geometry: geometry,
          alignment: alignment,
          unlockedRegions: Set<MaskRegion>.of(unlocked),
          hasNoseKiss: hasNoseKiss,
        );
        bakedSteps.add(stepImg);
      }
    } catch (e) {
      debugPrint('GlamStepBaker step compositing error: $e');
      for (final img in bakedSteps) {
        img.dispose();
      }
      bakedSteps.clear();
    }

    return BakedRoutineResult(
      beforeImage: beforeFrame.image,
      afterImage: afterFrame.image,
      bakedSteps: bakedSteps,
      geometry: geometry,
      alignment: alignment,
    );
  }

  Future<_DecodedUiFrame> _decodeUprightFrame(Uint8List rawBytes) async {
    try {
      final prepared = await compute(_prepareUprightRgbaIsolate, rawBytes);
      if (prepared != null) {
        final completer = Completer<ui.Image>();
        ui.decodeImageFromPixels(
          prepared.rgbaBytes,
          prepared.width,
          prepared.height,
          ui.PixelFormat.rgba8888,
          completer.complete,
        );
        final image = await completer.future;
        return _DecodedUiFrame(
          image: image,
          rgbaBytes: prepared.rgbaBytes,
          width: prepared.width,
          height: prepared.height,
        );
      }
    } catch (e) {
      debugPrint('EXIF bake decode fallback to dart:ui codec: $e');
    }

    final codec = await ui.instantiateImageCodec(
      rawBytes,
      targetWidth: maxLongEdge,
    );
    final frameInfo = await codec.getNextFrame();
    final uiImg = frameInfo.image;
    final bd = await uiImg.toByteData(format: ui.ImageByteFormat.rawRgba);
    return _DecodedUiFrame(
      image: uiImg,
      rgbaBytes: bd?.buffer.asUint8List() ?? Uint8List(uiImg.width * uiImg.height * 4),
      width: uiImg.width,
      height: uiImg.height,
    );
  }

  Future<(List<Offset>?, List<Offset>?)> _extractLandmarksBoth(
    _DecodedUiFrame beforeFrame,
    _DecodedUiFrame afterFrame,
  ) async {
    final delegate = defaultTargetPlatform == TargetPlatform.windows
        ? FaceMeshDelegate.xnnpack
        : FaceMeshDelegate.cpu;

    final detector = await FaceDetectorProcessor.create(
      model: FaceDetectionModel.shortRange,
      minDetectionConfidence: 0.35,
      maxResults: 1,
      delegate: delegate,
    );
    final mesh = await FaceMeshProcessor.create(
      model: FaceMeshModel.v2,
      minFacePresenceConfidence: 0.30,
      enableRoiTracking: false,
      delegate: delegate,
    );
    final pipeline = FaceMeshInferencePipeline(
      detector: detector,
      mesh: mesh,
      enableLandmarkTracking: false,
      landmarkSmoothing: null,
    );

    try {
      var beforeNorm = _runSingleDetection(pipeline, beforeFrame);
      beforeNorm ??= await _retryFullRangeOrPadded(
        beforeFrame,
        mesh,
        delegate,
      );

      var afterNorm = _runSingleDetection(pipeline, afterFrame);
      afterNorm ??= await _retryFullRangeOrPadded(
        afterFrame,
        mesh,
        delegate,
      );

      return (beforeNorm, afterNorm);
    } finally {
      pipeline.close();
    }
  }

  List<Offset>? _runSingleDetection(
    FaceMeshInferencePipeline pipeline,
    _DecodedUiFrame frame,
  ) {
    final imgFrame = FaceMeshImage(
      pixels: frame.rgbaBytes,
      width: frame.width,
      height: frame.height,
      pixelFormat: FaceMeshPixelFormat.rgba,
    );
    final res = pipeline.process(imgFrame);
    final lm = res.meshResult?.landmarks;
    if (lm == null || lm.length < 468) return null;
    return [for (final p in lm) Offset(p.x, p.y)];
  }

  Future<List<Offset>?> _retryFullRangeOrPadded(
    _DecodedUiFrame frame,
    FaceMeshProcessor mesh,
    FaceMeshDelegate delegate,
  ) async {
    FaceDetectorProcessor? fullDetector;
    try {
      fullDetector = await FaceDetectorProcessor.create(
        model: FaceDetectionModel.fullRange,
        minDetectionConfidence: 0.30,
        maxResults: 1,
        delegate: delegate,
      );
      final padX = (frame.width * 0.25).round();
      final padY = (frame.height * 0.25).round();
      final outW = frame.width + padX * 2;
      final outH = frame.height + padY * 2;
      final padded = Uint8List(outW * outH * 4);

      // Fill neutral warm background and copy image inside padded canvas.
      for (var i = 0; i < padded.length; i += 4) {
        padded[i] = 245;
        padded[i + 1] = 236;
        padded[i + 2] = 231;
        padded[i + 3] = 255;
      }
      final srcStride = frame.width * 4;
      final dstStride = outW * 4;
      for (var y = 0; y < frame.height; y++) {
        final srcStart = y * srcStride;
        final dstStart = (y + padY) * dstStride + padX * 4;
        padded.setRange(
          dstStart,
          dstStart + srcStride,
          frame.rgbaBytes,
          srcStart,
        );
      }

      final pipeline = FaceMeshInferencePipeline(
        detector: fullDetector,
        mesh: mesh,
        enableLandmarkTracking: false,
        landmarkSmoothing: null,
      );
      final res = pipeline.process(
        FaceMeshImage(
          pixels: padded,
          width: outW,
          height: outH,
          pixelFormat: FaceMeshPixelFormat.rgba,
        ),
      );
      final lm = res.meshResult?.landmarks;
      if (lm == null || lm.length < 468) return null;

      return [
        for (final p in lm)
          Offset(
            (p.x * outW - padX) / frame.width,
            (p.y * outH - padY) / frame.height,
          ),
      ];
    } catch (_) {
      return null;
    } finally {
      fullDetector?.close();
    }
  }

  Future<ui.Image> _bakeSingleStep({
    required ui.Image beforeImage,
    required ui.Image afterImage,
    required FaceGeometry geometry,
    required AfterAlignment alignment,
    required Set<MaskRegion> unlockedRegions,
    required bool hasNoseKiss,
  }) async {
    final width = beforeImage.width;
    final height = beforeImage.height;
    final bounds = Offset.zero & Size(width.toDouble(), height.toDouble());

    final recorder = ui.PictureRecorder();
    final canvas = ui.Canvas(recorder, bounds);

    // 1. Clean bare-face base layer.
    canvas.drawImage(
      beforeImage,
      Offset.zero,
      ui.Paint()..filterQuality = ui.FilterQuality.high,
    );

    // Final step guarantee: 100% unmasked aligned afterImage.
    if (unlockedRegions.contains(MaskRegion.fullFinal)) {
      canvas.save();
      alignment.applyToCanvas(canvas);
      canvas.drawImage(
        afterImage,
        Offset.zero,
        ui.Paint()..filterQuality = ui.FilterQuality.high,
      );
      canvas.restore();
      final pic = recorder.endRecording();
      try {
        return await pic.toImage(width, height);
      } finally {
        pic.dispose();
      }
    }

    // 2. Layer A: aligned Try-On afterImage, masked by Layer B via BlendMode.dstIn.
    canvas.saveLayer(bounds, ui.Paint());
    canvas.save();
    alignment.applyToCanvas(canvas);
    canvas.drawImage(
      afterImage,
      Offset.zero,
      ui.Paint()..filterQuality = ui.FilterQuality.high,
    );
    canvas.restore();

    // 3. Layer B: unified cumulative alpha mask (unlocked dstIn, locked dstOut).
    canvas.saveLayer(
      bounds,
      ui.Paint()..blendMode = ui.BlendMode.dstIn,
    );

    for (final region in unlockedRegions) {
      _drawUnlockedRegionMask(
        canvas: canvas,
        geo: geometry,
        region: region,
        hasNoseKiss: hasNoseKiss,
      );
    }

    _punchOutLockedRegions(
      canvas: canvas,
      geo: geometry,
      unlocked: unlockedRegions,
    );

    canvas.restore(); // composites Mask Layer B into Layer A via dstIn.
    canvas.restore(); // composites masked afterImage over beforeImage.

    final pic = recorder.endRecording();
    try {
      return await pic.toImage(width, height);
    } finally {
      pic.dispose();
    }
  }

  void _drawUnlockedRegionMask({
    required ui.Canvas canvas,
    required FaceGeometry geo,
    required MaskRegion region,
    required bool hasNoseKiss,
  }) {
    final w = geo.faceW;
    switch (region) {
      case MaskRegion.baseComplexion:
        _fillFeathered(
          canvas,
          FaceGeometry.smoothClosedPath(geo.faceOval, expand: 1.03),
          blurSigma: w * 0.036,
        );
      case MaskRegion.cheeksBlush:
        final cheekBlur = w * 0.052;
        _fillFeathered(
          canvas,
          FaceGeometry.smoothClosedPath(geo.blushL, expand: 1.15),
          blurSigma: cheekBlur,
        );
        _fillFeathered(
          canvas,
          FaceGeometry.smoothClosedPath(geo.blushR, expand: 1.15),
          blurSigma: cheekBlur,
        );
        if (hasNoseKiss) {
          _fillFeathered(
            canvas,
            FaceGeometry.smoothClosedPath(geo.noseKissPatch, expand: 1.08),
            blurSigma: w * 0.032,
          );
        }
      case MaskRegion.eyeCreaseSmoke:
        final creaseBlur = w * 0.022;
        _fillFeathered(
          canvas,
          FaceGeometry.smoothClosedPath(geo.leftEye.fullEyeMaskPoly),
          blurSigma: creaseBlur,
        );
        _fillFeathered(
          canvas,
          FaceGeometry.smoothClosedPath(geo.rightEye.fullEyeMaskPoly),
          blurSigma: creaseBlur,
        );
      case MaskRegion.eyeLidAndLiner:
        final lidBlur = w * 0.012;
        _fillFeathered(
          canvas,
          FaceGeometry.smoothClosedPath(geo.leftEye.fullEyeMaskPoly),
          blurSigma: lidBlur,
        );
        _fillFeathered(
          canvas,
          FaceGeometry.smoothClosedPath(geo.rightEye.fullEyeMaskPoly),
          blurSigma: lidBlur,
        );
      case MaskRegion.brows:
        final browBlur = w * 0.015;
        _fillFeathered(
          canvas,
          FaceGeometry.smoothClosedPath(geo.leftEye.browFull, expand: 1.32),
          blurSigma: browBlur,
        );
        _fillFeathered(
          canvas,
          FaceGeometry.smoothClosedPath(geo.rightEye.browFull, expand: 1.32),
          blurSigma: browBlur,
        );
      case MaskRegion.lips:
        _fillFeathered(
          canvas,
          FaceGeometry.smoothClosedPath(geo.lipsOuter, expand: 1.24),
          blurSigma: w * 0.014,
        );
      case MaskRegion.fullFinal:
        break;
    }
  }

  void _punchOutLockedRegions({
    required ui.Canvas canvas,
    required FaceGeometry geo,
    required Set<MaskRegion> unlocked,
  }) {
    final w = geo.faceW;

    if (!unlocked.contains(MaskRegion.cheeksBlush)) {
      _punchFeathered(
        canvas,
        FaceGeometry.smoothClosedPath(geo.blushL, expand: 1.05),
        blurSigma: w * 0.042,
      );
      _punchFeathered(
        canvas,
        FaceGeometry.smoothClosedPath(geo.blushR, expand: 1.05),
        blurSigma: w * 0.042,
      );
    }

    final hasCrease = unlocked.contains(MaskRegion.eyeCreaseSmoke);
    final hasLid = unlocked.contains(MaskRegion.eyeLidAndLiner);

    if (!hasCrease && !hasLid) {
      // Neither eye step unlocked: keep full eye socket & wings bare.
      _punchFeathered(
        canvas,
        FaceGeometry.smoothClosedPath(geo.leftEye.fullEyeMaskPoly, expand: 1.04),
        blurSigma: w * 0.018,
      );
      _punchFeathered(
        canvas,
        FaceGeometry.smoothClosedPath(geo.rightEye.fullEyeMaskPoly, expand: 1.04),
        blurSigma: w * 0.018,
      );
    } else if (hasCrease && !hasLid) {
      // Crease unlocked, mobile lid + liner + inner corner still locked.
      _punchFeathered(
        canvas,
        FaceGeometry.smoothClosedPath(geo.leftEye.innerLidAndLinerCutout),
        blurSigma: w * 0.012,
      );
      _punchFeathered(
        canvas,
        FaceGeometry.smoothClosedPath(geo.rightEye.innerLidAndLinerCutout),
        blurSigma: w * 0.012,
      );
    }

    if (!unlocked.contains(MaskRegion.brows)) {
      _punchFeathered(
        canvas,
        FaceGeometry.smoothClosedPath(geo.leftEye.browFull, expand: 1.24),
        blurSigma: w * 0.014,
      );
      _punchFeathered(
        canvas,
        FaceGeometry.smoothClosedPath(geo.rightEye.browFull, expand: 1.24),
        blurSigma: w * 0.014,
      );
    }

    if (!unlocked.contains(MaskRegion.lips)) {
      _punchFeathered(
        canvas,
        FaceGeometry.smoothClosedPath(geo.lipsOuter, expand: 1.15),
        blurSigma: w * 0.013,
      );
    }
  }

  void _fillFeathered(
    ui.Canvas canvas,
    ui.Path path, {
    required double blurSigma,
  }) {
    canvas.drawPath(
      path,
      ui.Paint()
        ..color = const ui.Color(0xFFFFFFFF)
        ..style = ui.PaintingStyle.fill
        ..maskFilter = ui.MaskFilter.blur(ui.BlurStyle.normal, blurSigma),
    );
  }

  void _punchFeathered(
    ui.Canvas canvas,
    ui.Path path, {
    required double blurSigma,
  }) {
    canvas.drawPath(
      path,
      ui.Paint()
        ..color = const ui.Color(0xFFFFFFFF)
        ..blendMode = ui.BlendMode.dstOut
        ..style = ui.PaintingStyle.fill
        ..maskFilter = ui.MaskFilter.blur(ui.BlurStyle.normal, blurSigma),
    );
  }
}
