import 'dart:io';
import 'dart:isolate';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:image/image.dart' as img;

import 'svm_hog_input.dart';

class HandImageException implements Exception {
  const HandImageException(this.message);

  final String message;

  @override
  String toString() => message;
}

class DecodedStillImage {
  const DecodedStillImage({required this.image, required this.gray});

  final img.Image image;
  final Uint8List gray;
}

/// MediaPipe IMAGE mode adapted from main branch, independent of live camera detector.
class StillImageHandDetector {
  const StillImageHandDetector();

  static const _channel = MethodChannel('latih_isyarat/image_hand_landmarker');
  static const _channelTimeout = Duration(seconds: 15);

  Future<DecodedStillImage> loadImageWithGray(String path) async {
    final result = await compute(_decodeStillWithGray, path);
    return DecodedStillImage(
      image: result.image,
      gray: result.gray.materialize().asUint8List(),
    );
  }

  /// Maps normalized coordinates from a padded image back to [0.0..1.0] in the original image.
  static Offset mapPaddedLandmarkToOriginal(
    double x,
    double y, {
    required int width,
    required int height,
    required int padX,
    required int padY,
  }) {
    final padW = width + 2 * padX;
    final padH = height + 2 * padY;
    return Offset(
      ((x * padW - padX) / width).clamp(0.0, 1.0),
      ((y * padH - padY) / height).clamp(0.0, 1.0),
    );
  }

  /// Maps normalized coordinates from a center-cropped region back to [0.0..1.0] in the original image.
  static Offset mapCenterCropLandmarkToOriginal(
    double x,
    double y, {
    required int width,
    required int height,
    required int cropLeft,
    required int cropTop,
    required int cropWidth,
    required int cropHeight,
  }) => Offset(
    ((cropLeft + x * cropWidth) / width).clamp(0.0, 1.0),
    ((cropTop + y * cropHeight) / height).clamp(0.0, 1.0),
  );

  Future<List<Offset>?> _detectRaw(img.Image candidate) async {
    final Uint8List bytes = img.encodeJpg(candidate, quality: 95);
    final List<dynamic>? hands;
    try {
      hands = await _channel
          .invokeListMethod<dynamic>('detect', {'bytes': bytes})
          .timeout(
            _channelTimeout,
            onTimeout: () => throw const HandImageException(
              'Deteksi tangan kehabisan waktu. Coba foto lain.',
            ),
          );
    } on MissingPluginException {
      throw const HandImageException(
        'Deteksi tangan belum tersedia. Hentikan aplikasi lalu jalankan ulang.',
      );
    } on PlatformException {
      throw const HandImageException(
        'MediaPipe gagal memproses gambar. Coba gambar lain.',
      );
    }
    if (hands == null || hands.isEmpty) return null;
    if (hands.length != 1) {
      throw const HandImageException(
        'Gunakan satu tangan dalam setiap gambar.',
      );
    }
    final points = hands.single as List<dynamic>;
    if (points.length != 21) {
      throw const HandImageException('Posisi tangan tidak dapat dibaca.');
    }
    return List<Offset>.unmodifiable(
      points.map((point) {
        final coordinates = point as List<dynamic>;
        final x = (coordinates[0] as num).toDouble();
        final y = (coordinates[1] as num).toDouble();
        if (!x.isFinite || !y.isFinite) {
          throw const HandImageException('Posisi tangan tidak dapat dibaca.');
        }
        return Offset(x.clamp(0.0, 1.0), y.clamp(0.0, 1.0));
      }),
    );
  }

