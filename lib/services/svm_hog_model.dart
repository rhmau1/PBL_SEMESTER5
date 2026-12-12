import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

class SvmHogModel {
  SvmHogModel(Uint8List asset) {
    final bytes = gzip.decode(asset) as Uint8List;
    final header = ByteData.sublistView(bytes);
    if (bytes.length < 24 || header.getUint32(0, Endian.big) != 0x53484731) {
      throw const FormatException('Aset SVM tidak valid.');
    }
    final width = header.getUint32(4, Endian.little);
    final count = header.getUint32(8, Endian.little);
    final classes = header.getUint32(12, Endian.little);
    if ((width != hogFeatureCount &&
            width != multimodalFeatureCount &&
            width != landmarkFeatureCount &&
            width != hybridFeatureCount &&
            width != hybridGlcmFeatureCount &&
            width != hybridGlcmV2FeatureCount) ||
        count < classes ||
        classes != 24) {
      throw const FormatException('Dimensi aset SVM tidak sesuai.');
    }
    final pairs = classes * (classes - 1) ~/ 2;
    if (bytes.length !=
        24 +
            4 *
                (2 * classes +
                    2 * width +
                    pairs +
                    (classes - 1 + width) * count)) {
      throw const FormatException('Ukuran aset SVM tidak sesuai.');
    }
    _featureCount = width;
    _gamma = header.getFloat64(16, Endian.little);
    var offset = 24;
    int nextInt() {
      final value = header.getInt32(offset, Endian.little);
      offset += 4;
      return value;
    }

    _labels = List.generate(
      classes,
      (_) => String.fromCharCode(65 + nextInt()),
    );
    if (_labels.join() != 'ABCDEFGHIKLMNOPQRSTUVWXY') {
      throw const FormatException('Urutan kelas aset SVM tidak sesuai.');
    }
    _starts = [0];
    for (var i = 0; i < classes; i++) {
      final size = nextInt();
      if (size < 1) throw const FormatException('Kelas SVM kosong.');
      _starts.add(_starts.last + size);
    }
    if (_starts.last != count || !_gamma.isFinite || _gamma <= 0) {
      throw const FormatException('Parameter aset SVM tidak sesuai.');
    }

    Float32List nextFloats(int length) {
      final result = Float32List.view(
        bytes.buffer,
        bytes.offsetInBytes + offset,
        length,
      );
      offset += length * 4;
      return result;
    }

    _mean = nextFloats(width);
    _scale = nextFloats(width);
    _intercepts = nextFloats(pairs);
    _coefficients = nextFloats((classes - 1) * count);
    final rawVectors = nextFloats(width * count);
    _stride4 = (width + 3) ~/ 4;
    final paddedRow = _stride4 * 4;
    final paddedVectors = Float32List(paddedRow * count);
    for (var i = 0; i < count; i++) {
      paddedVectors.setRange(
        i * paddedRow,
        i * paddedRow + width,
        rawVectors,
        i * width,
      );
    }
    _vectors4 = paddedVectors.buffer.asFloat32x4List();
    _inputFlat = Float32List(paddedRow);
    _input4 = _inputFlat.buffer.asFloat32x4List();
    _kernels = Float64List(count);
  }

  static const landmarkFeatureCount = 52;
  static const richLandmarkFeatureCount = 80;
  static const richLandmarkV2FeatureCount = 96;
  static const hogFeatureCount = 1764;
  static const glcmFeatureCount = 24;
  // 1764 (HOG) + 40 (LBP 2x2 uniform) + 7 (Hu Moments) + 4 (Contour Geometry)
  static const multimodalFeatureCount = 1815;
  // 1815 (HOG + LBP + Hu + Contour) + 52 (MediaPipe Landmarks)
  static const hybridFeatureCount = 1867;
  // 1764 (HOG) + 40 (LBP) + 24 (GLCM 4-dir) + 7 (Hu) + 4 (Contour) + 80 (Rich Landmarks)
  static const hybridGlcmFeatureCount = 1919;
  // 1764 (HOG) + 40 (LBP) + 24 (GLCM 4-dir) + 7 (Hu) + 4 (Contour) + 96 (Rich Landmarks V2)
  static const hybridGlcmV2FeatureCount = 1935;
  static const minimumUploadScoreGap = 0.5;
  static const minimumLiveScoreGap = 0.25;

  late final int _featureCount, _stride4;
  late final double _gamma;
  late final List<String> _labels;
  late final List<int> _starts;
  late final Float32List _mean, _scale, _intercepts, _coefficients, _inputFlat;
  late final Float32x4List _vectors4, _input4;
  late final Float64List _kernels;

  int get featureCount => _featureCount;
  bool get usesHybridFeatures =>
      _featureCount == hybridFeatureCount ||
      _featureCount == hybridGlcmFeatureCount ||
      _featureCount == hybridGlcmV2FeatureCount;
  bool get usesNative64Crop =>
      _featureCount == hybridGlcmFeatureCount ||
      _featureCount == hybridGlcmV2FeatureCount;

  Float32List _extractActiveHybridFeatures(
    Uint8List pixels,
    List<({double x, double y})> landmarks, {
    double imageAspectRatio = 1.0,
  }) {
    if (_featureCount == hybridGlcmV2FeatureCount) {
      return extractHybridGlcmV2Features(
        pixels,
        landmarks,
        imageAspectRatio: imageAspectRatio,
      );
    }
    if (_featureCount == hybridGlcmFeatureCount) {
      return extractHybridGlcmFeatures(
        pixels,
        landmarks,
        imageAspectRatio: imageAspectRatio,
      );
    }
    return extractHybridFeatures(
      pixels,
      landmarks,
      imageAspectRatio: imageAspectRatio,
    );
  }

