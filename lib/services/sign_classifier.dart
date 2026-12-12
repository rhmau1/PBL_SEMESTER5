import 'package:flutter/foundation.dart';

import '../models/sign_prediction.dart';
import 'still_image_hand_detector.dart';
import 'svm_hog_classifier.dart';

enum SignModel {
  svmHog(id: 'svm_hog', name: 'SVM Hybrid (HOG+Contour+MediaPipe)');

  const SignModel({required this.id, required this.name});

  final String id;
  final String name;
}

class SignClassifier {
  SignClassifier._();

  static final SignClassifier instance = SignClassifier._();
  final _backend = SvmHogClassifier.instance;
  final _stillDetector = const StillImageHandDetector();

  int? get loadedFeatureCount => _backend.loadedFeatureCount;

  Future<void> initialize({SignModel model = SignModel.svmHog}) =>
      _backend.initialize();

  Future<SignPrediction> classifyFile(
    String path, {
    SignModel model = SignModel.svmHog,
  }) => _classifyStillImage(path, refineUpload: false);

  Future<SignPrediction> _classifyStillImage(
    String path, {
    required bool refineUpload,
  }) async {
    final sw = kDebugMode ? (Stopwatch()..start()) : null;
    final decoded = await _stillDetector.loadImageWithGray(path);
    final decodeMs = sw?.elapsedMilliseconds;
    final landmarks = await _stillDetector.detect(decoded.image);
    final mpMs = sw?.elapsedMilliseconds;
    final points = landmarks
        .map((p) => (x: p.dx, y: p.dy))
        .toList(growable: false);
    final result = await _backend.classifyGrayWithLandmarks(
      gray: decoded.gray,
      width: decoded.image.width,
      height: decoded.image.height,
      landmarks: points,
      refineUpload: refineUpload,
    );
    if (kDebugMode && sw != null) {
      debugPrint(
        'STILL_STAGE decode=${decodeMs}ms mediapipe=${mpMs! - decodeMs!}ms '
        'svm=${sw.elapsedMilliseconds - mpMs}ms total=${sw.elapsedMilliseconds}ms',
      );
    }
    return _adapt(result);
  }

  Future<SignPrediction> classifyUploadFile(
    String path, {
    SignModel model = SignModel.svmHog,
  }) => _classifyStillImage(path, refineUpload: true);

  Future<SignPrediction?> classifyLumaWithLandmarks({
    required Uint8List bytes,
    required int width,
    required int height,
    required int stride,
    required int pixelStride,
    required int rotation,
    required List<({double x, double y})> landmarks,
  }) async {
    final result = await _backend.classifyLumaWithLandmarks(
      bytes: bytes,
      width: width,
      height: height,
      stride: stride,
      pixelStride: pixelStride,
      rotation: rotation,
      landmarks: landmarks,
    );
    return result == null ? null : _adapt(result);
  }

  Future<SignPrediction?> classifyLuma({
    required Uint8List bytes,
    required int width,
    required int height,
    required int stride,
    required int pixelStride,
    required int rotation,
  }) async {
    final result = await _backend.classifyLuma(
      bytes: bytes,
      width: width,
      height: height,
      stride: stride,
      pixelStride: pixelStride,
      rotation: rotation,
    );
    return result == null ? null : _adapt(result);
  }

  SignPrediction _adapt(SvmHogPrediction result) => SignPrediction(
    label: result.label,
    confidence: null,
    scores: result.scores,
    agreement: result.accepted,
  );
}
