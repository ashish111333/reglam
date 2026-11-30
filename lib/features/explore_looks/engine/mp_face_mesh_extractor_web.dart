import 'dart:convert';
import 'dart:js_interop';
import 'dart:ui' show Offset;

import 'package:flutter/foundation.dart';

@JS('reglamExtractFaceLandmarks')
external JSPromise<JSString> _jsExtractFaceLandmarks(
  JSUint8Array rgbaBytes,
  JSNumber width,
  JSNumber height,
);

Future<List<Offset>?> extractSingleMediaPipeLandmarks(
  Uint8List rgba,
  int width,
  int height,
) => _detectSingle(rgba, width, height);

Future<(List<Offset>?, List<Offset>?)> extractMediaPipeLandmarks({
  required Uint8List beforeRgba,
  required int beforeWidth,
  required int beforeHeight,
  required Uint8List afterRgba,
  required int afterWidth,
  required int afterHeight,
}) async {
  final beforeNorm = await _detectSingle(beforeRgba, beforeWidth, beforeHeight);
  final afterNorm = await _detectSingle(afterRgba, afterWidth, afterHeight);
  return (beforeNorm, afterNorm);
}

Future<List<Offset>?> _detectSingle(
  Uint8List rgba,
  int width,
  int height,
) async {
  try {
    final jsStr = await _jsExtractFaceLandmarks(
      rgba.toJS,
      width.toJS,
      height.toJS,
    ).toDart;
    final raw = jsStr.toDart;
    if (raw == 'null' || raw.isEmpty) {
      debugPrint('Web MediaPipe FaceLandmarker returned null for ${width}x$height');
      return null;
    }
    final decoded = jsonDecode(raw);
    if (decoded is! List || decoded.length < 468) {
      debugPrint('Web MediaPipe FaceLandmarker returned insufficient landmarks');
      return null;
    }
    return [
      for (final item in decoded)
        if (item is List && item.length >= 2)
          Offset((item[0] as num).toDouble(), (item[1] as num).toDouble()),
    ];
  } catch (e) {
    debugPrint('Web MediaPipe FaceLandmarker bridge error: $e');
    return null;
  }
}