  ({String label, List<double> scores, bool accepted}) predictCropsWithLandmarks(
    List<Uint8List> crops,
    List<({double x, double y})> landmarks, {
    double imageAspectRatio = 1.0,
    bool refineUpload = false,
    bool mirrorAware = false,
    bool adaptiveMirror = false,
  }) {
    ({String label, List<double> scores}) predictCrop(
      Uint8List pixels,
      List<({double x, double y})> pts,
    ) => predict(
      _extractActiveHybridFeatures(
        pixels,
        pts,
        imageAspectRatio: imageAspectRatio,
      ),
    );
    final tight = predictCrop(crops.first, landmarks);
    final wide = predictCrop(crops.last, landmarks);
    if (refineUpload) {
      final firstPass = _uploadDecision(
        tight,
        wide,
        mirrorTight: mirrorAware
            ? predictCrop(
                flipHorizontal64(crops.first),
                flipLandmarksX(landmarks),
              )
            : null,
        mirrorWide: mirrorAware
            ? predictCrop(
                flipHorizontal64(crops.last),
                flipLandmarksX(landmarks),
              )
            : null,
      );
      if (firstPass.accepted || usesNative64Crop) return firstPass;

      final adjustedTight = stretchUploadContrast(crops.first);
      final adjustedWide = stretchUploadContrast(crops.last);
      final retryTight = identical(adjustedTight, crops.first)
          ? tight
          : predictCrop(adjustedTight, landmarks);
      final retryWide = identical(adjustedWide, crops.last)
          ? wide
          : predictCrop(adjustedWide, landmarks);
      final retried = _uploadDecision(
        retryTight,
        retryWide,
        mirrorTight: mirrorAware
            ? predictCrop(
                flipHorizontal64(adjustedTight),
                flipLandmarksX(landmarks),
              )
            : null,
        mirrorWide: mirrorAware
            ? predictCrop(
                flipHorizontal64(adjustedWide),
                flipLandmarksX(landmarks),
              )
            : null,
      );
      if (retried.accepted) return retried;
      return firstPass;
    }
    if (mirrorAware) {
      if (adaptiveMirror && tight.label == wide.label) {
        final pairScores = List<double>.generate(
          _labels.length,
          (i) => (tight.scores[i] + wide.scores[i]) * 0.5,
        );
        var pairWinner = 0;
        for (var i = 1; i < pairScores.length; i++) {
          if (pairScores[i] > pairScores[pairWinner]) pairWinner = i;
        }
        var pairRunnerUp = double.negativeInfinity;
        for (var i = 0; i < pairScores.length; i++) {
          if (i != pairWinner) {
            pairRunnerUp = math.max(pairRunnerUp, pairScores[i]);
          }
        }
        if (pairScores[pairWinner] - pairRunnerUp >= minimumLiveScoreGap) {
          return (
            label: _labels[pairWinner],
            scores: pairScores,
            accepted: true,
          );
        }
      }
      final flippedLandmarks = flipLandmarksX(landmarks);
      final tightFlip = predictCrop(
        flipHorizontal64(crops.first),
        flippedLandmarks,
      );
      final wideFlip = predictCrop(
        flipHorizontal64(crops.last),
        flippedLandmarks,
      );
      final scores = List<double>.generate(
        _labels.length,
        (i) =>
            (tight.scores[i] +
                wide.scores[i] +
                tightFlip.scores[i] +
                wideFlip.scores[i]) /
            4.0,
      );
      var winner = 0;
      for (var i = 1; i < scores.length; i++) {
        if (scores[i] > scores[winner]) winner = i;
      }
      var runnerUp = double.negativeInfinity;
      for (var i = 0; i < scores.length; i++) {
        if (i != winner) runnerUp = math.max(runnerUp, scores[i]);
      }
      final winnerLabel = _labels[winner];
      final pairAgreed =
          (tight.label == winnerLabel && wide.label == winnerLabel) ||
          (tightFlip.label == winnerLabel && wideFlip.label == winnerLabel) ||
          (tight.label == winnerLabel && tightFlip.label == winnerLabel);
      return (
        label: winnerLabel,
        scores: scores,
        accepted:
            pairAgreed && scores[winner] - runnerUp >= minimumLiveScoreGap,
      );
    }
    return (
      label: tight.label,
      scores: tight.scores,
      accepted: tight.label == wide.label,
    );
  }

  ({String label, List<double> scores, bool accepted}) _uploadDecision(
    ({String label, List<double> scores}) tight,
    ({String label, List<double> scores}) wide, {
    ({String label, List<double> scores})? mirrorTight,
    ({String label, List<double> scores})? mirrorWide,
  }) {
    if (mirrorTight != null && mirrorWide != null) {
      final scores = List<double>.generate(
        _labels.length,
        (i) =>
            (tight.scores[i] +
                wide.scores[i] +
                mirrorTight.scores[i] +
                mirrorWide.scores[i]) /
            4.0,
      );
      var winner = 0;
      for (var i = 1; i < scores.length; i++) {
        if (scores[i] > scores[winner]) winner = i;
      }
      var runnerUp = double.negativeInfinity;
      for (var i = 0; i < scores.length; i++) {
        if (i != winner) runnerUp = math.max(runnerUp, scores[i]);
      }
      final winnerLabel = _labels[winner];
      final agreed =
          (tight.label == winnerLabel && wide.label == winnerLabel) ||
          (mirrorTight.label == winnerLabel &&
              mirrorWide.label == winnerLabel) ||
          (tight.label == winnerLabel && mirrorTight.label == winnerLabel);
      return (
        label: winnerLabel,
        scores: scores,
        accepted: agreed && scores[winner] - runnerUp >= minimumUploadScoreGap,
      );
    }
    final scores = List<double>.generate(
      _labels.length,
      (i) => (tight.scores[i] + wide.scores[i]) / 2,
    );
    final index = _labels.indexOf(tight.label);
    var runnerUp = double.negativeInfinity;
    for (var i = 0; i < scores.length; i++) {
      if (i != index) runnerUp = math.max(runnerUp, scores[i]);
    }
    return (
      label: tight.label,
      scores: scores,
      accepted:
          tight.label == wide.label &&
          scores[index] - runnerUp >= minimumUploadScoreGap,
    );
  }

