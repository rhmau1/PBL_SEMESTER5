import 'dart:async';
import 'dart:io';
import 'dart:isolate';

import 'package:flutter/services.dart';
import 'package:image/image.dart' as img;

import 'svm_hog_input.dart';
import 'svm_hog_model.dart';

class SvmHogPrediction {
  const SvmHogPrediction({
    required this.label,
    required this.scores,
    required this.accepted,
  });

  final String label;
  final List<double> scores;
  final bool accepted;
}

class SvmHogClassifier {
  SvmHogClassifier._();

  static final SvmHogClassifier instance = SvmHogClassifier._();
  static const modelId = 'svm_multimodal_contour_v3';
  Future<({Isolate isolate, SendPort port})>? _worker;
  int? _loadedFeatureCount;

  int? get loadedFeatureCount => _loadedFeatureCount;

  Future<void> initialize() async {
    await _getWorker();
  }

  Future<({Isolate isolate, SendPort port})> _getWorker() async {
    final pending = _worker ??= _startWorker();
    try {
      return await pending;
    } catch (_) {
      if (identical(pending, _worker)) _worker = null;
      rethrow;
    }
  }

  Future<({Isolate isolate, SendPort port})> _startWorker() async {
    final replies = ReceivePort();
    ReceivePort? exitPort;
    ReceivePort? errorPort;
    Isolate? isolate;
    try {
      final data = await rootBundle.load('assets/models/svm_hog.bin.gz');
      exitPort = ReceivePort();
      errorPort = ReceivePort();
      isolate = await Isolate.spawn(
        _serve,
        (
          replies.sendPort,
          TransferableTypedData.fromList([
            data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes),
          ]),
        ),
        onExit: exitPort.sendPort,
        onError: errorPort.sendPort,
        errorsAreFatal: true,
      );
      final ready = await replies.first.timeout(const Duration(seconds: 20));
      if (ready is! (SendPort, int)) {
        throw StateError('Model SVM gagal dimuat.');
      }
      final (sendPort, featureCount) = ready;
      _loadedFeatureCount = featureCount;
      final spawned = isolate;
      late final StreamSubscription<dynamic> exitSub;
      late final StreamSubscription<dynamic> errorSub;
      exitSub = exitPort.listen((_) {
        _worker?.then((w) {
          if (identical(w.isolate, spawned)) _worker = null;
        }).catchError((_) {});
        exitSub.cancel();
        errorSub.cancel();
        exitPort?.close();
        errorPort?.close();
      });
      errorSub = errorPort.listen((err) {
        // ignore: avoid_print
        print('SvmHog worker isolate fatal error: $err');
      });
      return (isolate: spawned, port: sendPort);
    } catch (_) {
      exitPort?.close();
      errorPort?.close();
      isolate?.kill(priority: Isolate.immediate);
      rethrow;
    } finally {
      replies.close();
    }
  }



  /// Hybrid classification from an already-decoded grayscale still image buffer (zero double-decode).
  Future<SvmHogPrediction> classifyGrayWithLandmarks({
    required Uint8List gray,
    required int width,
    required int height,
    required List<({double x, double y})> landmarks,
    bool refineUpload = false,
  }) async {
    final coords = landmarks.map((p) => (p.x, p.y)).toList(growable: false);
    final prediction = await _classify(
      (
        TransferableTypedData.fromList([gray]),
        width,
        height,
        coords,
        refineUpload,
      ),
      timeout: const Duration(seconds: 30),
      killOnTimeout: false,
    );
    if (prediction == null) {
      throw const FormatException('Area tangan gagal diproses.');
    }
    return prediction;
  }

  /// Hybrid 1867/1919/1935-dim classification on a photo file using MediaPipe 21 landmarks.
  Future<SvmHogPrediction> classifyFileWithLandmarks(
    String path,
    List<({double x, double y})> landmarks, {
    bool refineUpload = false,
  }) async {
    if (!await File(path).exists()) {
      throw const FormatException('File gambar tidak ditemukan.');
    }
    final coords = landmarks.map((p) => (p.x, p.y)).toList(growable: false);
    final prediction = await _classify(
      (path, coords, refineUpload),
      timeout: const Duration(seconds: 30),
      killOnTimeout: false,
    );
    if (prediction == null) {
      throw const FormatException('Area tangan gagal diproses.');
    }
    return prediction;
  }

  /// Hybrid 1867/1919/1935-dim classification on a live luma frame using MediaPipe 21 landmarks.
  Future<SvmHogPrediction?> classifyLumaWithLandmarks({
    required Uint8List bytes,
    required int width,
    required int height,
    required int stride,
    required int pixelStride,
    required int rotation,
    required List<({double x, double y})> landmarks,
  }) {
    final coords = landmarks.map((p) => (p.x, p.y)).toList(growable: false);
    return _classify(
      (
        TransferableTypedData.fromList([bytes]),
        width,
        height,
        stride,
        pixelStride,
        rotation,
        coords,
      ),
      timeout: const Duration(seconds: 4),
      killOnTimeout: false,
    );
  }

  Future<SvmHogPrediction> classifyFile(String path) async {
    if (!await File(path).exists()) {
      throw const FormatException('File gambar tidak ditemukan.');
    }
    final prediction = await _classify(path);
    if (prediction == null) {
      throw const FormatException(
        'Area tangan tidak ditemukan. Arahkan tangan ke tengah kamera.',
      );
    }
    return prediction;
  }

  Future<SvmHogPrediction?> classifyLuma({
    required Uint8List bytes,
    required int width,
    required int height,
    required int stride,
    required int pixelStride,
    required int rotation,
  }) => _classify((bytes, width, height, stride, pixelStride, rotation));

  Future<SvmHogPrediction?> _classify(
    Object input, {
    Duration timeout = const Duration(seconds: 15),
    bool killOnTimeout = false,
  }) async {
    final worker = await _getWorker();
    final pending = _worker;
    final replies = ReceivePort();
    try {
      worker.port.send((replies.sendPort, input));
      final result = await replies.first.timeout(timeout);
      if (result is String) throw FormatException(result);
      return result as SvmHogPrediction?;
    } on TimeoutException {
      if (killOnTimeout && identical(pending, _worker)) {
        worker.isolate.kill(priority: Isolate.immediate);
        _worker = null;
      }
      throw StateError('Waktu pemrosesan gambar habis.');
    } finally {
      replies.close();
    }
  }

  static void _serve((SendPort, TransferableTypedData) setup) {
    final model = SvmHogModel(setup.$2.materialize().asUint8List());
    final messages = ReceivePort();
    setup.$1.send((messages.sendPort, model.featureCount));
    messages.listen((message) {
      final (reply, input) = message as (SendPort, Object);
      try {
        // 1. Hybrid 1867/1919/1935-dim paths with MediaPipe 21 landmarks
        if (input is (TransferableTypedData, int, int, List<(double, double)>, bool)) {
          final (grayData, width, height, coords, refineUpload) = input;
          final pts = coords.map((e) => (x: e.$1, y: e.$2)).toList(growable: false);
          if (model.featureCount == SvmHogModel.landmarkFeatureCount) {
            final p = model.predictLandmarks(pts, imageAspectRatio: width / height);
            reply.send(SvmHogPrediction(label: p.label, scores: p.scores, accepted: p.accepted));
            return;
          }
          final bounds = _landmarkBounds(pts);
          final crops = SvmHogInput.prepareHandCropFromGrayNormalizedRoi(
            grayData.materialize().asUint8List(),
            width: width,
            height: height,
            normLeft: bounds.minX,
            normTop: bounds.minY,
            normRight: bounds.maxX,
            normBottom: bounds.maxY,
            tightFraming: true,
            native64: model.usesNative64Crop,
            landmarks: pts,
          );
          reply.send(
            _predictFromLandmarkCrops(
              model,
              crops,
              pts,
              aspectRatio: width / height,
              refineUpload: refineUpload,
            ),
          );
          return;
        }

        if (input is (String, List<(double, double)>, bool)) {
          final (path, coords, refineUpload) = input;
          final image = SvmHogInput.decode(File(path).readAsBytesSync());
          if (image == null) {
            reply.send('Format gambar tidak dapat dibaca.');
            return;
          }
          reply.send(
            _classifyDecodedWithLandmarks(
              model,
              image,
              coords,
              refineUpload: refineUpload,
            ),
          );
          return;
        }

        if (input
            is (
              TransferableTypedData,
              int,
              int,
              int,
              int,
              int,
              List<(double, double)>,
            )) {
          final (
            lumaData,
            width,
            height,
            stride,
            pixelStride,
            rotation,
            coords,
          ) = input;
          final pts = coords.map((e) => (x: e.$1, y: e.$2)).toList(growable: false);
          final swapped = rotation == 90 || rotation == 270;
          final uprightW = swapped ? height : width;
          final uprightH = swapped ? width : height;
          final aspectRatio = uprightW / uprightH;
          if (model.featureCount == SvmHogModel.landmarkFeatureCount) {
            final p = model.predictLandmarks(pts, imageAspectRatio: aspectRatio);
            reply.send(
              SvmHogPrediction(label: p.label, scores: p.scores, accepted: p.accepted),
            );
            return;
          }
          final bounds = _landmarkBounds(pts);
          final crops = SvmHogInput.prepareHandCropsFromLumaNormalizedRoi(
            lumaData.materialize().asUint8List(),
            width,
            height,
            stride,
            pixelStride,
            rotation,
            normLeft: bounds.minX,
            normTop: bounds.minY,
            normRight: bounds.maxX,
            normBottom: bounds.maxY,
            tightFraming: true,
            native64: model.usesNative64Crop,
            landmarks: pts,
          );
          if (crops == null) {
            reply.send('Format gambar tidak dapat dibaca.');
            return;
          }
          reply.send(
            _predictFromLandmarkCrops(
              model,
              crops,
              pts,
              aspectRatio: aspectRatio,
              adaptiveMirror: true,
            ),
          );
          return;
        }

        // 2. Fallback automatic contour/skin segmentation paths
        final image = switch (input) {
          String path => SvmHogInput.decode(File(path).readAsBytesSync()),
          (
            Uint8List bytes,
            int width,
            int height,
            int stride,
            int pixelStride,
            int rotation,
          ) =>
            SvmHogInput.fromLuma(
              bytes,
              width,
              height,
              stride,
              pixelStride,
              rotation,
            ),
          _ => null,
        };
        if (image == null) {
          reply.send('Format gambar tidak dapat dibaca.');
          return;
        }
        final (
          crops: crops,
          rejection: rejection,
        ) = SvmHogInput.prepareHandCrops(
          image,
          tightFraming: input is String,
          includePhotoChecks: input is String,
        );
        if (rejection != null) {
          reply.send(input is String ? rejection : null);
          return;
        }
        if (model.usesHybridFeatures) {
          reply.send(
            input is String
                ? 'Tangan tidak terdeteksi oleh MediaPipe. Pastikan seluruh jari terlihat jelas.'
                : null,
          );
          return;
        }
        final prediction = model.predictCrops(crops);
        reply.send(
          SvmHogPrediction(
            label: prediction.label,
            scores: prediction.scores,
            accepted: prediction.accepted,
          ),
        );
      } catch (error, stack) {
        // ignore: avoid_print
        print('SvmHog worker error: $error\n$stack');
        reply.send('Gambar gagal diproses.');
      }
    });
  }

  static ({double minX, double minY, double maxX, double maxY}) _landmarkBounds(
    List<({double x, double y})> pts,
  ) {
    var minX = 1.0, minY = 1.0, maxX = 0.0, maxY = 0.0;
    for (final p in pts) {
      if (p.x < minX) minX = p.x;
      if (p.y < minY) minY = p.y;
      if (p.x > maxX) maxX = p.x;
      if (p.y > maxY) maxY = p.y;
    }
    return (minX: minX, minY: minY, maxX: maxX, maxY: maxY);
  }

  static SvmHogPrediction _classifyDecodedWithLandmarks(
    SvmHogModel model,
    img.Image image,
    List<(double, double)> coords, {
    bool refineUpload = false,
  }) {
    final pts = coords.map((e) => (x: e.$1, y: e.$2)).toList(growable: false);
    final aspectRatio = image.width / image.height;
    if (model.featureCount == SvmHogModel.landmarkFeatureCount) {
      final p = model.predictLandmarks(pts, imageAspectRatio: aspectRatio);
      return SvmHogPrediction(label: p.label, scores: p.scores, accepted: p.accepted);
    }
    final bounds = _landmarkBounds(pts);
    final crops = SvmHogInput.prepareHandCropFromNormalizedRoi(
      image,
      normLeft: bounds.minX,
      normTop: bounds.minY,
      normRight: bounds.maxX,
      normBottom: bounds.maxY,
      tightFraming: true,
      native64: model.usesNative64Crop,
      landmarks: pts,
    );
    return _predictFromLandmarkCrops(
      model,
      crops,
      pts,
      aspectRatio: aspectRatio,
      refineUpload: refineUpload,
    );
  }

  static SvmHogPrediction _predictFromLandmarkCrops(
    SvmHogModel model,
    List<Uint8List> crops,
    List<({double x, double y})> pts, {
    required double aspectRatio,
    bool refineUpload = false,
    bool adaptiveMirror = false,
  }) {
    final p = model.usesHybridFeatures
        ? model.predictCropsWithLandmarks(
            crops,
            pts,
            imageAspectRatio: aspectRatio,
            refineUpload: refineUpload,
            mirrorAware: true,
            adaptiveMirror: adaptiveMirror,
          )
        : model.predictCrops(crops);
    return SvmHogPrediction(label: p.label, scores: p.scores, accepted: p.accepted);
  }
}
