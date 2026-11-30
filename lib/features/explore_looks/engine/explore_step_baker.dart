import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;
import 'dart:ui' show Offset, Size;

import 'package:flutter/foundation.dart';
import 'package:image/image.dart' as img;
import 'package:mediapipe_face_mesh/mediapipe_face_mesh.dart';

import '../models/explore_look_models.dart';

/// Pre-baked step frames and MediaPipe landmark alignment for an Explore routine.
class ExploreBakedResult {
  final ui.Image beforeImage;
  final ui.Image afterImage;
  final List<ui.Image> bakedSteps;
  final FaceGeometry? geometry;
  final AfterAlignment alignment;

  bool _disposed = false;

  ExploreBakedResult({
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

_PreparedRgbaFrame? _prepareUprightRgbaIsolate(Uint8List rawBytes) {
  final decoded = img.decodeImage(rawBytes);
  if (decoded == null) return null;

  var upright = img.bakeOrientation(decoded);
  final maxEdge = math.max(upright.width, upright.height);
  if (maxEdge > ExploreStepBaker.maxLongEdge) {
    final scale = ExploreStepBaker.maxLongEdge / maxEdge;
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
/// computes eye-locked sub-pixel [AfterAlignment], and pre-bakes all
/// progressive reveal frames offscreen via `ui.PictureRecorder`.
class ExploreStepBaker {
  static const int maxLongEdge = 1080;

  Future<ExploreBakedResult> bake({
    required Uint8List beforeBytes,
    required Uint8List afterBytes,
    required ExploreLookSpec spec,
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
      debugPrint('ExploreStepBaker MediaPipe extraction failed cleanly: $e');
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
      return ExploreBakedResult(
        beforeImage: beforeFrame.image,
        afterImage: afterFrame.image,
        bakedSteps: const [],
        geometry: null,
        alignment: alignment,
      );
    }

    final hasNoseKiss = spec.steps.any(
      (s) => s.animations.contains(ExploreAnimationType.blushNoseBridgeKiss),
    );

    final unlocked = <ExploreMaskRegion>{};
    final bakedSteps = <ui.Image>[];

    try {
      for (final step in spec.steps) {
        unlocked.addAll(step.revealRegions);
        final stepImg = await _bakeSingleStep(
          beforeImage: beforeFrame.image,
          afterImage: afterFrame.image,
          geometry: geometry,
          alignment: alignment,
          unlockedRegions: Set<ExploreMaskRegion>.of(unlocked),
          hasNoseKiss: hasNoseKiss,
        );
        bakedSteps.add(stepImg);
      }
    } catch (e) {
      debugPrint('ExploreStepBaker step compositing error: $e');
      for (final img in bakedSteps) {
        img.dispose();
      }
      bakedSteps.clear();
    }

    return ExploreBakedResult(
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
      debugPrint('EXIF bake fallback to dart:ui codec: $e');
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
      beforeNorm ??= await _retryFullRangeOrPadded(beforeFrame, mesh, delegate);

      var afterNorm = _runSingleDetection(pipeline, afterFrame);
      afterNorm ??= await _retryFullRangeOrPadded(afterFrame, mesh, delegate);

      return (beforeNorm, afterNorm);
    } finally {
      pipeline.close();
    }
  }

  List<Offset>? _runSingleDetection(
    FaceMeshInferencePipeline pipeline,
    _DecodedUiFrame frame,
  ) {
    final res = pipeline.process(
      FaceMeshImage(
        pixels: frame.rgbaBytes,
        width: frame.width,
        height: frame.height,
        pixelFormat: FaceMeshPixelFormat.rgba,
      ),
    );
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

      for (var i = 0; i < padded.length; i += 4) {
        padded[i] = 246;
        padded[i + 1] = 243;
        padded[i + 2] = 239;
        padded[i + 3] = 255;
      }
      final srcStride = frame.width * 4;
      final dstStride = outW * 4;
      for (var y = 0; y < frame.height; y++) {
        final srcStart = y * srcStride;
        final dstStart = (y + padY) * dstStride + padX * 4;
        padded.setRange(dstStart, dstStart + srcStride, frame.rgbaBytes, srcStart);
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
    required Set<ExploreMaskRegion> unlockedRegions,
    required bool hasNoseKiss,
  }) async {
    final width = beforeImage.width;
    final height = beforeImage.height;
    final bounds = Offset.zero & Size(width.toDouble(), height.toDouble());

    final recorder = ui.PictureRecorder();
    final canvas = ui.Canvas(recorder, bounds);

    canvas.drawImage(
      beforeImage,
      Offset.zero,
      ui.Paint()..filterQuality = ui.FilterQuality.high,
    );

    if (unlockedRegions.contains(ExploreMaskRegion.fullFinal)) {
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

    canvas.saveLayer(bounds, ui.Paint());
    canvas.save();
    alignment.applyToCanvas(canvas);
    canvas.drawImage(
      afterImage,
      Offset.zero,
      ui.Paint()..filterQuality = ui.FilterQuality.high,
    );
    canvas.restore();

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

    canvas.restore();
    canvas.restore();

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
    required ExploreMaskRegion region,
    required bool hasNoseKiss,
  }) {
    final w = geo.faceW;
    switch (region) {
      case ExploreMaskRegion.foundationBase:
        // Central complexion first, leaving outer temples & jawline for contour step.
        _fillFeathered(
          canvas,
          FaceGeometry.smoothClosedPath(geo.faceOval, expand: 0.90),
          blurSigma: w * 0.040,
        );
      case ExploreMaskRegion.contourAndGlow:
        // Expands base out to temples, cheek hollows, jawline & nose bridge.
        _fillFeathered(
          canvas,
          FaceGeometry.smoothClosedPath(geo.faceOval, expand: 1.04),
          blurSigma: w * 0.036,
        );
      case ExploreMaskRegion.cheeksBlush:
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
      case ExploreMaskRegion.eyeCreaseSmoke:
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
      case ExploreMaskRegion.eyeLidAndLiner:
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
      case ExploreMaskRegion.brows:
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
      case ExploreMaskRegion.lips:
        _fillFeathered(
          canvas,
          FaceGeometry.smoothClosedPath(geo.lipsOuter, expand: 1.24),
          blurSigma: w * 0.014,
        );
      case ExploreMaskRegion.fullFinal:
        break;
    }
  }

  void _punchOutLockedRegions({
    required ui.Canvas canvas,
    required FaceGeometry geo,
    required Set<ExploreMaskRegion> unlocked,
  }) {
    final w = geo.faceW;

    if (!unlocked.contains(ExploreMaskRegion.cheeksBlush)) {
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

    final hasCrease = unlocked.contains(ExploreMaskRegion.eyeCreaseSmoke);
    final hasLid = unlocked.contains(ExploreMaskRegion.eyeLidAndLiner);

    if (!hasCrease && !hasLid) {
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

    if (!unlocked.contains(ExploreMaskRegion.brows)) {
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

    if (!unlocked.contains(ExploreMaskRegion.lips)) {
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