  /// Horizontally mirrors a 64x64 grayscale hand crop for left/right symmetry.
  static Uint8List flipHorizontal64(Uint8List pixels) {
    const size = 64;
    if (pixels.length != size * size) {
      throw ArgumentError('Gambar 64x64 diperlukan.');
    }
    final out = Uint8List(size * size);
    for (var y = 0; y < size; y++) {
      final rowOffset = y * size;
      for (var x = 0; x < size; x++) {
        out[rowOffset + x] = pixels[rowOffset + (size - 1 - x)];
      }
    }
    return out;
  }

  /// Mirrors normalized landmark x coordinates horizontally across [0.0, 1.0].
  static List<({double x, double y})> flipLandmarksX(
    List<({double x, double y})> landmarks,
  ) =>
      landmarks.map((p) => (x: 1.0 - p.x, y: p.y)).toList(growable: false);

  static Uint8List stretchUploadContrast(Uint8List pixels) {
    final histogram = List<int>.filled(256, 0);
    for (final pixel in pixels) {
      histogram[pixel]++;
    }

    int percentile(double fraction) {
      final rank = (pixels.length * fraction).floor();
      var cumulative = 0;
      for (var value = 0; value < histogram.length; value++) {
        cumulative += histogram[value];
        if (cumulative > rank) return value;
      }
      return 255;
    }

    final low = percentile(0.05);
    final high = percentile(0.95);
    if (high - low < 32 || (low == 0 && high == 255)) return pixels;
    return Uint8List.fromList([
      for (final pixel in pixels)
        ((pixel - low) * 255 / (high - low)).round().clamp(0, 255),
    ]);
  }

  /// Hybrid 1867-dim vector: 1815 multimodal image/contour features + 52 MediaPipe landmark features.
  static Float32List extractHybridFeatures(
    Uint8List pixels,
    List<({double x, double y})> landmarks, {
    double imageAspectRatio = 1.0,
  }) {
    final mm = multimodalFeatures(pixels);
    final lm = extractLandmarkFeatures(
      landmarks,
      imageAspectRatio: imageAspectRatio,
    );
    final out = Float32List(hybridFeatureCount);
    out.setRange(0, mm.length, mm);
    out.setRange(mm.length, hybridFeatureCount, lm);
    return out;
  }

  /// Upgraded Hybrid + GLCM 1919-dim vector:
  /// 1764 (HOG) + 40 (LBP) + 24 (GLCM 4-dir) + 7 (Hu) + 4 (Contour) + 80 (Rich Landmarks).
  static Float32List extractHybridGlcmFeatures(
    Uint8List pixels,
    List<({double x, double y})> landmarks, {
    double imageAspectRatio = 1.0,
  }) => _buildHybridGlcmFeatures(
    pixels,
    landmarks,
    imageAspectRatio: imageAspectRatio,
    includeV2: false,
  );

  /// Upgraded Hybrid + GLCM V2 1935-dim vector:
  /// 1764 (HOG) + 40 (LBP) + 24 (GLCM 4-dir) + 7 (Hu) + 4 (Contour) + 96 (Rich Landmarks V2).
  static Float32List extractHybridGlcmV2Features(
    Uint8List pixels,
    List<({double x, double y})> landmarks, {
    double imageAspectRatio = 1.0,
  }) => _buildHybridGlcmFeatures(
    pixels,
    landmarks,
    imageAspectRatio: imageAspectRatio,
    includeV2: true,
  );

  static Float32List _buildHybridGlcmFeatures(
    Uint8List pixels,
    List<({double x, double y})> landmarks, {
    required double imageAspectRatio,
    required bool includeV2,
  }) {
    final normalized = stretchUploadContrast(pixels);
    final hogVec = hog(normalized);
    final lbpVec = lbpGrid2x2(normalized);
    final glcmVec = glcmFeatures(normalized);
    final mask = _foregroundMask64(normalized);
    final huVec = huMoments(mask);
    final geoVec = contourGeometry(mask);
    final lmVec = _buildRichLandmarkFeatures(
      landmarks,
      imageAspectRatio: imageAspectRatio,
      includeV2: includeV2,
    );

    final out = Float32List(
      includeV2 ? hybridGlcmV2FeatureCount : hybridGlcmFeatureCount,
    );
    var offset = 0;
    out.setRange(offset, offset + hogVec.length, hogVec);
    offset += hogVec.length;
    out.setRange(offset, offset + lbpVec.length, lbpVec);
    offset += lbpVec.length;
    out.setRange(offset, offset + glcmVec.length, glcmVec);
    offset += glcmVec.length;
    out.setRange(offset, offset + huVec.length, huVec);
    offset += huVec.length;
    out.setRange(offset, offset + geoVec.length, geoVec);
    offset += geoVec.length;
    out.setRange(offset, offset + lmVec.length, lmVec);
    return out;
  }