  Future<List<Offset>> detect(img.Image image) async {
    final det = _prepareDetectionImage(image);
    final direct = await _detectRaw(det);
    if (direct != null) return direct;

    // Pass 2: 20% border padding helps hands touching frame edges.
    final padX = math.max(8, (det.width * 0.2).round());
    final padY = math.max(8, (det.height * 0.2).round());
    final padded = _padWithBorderMedian(det, padX: padX, padY: padY);
    final paddedResult = await _detectRaw(padded);
    if (paddedResult != null) {
      return List<Offset>.unmodifiable(
        paddedResult.map(
          (p) => mapPaddedLandmarkToOriginal(
            p.dx,
            p.dy,
            width: det.width,
            height: det.height,
            padX: padX,
            padY: padY,
          ),
        ),
      );
    }

    // Pass 3 (80%) removes outer shadow/frame margins without clipping wrists;
    // Pass 4 (60%) helps small hands in wide photos.
    for (final fraction in const [0.8, 0.6]) {
      final cropW = (det.width * fraction).round();
      final cropH = (det.height * fraction).round();
      if (cropW < 28 || cropH < 28) continue;
      final cropL = (det.width - cropW) ~/ 2;
      final cropT = (det.height - cropH) ~/ 2;
      final cropped = img.copyCrop(
        det,
        x: cropL,
        y: cropT,
        width: cropW,
        height: cropH,
      );
      final croppedResult = await _detectRaw(cropped);
      if (croppedResult != null) {
        return List<Offset>.unmodifiable(
          croppedResult.map(
            (p) => mapCenterCropLandmarkToOriginal(
              p.dx,
              p.dy,
              width: det.width,
              height: det.height,
              cropLeft: cropL,
              cropTop: cropT,
              cropWidth: cropW,
              cropHeight: cropH,
            ),
          ),
        );
      }
    }

    throw const HandImageException(
      'Tangan tidak terdeteksi. Gunakan foto dengan seluruh jari terlihat.',
    );
  }
}

img.Image _prepareDetectionImage(img.Image image) {
  final longest = math.max(image.width, image.height);
  if (longest >= 384 || longest < 1) return image;
  final scale = 384 / longest;
  return img.copyResize(
    image,
    width: (image.width * scale).round().clamp(1, 384),
    height: (image.height * scale).round().clamp(1, 384),
    interpolation: img.Interpolation.linear,
  );
}

img.Image _padWithBorderMedian(
  img.Image image, {
  required int padX,
  required int padY,
}) {
  final rs = <int>[], gs = <int>[], bs = <int>[];
  for (var x = 0; x < image.width; x++) {
    for (final y in [0, image.height - 1]) {
      final p = image.getPixel(x, y);
      rs.add(p.r.toInt());
      gs.add(p.g.toInt());
      bs.add(p.b.toInt());
    }
  }
  for (var y = 0; y < image.height; y++) {
    for (final x in [0, image.width - 1]) {
      final p = image.getPixel(x, y);
      rs.add(p.r.toInt());
      gs.add(p.g.toInt());
      bs.add(p.b.toInt());
    }
  }
  rs.sort();
  gs.sort();
  bs.sort();
  final bg = img.ColorRgb8(
    rs[rs.length ~/ 2],
    gs[gs.length ~/ 2],
    bs[bs.length ~/ 2],
  );
  final out = img.Image(
    width: image.width + 2 * padX,
    height: image.height + 2 * padY,
    numChannels: image.numChannels,
  );
  img.fill(out, color: bg);
  img.compositeImage(out, image, dstX: padX, dstY: padY);
  return out;
}

img.Image _decodeStillImage(String path) {
  final Uint8List bytes;
  try {
    bytes = File(path).readAsBytesSync();
  } on PathNotFoundException {
    throw const HandImageException('File gambar tidak ditemukan.');
  }
  final image = SvmHogInput.decode(bytes);
  if (image == null) {
    throw const HandImageException('Format gambar tidak dapat dibaca.');
  }
  final longest = image.width > image.height ? image.width : image.height;
  if (longest <= 1024) return image;
  return img.copyResize(
    image,
    width: (image.width * 1024 / longest).round().clamp(1, 1024),
    height: (image.height * 1024 / longest).round().clamp(1, 1024),
    interpolation: img.Interpolation.average,
  );
}

({img.Image image, TransferableTypedData gray}) _decodeStillWithGray(
  String path,
) {
  final image = _decodeStillImage(path);
  final gray = SvmHogInput.imageToGrayBytes(image);
  return (image: image, gray: TransferableTypedData.fromList([gray]));
}
