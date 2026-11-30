import 'dart:ui' show Offset;

import 'package:flutter/foundation.dart';
import 'package:mediapipe_face_mesh/mediapipe_face_mesh.dart';

Future<List<Offset>?> extractSingleMediaPipeLandmarks(
  Uint8List rgba,
  int width,
  int height,
) async {
  return null;
}

Future<(List<Offset>?, List<Offset>?)> extractMediaPipeLandmarks({
  required Uint8List beforeRgba,
  required int beforeWidth,
  required int beforeHeight,
  required Uint8List afterRgba,
  required int afterWidth,
  required int afterHeight,
}) async {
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
    var beforeNorm = _runSingleDetection(
      pipeline,
      beforeRgba,
      beforeWidth,
      beforeHeight,
    );
    beforeNorm ??= await _retryFullRangeOrPadded(
      beforeRgba,
      beforeWidth,
      beforeHeight,
      mesh,
      delegate,
    );

    var afterNorm = _runSingleDetection(
      pipeline,
      afterRgba,
      afterWidth,
      afterHeight,
    );
    afterNorm ??= await _retryFullRangeOrPadded(
      afterRgba,
      afterWidth,
      afterHeight,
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
  Uint8List rgbaBytes,
  int width,
  int height,
) {
  final res = pipeline.process(
    FaceMeshImage(
      pixels: rgbaBytes,
      width: width,
      height: height,
      pixelFormat: FaceMeshPixelFormat.rgba,
    ),
  );
  final lm = res.meshResult?.landmarks;
  if (lm == null || lm.length < 468) return null;
  return [for (final p in lm) Offset(p.x, p.y)];
}

Future<List<Offset>?> _retryFullRangeOrPadded(
  Uint8List rgbaBytes,
  int width,
  int height,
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
    final padX = (width * 0.25).round();
    final padY = (height * 0.25).round();
    final outW = width + padX * 2;
    final outH = height + padY * 2;
    final padded = Uint8List(outW * outH * 4);

    for (var i = 0; i < padded.length; i += 4) {
      padded[i] = 246;
      padded[i + 1] = 243;
      padded[i + 2] = 239;
      padded[i + 3] = 255;
    }
    final srcStride = width * 4;
    final dstStride = outW * 4;
    for (var y = 0; y < height; y++) {
      final srcStart = y * srcStride;
      final dstStart = (y + padY) * dstStride + padX * 4;
      padded.setRange(dstStart, dstStart + srcStride, rgbaBytes, srcStart);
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
          (p.x * outW - padX) / width,
          (p.y * outH - padY) / height,
        ),
    ];
  } catch (_) {
    return null;
  } finally {
    fullDetector?.close();
  }
}