  /// 80-dim Rich MediaPipe 21-landmark features:
  /// 52 base normalized coords/distances + 28 rotation/mirror-invariant
  /// finger straightness, PIP flexion angles, thumb-knuckle topology, and palm projections.
  static Float32List extractRichLandmarkFeatures(
    List<({double x, double y})> landmarks, {
    double imageAspectRatio = 1.0,
  }) => _buildRichLandmarkFeatures(
    landmarks,
    imageAspectRatio: imageAspectRatio,
    includeV2: false,
  );

  /// 96-dim Rich MediaPipe V2 landmark features:
  /// 80-dim rich landmarks + 16 rotation/mirror-invariant DIP flexion,
  /// total hook angle, and index-vs-middle reach/separation ratios.
  static Float32List extractRichLandmarkV2Features(
    List<({double x, double y})> landmarks, {
    double imageAspectRatio = 1.0,
  }) => _buildRichLandmarkFeatures(
    landmarks,
    imageAspectRatio: imageAspectRatio,
    includeV2: true,
  );

  static Float32List _buildRichLandmarkFeatures(
    List<({double x, double y})> landmarks, {
    required double imageAspectRatio,
    required bool includeV2,
  }) {
    final base = extractLandmarkFeatures(
      landmarks,
      imageAspectRatio: imageAspectRatio,
    );
    final out = Float32List(
      includeV2 ? richLandmarkV2FeatureCount : richLandmarkFeatureCount,
    );
    out.setRange(0, base.length, base);

    final shiftedX = List<double>.generate(21, (i) => base[i * 2]);
    final shiftedY = List<double>.generate(21, (i) => base[i * 2 + 1]);
    double dist(int a, int b) {
      final dx = shiftedX[a] - shiftedX[b];
      final dy = shiftedY[a] - shiftedY[b];
      return math.sqrt(dx * dx + dy * dy);
    }

    double angleCos(double v1x, double v1y, double v2x, double v2y) {
      final denom =
          math.sqrt((v1x * v1x + v1y * v1y) * (v2x * v2x + v2y * v2y)) + 1e-6;
      return ((v1x * v2x + v1y * v2y) / denom).clamp(-1.0, 1.0);
    }

    var offset = base.length;
    const chains = [
      [1, 2, 3, 4],
      [5, 6, 7, 8],
      [9, 10, 11, 12],
      [13, 14, 15, 16],
      [17, 18, 19, 20],
    ];
    // 5 finger straightness ratios (separates D vs X clearly)
    for (final c in chains) {
      final path =
          dist(c[0], c[1]) + dist(c[1], c[2]) + dist(c[2], c[3]) + 1e-6;
      out[offset++] = dist(c[0], c[3]) / path;
    }
    // 5 PIP joint bend cosines (1 = straight, <= 0 = flexed)
    for (final c in chains) {
      out[offset++] = angleCos(
        shiftedX[c[1]] - shiftedX[c[0]],
        shiftedY[c[1]] - shiftedY[c[0]],
        shiftedX[c[2]] - shiftedX[c[1]],
        shiftedY[c[2]] - shiftedY[c[1]],
      );
    }
    // 5 fingertip distances to middle MCP palm center (9)
    for (final tip in [4, 8, 12, 16, 20]) {
      out[offset++] = dist(9, tip);
    }
    // 6 thumb-tip distances to inner finger knuckles (separates T, N, M, S, A)
    for (final joint in [5, 6, 9, 10, 13, 17]) {
      out[offset++] = dist(4, joint);
    }
    // 2 rotation- & mirror-invariant palm-basis thumb coordinates
    final ux = shiftedX[17] - shiftedX[5];
    final uy = shiftedY[17] - shiftedY[5];
    final uLen2 = ux * ux + uy * uy + 1e-6;
    final vx = shiftedX[9] - shiftedX[0];
    final vy = shiftedY[9] - shiftedY[0];
    final vLen = math.sqrt(vx * vx + vy * vy) + 1e-6;
    final tx = shiftedX[4] - shiftedX[5];
    final ty = shiftedY[4] - shiftedY[5];
    out[offset++] = (tx * ux + ty * uy) / uLen2;
    out[offset++] = (tx * vx + ty * vy) / (vLen * vLen);
    // 5 axial fingertip heights along palm vector (0 -> 9)
    final vUnitX = vx / vLen;
    final vUnitY = vy / vLen;
    for (final tip in [4, 8, 12, 16, 20]) {
      out[offset++] = shiftedX[tip] * vUnitX + shiftedY[tip] * vUnitY;
    }

    if (includeV2) {
      // 5 DIP / IP joint bend cosines (detects hooked index tip in X vs straight D/H)
      for (final c in chains) {
        out[offset++] = angleCos(
          shiftedX[c[2]] - shiftedX[c[1]],
          shiftedY[c[2]] - shiftedY[c[1]],
          shiftedX[c[3]] - shiftedX[c[2]],
          shiftedY[c[3]] - shiftedY[c[2]],
        );
      }
      // 5 overall hook cosines (MCP->PIP vs PIP->TIP, resilient to 2D foreshortening)
      for (final c in chains) {
        out[offset++] = angleCos(
          shiftedX[c[1]] - shiftedX[c[0]],
          shiftedY[c[1]] - shiftedY[c[0]],
          shiftedX[c[3]] - shiftedX[c[1]],
          shiftedY[c[3]] - shiftedY[c[1]],
        );
      }
      // 6 palm-normalized finger reach & index-vs-middle separation (separates X from H/G)
      final palmLen = dist(0, 9) + 1e-6;
      final indexReach = dist(5, 8) / palmLen;
      final middleReach = dist(9, 12) / palmLen;
      out[offset++] = indexReach;
      out[offset++] = middleReach;
      out[offset++] = indexReach - middleReach;
      out[offset++] = dist(8, 12) / palmLen;
      out[offset++] = dist(13, 16) / palmLen;
      out[offset++] = dist(17, 20) / palmLen;
    }
    return out;
  }

  /// Symmetric normalized GLCM Haralick texture features (24 dims):
  /// 16 gray levels, distance=2, 4 directions (0, 45, 90, 135 deg) x
  /// [contrast, dissimilarity, homogeneity, ASM, energy, correlation].
  static Float32List glcmFeatures(
    Uint8List pixels, {
    int levels = 16,
    int distance = 2,
  }) {
    const size = 64;
    if (pixels.length != size * size) {
      throw ArgumentError('Gambar GLCM harus 64x64.');
    }
    final q = Uint8List(size * size);
    for (var i = 0; i < pixels.length; i++) {
      q[i] = ((pixels[i] * levels) >> 8).clamp(0, levels - 1);
    }
    const dirs = [
      [1, 0],
      [1, -1],
      [0, 1],
      [1, 1],
    ];
    final out = Float32List(glcmFeatureCount);
    final matrix = Float64List(levels * levels);
    var offset = 0;

    for (final dir in dirs) {
      matrix.fillRange(0, matrix.length, 0.0);
      final dx = dir[0] * distance;
      final dy = dir[1] * distance;
      var total = 0.0;
      for (var y = 0; y < size; y++) {
        final ny = y + dy;
        if (ny < 0 || ny >= size) continue;
        final row = y * size;
        final nRow = ny * size;
        for (var x = 0; x < size; x++) {
          final nx = x + dx;
          if (nx < 0 || nx >= size) continue;
          final a = q[row + x];
          final b = q[nRow + nx];
          matrix[a * levels + b] += 1.0;
          matrix[b * levels + a] += 1.0;
          total += 2.0;
        }
      }
      if (total == 0.0) {
        offset += 6;
        continue;
      }
      var mu = 0.0;
      var contrast = 0.0;
      var dissimilarity = 0.0;
      var homogeneity = 0.0;
      var asm = 0.0;
      for (var i = 0; i < levels; i++) {
        var rowSum = 0.0;
        for (var j = 0; j < levels; j++) {
          final p = matrix[i * levels + j] / total;
          matrix[i * levels + j] = p;
          if (p == 0.0) continue;
          rowSum += p;
          final diff = (i - j).abs();
          contrast += diff * diff * p;
          dissimilarity += diff * p;
          homogeneity += p / (1.0 + diff * diff);
          asm += p * p;
        }
        mu += i * rowSum;
      }
      var variance = 0.0;
      for (var i = 0; i < levels; i++) {
        var rowSum = 0.0;
        for (var j = 0; j < levels; j++) {
          rowSum += matrix[i * levels + j];
        }
        final d = i - mu;
        variance += d * d * rowSum;
      }
      double correlation;
      if (variance < 1e-12) {
        correlation = 1.0;
      } else {
        var cov = 0.0;
        for (var i = 0; i < levels; i++) {
          for (var j = 0; j < levels; j++) {
            final p = matrix[i * levels + j];
            if (p != 0.0) {
              cov += (i - mu) * (j - mu) * p;
            }
          }
        }
        correlation = (cov / variance).clamp(-1.0, 1.0);
      }
      out[offset++] = contrast;
      out[offset++] = dissimilarity;
      out[offset++] = homogeneity;
      out[offset++] = asm;
      out[offset++] = math.sqrt(asm);
      out[offset++] = correlation;
    }
    return out;
  }

  ({String label, List<double> scores, bool accepted}) predictLandmarks(
    List<({double x, double y})> landmarks, {
    double imageAspectRatio = 1.0,
  }) {
    final features = extractLandmarkFeatures(
      landmarks,
      imageAspectRatio: imageAspectRatio,
    );
    final res = predict(features);
    return (label: res.label, scores: res.scores, accepted: true);
  }

  /// 52-dim MediaPipe 21-landmark geometric features (42 normalized x,y + 10 distances).
  static Float32List extractLandmarkFeatures(
    List<({double x, double y})> landmarks, {
    double imageAspectRatio = 1.0,
  }) {
    if (landmarks.length != 21) {
      throw ArgumentError.value(landmarks.length, 'landmarks.length');
    }
    final wx = landmarks[0].x;
    final wy = landmarks[0].y;
    final shiftedX = List<double>.filled(21, 0.0);
    final shiftedY = List<double>.filled(21, 0.0);
    var scale = 0.0;
    for (var i = 0; i < 21; i++) {
      // MediaPipe normalizes x by width and y by height. Use the same unit
      // on both axes before computing distances for a non-square photo.
      final dx = (landmarks[i].x - wx) * imageAspectRatio;
      final dy = landmarks[i].y - wy;
      shiftedX[i] = dx;
      shiftedY[i] = dy;
      if (i > 0) {
        final d = math.sqrt(dx * dx + dy * dy);
        if (d > scale) scale = d;
      }
    }
    if (scale < 1e-6) scale = 1.0;

    final out = Float32List(landmarkFeatureCount);
    var offset = 0;
    for (var i = 0; i < 21; i++) {
      shiftedX[i] /= scale;
      shiftedY[i] /= scale;
      out[offset++] = shiftedX[i];
      out[offset++] = shiftedY[i];
    }
    const pairs = [
      [0, 4],
      [0, 8],
      [0, 12],
      [0, 16],
      [0, 20],
      [4, 8],
      [8, 12],
      [12, 16],
      [16, 20],
      [5, 17],
    ];
    for (final p in pairs) {
      final dx = shiftedX[p[0]] - shiftedX[p[1]];
      final dy = shiftedY[p[0]] - shiftedY[p[1]];
      out[offset++] = math.sqrt(dx * dx + dy * dy);
    }
    return out;
  }

  Float32List extractFeatures(Uint8List pixels) {
    if (_featureCount == hogFeatureCount) {
      return hog(pixels);
    }
    return multimodalFeatures(pixels);
  }

  ({String label, List<double> scores, bool accepted}) predictCrops(
    List<Uint8List> crops,
  ) {
    if (crops.length != 2 && crops.length != 4 && crops.length != 5) {
      throw ArgumentError.value(crops.length, 'crops.length');
    }
    if (crops.length > 2) {
      final inverted = predict(extractFeatures(crops[1]));
      final finer = predict(extractFeatures(crops[2]));
      if (inverted.label == finer.label) {
        return (label: finer.label, scores: finer.scores, accepted: true);
      }
      final tight = predict(extractFeatures(crops.first));
      final wide = predict(extractFeatures(crops.last));
      final accepted = tight.label == wide.label;
      if (accepted && crops.length == 5 && finer.label != tight.label) {
        final direct = predict(extractFeatures(crops[3]));
        if (direct.label == finer.label) {
          return (label: finer.label, scores: finer.scores, accepted: true);
        }
      }
      return (label: tight.label, scores: tight.scores, accepted: accepted);
    }
    final tight = predict(extractFeatures(crops.first));
    final other = predict(extractFeatures(crops.last));
    return (
      label: tight.label,
      scores: tight.scores,
      accepted: tight.label == other.label,
    );
  }

  ({String label, List<double> scores}) predict(Float32List features) {
    if (features.length != _featureCount) {
      throw ArgumentError.value(features.length, 'features');
    }
    final input = _inputFlat;
    for (var j = 0; j < _featureCount; j++) {
      final s = _scale[j] == 0 ? 1.0 : _scale[j];
      input[j] = (features[j] - _mean[j]) / s;
    }
    final count = _starts.last;
    final kernels = _kernels;
    final vec4 = _vectors4;
    final in4 = _input4;
    final stride4 = _stride4;
    final gamma = _gamma;
    var base = 0;
    for (var i = 0; i < count; i++) {
      var s0 = Float32x4.zero();
      var s1 = Float32x4.zero();
      var j = 0;
      for (; j + 1 < stride4; j += 2) {
        final d0 = in4[j] - vec4[base + j];
        final d1 = in4[j + 1] - vec4[base + j + 1];
        s0 += d0 * d0;
        s1 += d1 * d1;
      }
      if (j < stride4) {
        final d = in4[j] - vec4[base + j];
        s0 += d * d;
      }
      final sum = s0 + s1;
      final distance = sum.x + sum.y + sum.z + sum.w;
      kernels[i] = math.exp(-gamma * distance);
      base += stride4;
    }

    final votes = Int32List(_labels.length);
    final margins = Float64List(_labels.length);
    var pair = 0;
    for (var i = 0; i < _labels.length; i++) {
      for (var j = i + 1; j < _labels.length; j++) {
        var margin = _intercepts[pair++];
        for (var k = _starts[i]; k < _starts[i + 1]; k++) {
          margin += _coefficients[(j - 1) * count + k] * kernels[k];
        }
        for (var k = _starts[j]; k < _starts[j + 1]; k++) {
          margin += _coefficients[i * count + k] * kernels[k];
        }
        votes[margin > 0 ? i : j]++;
        margins[i] += margin;
        margins[j] -= margin;
      }
    }
    var winner = 0;
    for (var i = 1; i < votes.length; i++) {
      if (votes[i] > votes[winner]) winner = i;
    }
    final scores = List.generate(votes.length, (i) {
      final margin = margins[i];
      return votes[i] + margin / (3 * (margin.abs() + 1));
    });
    return (label: _labels[winner], scores: scores);
  }

  /// Multimodal feature vector (1815 dims):
  /// - 1764 HOG features
  /// - 40 Uniform LBP features (2x2 spatial grid x 10 bins)
  /// - 7 log-transformed Hu Moments from Otsu foreground mask
  /// - 4 Contour geometry features (aspectRatio, solidity, extent, circularity)
  static Float32List multimodalFeatures(Uint8List pixels) {
    final hogVec = hog(pixels);
    final lbpVec = lbpGrid2x2(pixels);
    final mask = _foregroundMask64(pixels);
    final huVec = huMoments(mask);
    final geoVec = contourGeometry(mask);

    final out = Float32List(multimodalFeatureCount);
    var offset = 0;
    out.setRange(offset, offset + hogVec.length, hogVec);
    offset += hogVec.length;
    out.setRange(offset, offset + lbpVec.length, lbpVec);
    offset += lbpVec.length;
    out.setRange(offset, offset + huVec.length, huVec);
    offset += huVec.length;
    out.setRange(offset, offset + geoVec.length, geoVec);
    return out;
  }

  // skimage HOG: signed central differences, unsigned angles, and L2-Hys.
  static Float32List hog(Uint8List pixels) {
    const size = 64, cells = 8, bins = 9;
    if (pixels.length != size * size) {
      throw ArgumentError('Gambar HOG harus 64x64.');
    }
    final values = Float32List.fromList(
      pixels.map((pixel) => math.sqrt(pixel / 255)).toList(),
    );
    final histogram = Float32List(cells * cells * bins);
    for (var y = 0; y < size; y++) {
      for (var x = 0; x < size; x++) {
        final index = y * size + x;
        final dx = x == 0 || x == size - 1
            ? 0.0
            : values[index + 1] - values[index - 1];
        final dy = y == 0 || y == size - 1
            ? 0.0
            : values[index + size] - values[index - size];
        final angle = (math.atan2(dy, dx) * 180 / math.pi) % 180;
        final bin = (angle / 20).floor().clamp(0, bins - 1);
        histogram[((y ~/ 8) * cells + x ~/ 8) * bins + bin] += math.sqrt(
          dx * dx + dy * dy,
        );
      }
    }
    final features = Float32List(hogFeatureCount);
    var output = 0;
    final block = Float32List(4 * bins);
    for (var y = 0; y < cells - 1; y++) {
      for (var x = 0; x < cells - 1; x++) {
        var index = 0;
        var norm = 0.0;
        for (var dy = 0; dy < 2; dy++) {
          for (var dx = 0; dx < 2; dx++) {
            for (var bin = 0; bin < bins; bin++) {
              final value =
                  histogram[((y + dy) * cells + x + dx) * bins + bin] / 64;
              block[index++] = value;
              norm += value * value;
            }
          }
        }
        final denominator = math.sqrt(norm + 1e-10);
        norm = 0;
        for (var j = 0; j < block.length; j++) {
          final value = math.min(0.2, block[j] / denominator);
          block[j] = value;
          norm += value * value;
        }
        final clippedDenominator = math.sqrt(norm + 1e-10);
        for (final value in block) {
          features[output++] = value / clippedDenominator;
        }
      }
    }
    return features;
  }

  /// 8-neighbor uniform LBP over 2x2 quadrants of 64x64 image (4 x 10 = 40 dims).
  static Float32List lbpGrid2x2(Uint8List pixels) {
    const size = 64;
    const offsets = [
      [-1, -1],
      [0, -1],
      [1, -1],
      [1, 0],
      [1, 1],
      [0, 1],
      [-1, 1],
      [-1, 0],
    ];
    final out = Float32List(40);
    final counts = Float32List(4);
    for (var y = 1; y < size - 1; y++) {
      final qy = y < 32 ? 0 : 1;
      for (var x = 1; x < size - 1; x++) {
        final qx = x < 32 ? 0 : 1;
        final quad = qy * 2 + qx;
        final center = pixels[y * size + x];
        var code = 0;
        for (var b = 0; b < 8; b++) {
          final nx = x + offsets[b][0];
          final ny = y + offsets[b][1];
          if (pixels[ny * size + nx] >= center) {
            code |= (1 << b);
          }
        }
        // Count circular transitions
        var transitions = 0;
        var ones = 0;
        for (var b = 0; b < 8; b++) {
          final curr = (code >> b) & 1;
          final next = (code >> ((b + 1) & 7)) & 1;
          if (curr != next) transitions++;
          ones += curr;
        }
        final bin = transitions <= 2 ? ones : 9;
        out[quad * 10 + bin] += 1.0;
        counts[quad] += 1.0;
      }
    }
    for (var q = 0; q < 4; q++) {
      final c = counts[q] > 0 ? counts[q] : 1.0;
      for (var b = 0; b < 10; b++) {
        out[q * 10 + b] /= c;
      }
    }
    return out;
  }

  static Uint8List _foregroundMask64(Uint8List pixels) {
    const size = 64;
    final border = <int>[];
    for (var i = 0; i < size; i++) {
      border.add(pixels[i]);
      border.add(pixels[(size - 1) * size + i]);
      border.add(pixels[i * size]);
      border.add(pixels[i * size + size - 1]);
    }
    border.sort();
    final bg = border[border.length ~/ 2];

    final delta = Uint8List(size * size);
    final hist = List<int>.filled(256, 0);
    for (var i = 0; i < delta.length; i++) {
      final d = (pixels[i] - bg).abs().clamp(0, 255);
      delta[i] = d;
      hist[d]++;
    }
    // Otsu threshold on delta
    final total = delta.length;
    var sum = 0.0;
    for (var i = 0; i < 256; i++) {
      sum += i * hist[i];
    }
    var sumB = 0.0, wB = 0, maxVar = 0.0, threshold = 12;
    for (var t = 0; t < 256; t++) {
      wB += hist[t];
      if (wB == 0) continue;
      final wF = total - wB;
      if (wF == 0) break;
      sumB += t * hist[t];
      final mB = sumB / wB;
      final mF = (sum - sumB) / wF;
      final between = wB.toDouble() * wF.toDouble() * (mB - mF) * (mB - mF);
      if (between > maxVar) {
        maxVar = between;
        threshold = t;
      }
    }
    final th = math.max(threshold, 10);
    final mask = Uint8List(delta.length);
    for (var i = 0; i < delta.length; i++) {
      if (delta[i] >= th) mask[i] = 1;
    }
    return mask;
  }

  static Float32List huMoments(Uint8List mask) {
    const size = 64;
    var m00 = 0.0, m10 = 0.0, m01 = 0.0;
    for (var y = 0; y < size; y++) {
      for (var x = 0; x < size; x++) {
        if (mask[y * size + x] != 0) {
          m00 += 1.0;
          m10 += x;
          m01 += y;
        }
      }
    }
    if (m00 < 1.0) return Float32List(7);
    final xBar = m10 / m00;
    final yBar = m01 / m00;

    var mu20 = 0.0, mu02 = 0.0, mu11 = 0.0;
    var mu30 = 0.0, mu03 = 0.0, mu21 = 0.0, mu12 = 0.0;
    for (var y = 0; y < size; y++) {
      final dy = y - yBar;
      for (var x = 0; x < size; x++) {
        if (mask[y * size + x] == 0) continue;
        final dx = x - xBar;
        final dx2 = dx * dx;
        final dy2 = dy * dy;
        mu20 += dx2;
        mu02 += dy2;
        mu11 += dx * dy;
        mu30 += dx2 * dx;
        mu03 += dy2 * dy;
        mu21 += dx2 * dy;
        mu12 += dx * dy2;
      }
    }

    final n2 = m00 * m00;
    final n25 = math.pow(m00, 2.5);
    final nu20 = mu20 / n2;
    final nu02 = mu02 / n2;
    final nu11 = mu11 / n2;
    final nu30 = mu30 / n25;
    final nu03 = mu03 / n25;
    final nu21 = mu21 / n25;
    final nu12 = mu12 / n25;

    final h1 = nu20 + nu02;
    final h2 = (nu20 - nu02) * (nu20 - nu02) + 4 * nu11 * nu11;
    final h3 =
        (nu30 - 3 * nu12) * (nu30 - 3 * nu12) +
        (3 * nu21 - nu03) * (3 * nu21 - nu03);
    final h4 =
        (nu30 + nu12) * (nu30 + nu12) + (nu21 + nu03) * (nu21 + nu03);
    final h5 =
        (nu30 - 3 * nu12) *
            (nu30 + nu12) *
            ((nu30 + nu12) * (nu30 + nu12) -
                3 * (nu21 + nu03) * (nu21 + nu03)) +
        (3 * nu21 - nu03) *
            (nu21 + nu03) *
            (3 * (nu30 + nu12) * (nu30 + nu12) -
                (nu21 + nu03) * (nu21 + nu03));
    final h6 =
        (nu20 - nu02) *
            ((nu30 + nu12) * (nu30 + nu12) -
                (nu21 + nu03) * (nu21 + nu03)) +
        4 * nu11 * (nu30 + nu12) * (nu21 + nu03);
    final h7 =
        (3 * nu21 - nu03) *
            (nu30 + nu12) *
            ((nu30 + nu12) * (nu30 + nu12) -
                3 * (nu21 + nu03) * (nu21 + nu03)) -
        (nu30 - 3 * nu12) *
            (nu21 + nu03) *
            (3 * (nu30 + nu12) * (nu30 + nu12) -
                (nu21 + nu03) * (nu21 + nu03));

    final raw = [h1, h2, h3, h4, h5, h6, h7];
    final out = Float32List(7);
    for (var i = 0; i < 7; i++) {
      final v = raw[i];
      if (v == 0.0) {
        out[i] = 0.0;
      } else {
        out[i] = (v < 0 ? 1.0 : -1.0) *
            (math.log(v.abs() + 1e-12) / math.ln10);
      }
    }
    return out;
  }

  /// Contour geometry (4 dims): aspectRatio, solidity, extent, circularity.
  static Float32List contourGeometry(Uint8List mask) {
    const size = 64;
    var area = 0;
    var minX = size, maxX = -1, minY = size, maxY = -1;
    var perimeter = 0;
    final pts = <math.Point<int>>[];

    for (var y = 0; y < size; y++) {
      for (var x = 0; x < size; x++) {
        if (mask[y * size + x] == 0) continue;
        area++;
        if (x < minX) minX = x;
        if (x > maxX) maxX = x;
        if (y < minY) minY = y;
        if (y > maxY) maxY = y;
        final isEdge = x == 0 ||
            x == size - 1 ||
            y == 0 ||
            y == size - 1 ||
            mask[y * size + x - 1] == 0 ||
            mask[y * size + x + 1] == 0 ||
            mask[(y - 1) * size + x] == 0 ||
            mask[(y + 1) * size + x] == 0;
        if (isEdge) {
          perimeter++;
          pts.add(math.Point(x, y));
        }
      }
    }
    if (area == 0 || pts.length < 3) return Float32List(4);

    final bw = (maxX - minX + 1).toDouble();
    final bh = (maxY - minY + 1).toDouble();
    final aspectRatio = bw / bh;
    final extent = area / (bw * bh);
    final circularity = perimeter > 0
        ? (4.0 * math.pi * area) / (perimeter * perimeter)
        : 0.0;

    // Convex hull via Andrew's monotone chain
    pts.sort((a, b) => a.x != b.x ? a.x.compareTo(b.x) : a.y.compareTo(b.y));
    int cross(math.Point<int> o, math.Point<int> a, math.Point<int> b) =>
        (a.x - o.x) * (b.y - o.y) - (a.y - o.y) * (b.x - o.x);

    final lower = <math.Point<int>>[];
    for (final p in pts) {
      while (lower.length >= 2 &&
          cross(lower[lower.length - 2], lower.last, p) <= 0) {
        lower.removeLast();
      }
      lower.add(p);
    }
    final upper = <math.Point<int>>[];
    for (var i = pts.length - 1; i >= 0; i--) {
      final p = pts[i];
      while (upper.length >= 2 &&
          cross(upper[upper.length - 2], upper.last, p) <= 0) {
        upper.removeLast();
      }
      upper.add(p);
    }
    lower.removeLast();
    upper.removeLast();
    final hull = [...lower, ...upper];
    var hullArea = 0.0;
    for (var i = 0; i < hull.length; i++) {
      final p1 = hull[i];
      final p2 = hull[(i + 1) % hull.length];
      hullArea += p1.x * p2.y - p2.x * p1.y;
    }
    hullArea = hullArea.abs() * 0.5;
    final solidity = hullArea > 0 ? math.min(1.0, area / hullArea) : 1.0;

    return Float32List.fromList([
      aspectRatio,
      solidity,
      extent,
      circularity,
    ]);
  }
}
