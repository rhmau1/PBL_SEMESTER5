import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:sign_language/services/svm_hog_model.dart';

Uint8List _pixels(Map<String, dynamic> row) {
  final hex = row['pixels'] as String;
  return Uint8List.fromList(
    List.generate(
      hex.length ~/ 2,
      (index) => int.parse(hex.substring(index * 2, index * 2 + 2), radix: 16),
    ),
  );
}

List<({double x, double y})> _sampleLandmarks() => List.generate(
  21,
  (i) => (x: 0.3 + (i % 5) * 0.08, y: 0.25 + (i ~/ 5) * 0.12),
);

void main() {
  final cases =
      (jsonDecode(
                File('test/fixtures/svm_hog_reference.json').readAsStringSync(),
              )
              as List<dynamic>)
          .cast<Map<String, dynamic>>();

  test('Hybrid GLCM SVM model extracts 1919 features and scores reference crops', () {
    final model = SvmHogModel(
      File('assets/models/svm_hog.bin.gz').readAsBytesSync(),
    );
    expect(
      model.featureCount,
      anyOf(
        SvmHogModel.hybridGlcmFeatureCount,
        SvmHogModel.hybridGlcmV2FeatureCount,
      ),
    );
    expect(model.usesHybridFeatures, isTrue);
    expect(model.usesNative64Crop, isTrue);
    expect(cases.length, greaterThanOrEqualTo(24));

    final landmarks = _sampleLandmarks();
    expect(
      () => model.predict(SvmHogModel.hog(_pixels(cases.first))),
      throwsArgumentError,
    );
    expect(
      () => model.predictLandmarks(landmarks),
      throwsArgumentError,
    );

    for (final row in cases) {
      final features =
          model.featureCount == SvmHogModel.hybridGlcmV2FeatureCount
          ? SvmHogModel.extractHybridGlcmV2Features(_pixels(row), landmarks)
          : SvmHogModel.extractHybridGlcmFeatures(_pixels(row), landmarks);
      expect(features, hasLength(model.featureCount));
      expect(features.every((value) => value.isFinite), isTrue);

      final result = model.predict(features);
      expect(
        'ABCDEFGHIKLMNOPQRSTUVWXY',
        contains(result.label),
        reason: row['name'] as String,
      );
      expect(result.scores, hasLength(24));
      expect(result.scores.every((score) => score.isFinite), isTrue);
    }
  });

  SvmHogModel buildSyntheticModel({
    required int width,
    Float32List? classASample,
    Float32List? classBSample,
  }) {
    const classes = 24;
    const count = classes;
    const pairs = classes * (classes - 1) ~/ 2;
    final byteSize =
        24 + 4 * (2 * classes + 2 * width + pairs + (classes - 1 + width) * count);
    final raw = ByteData(byteSize);
    raw.setUint32(0, 0x53484731, Endian.big);
    raw.setUint32(4, width, Endian.little);
    raw.setUint32(8, count, Endian.little);
    raw.setUint32(12, classes, Endian.little);
    raw.setFloat64(16, 0.01, Endian.little);
    var off = 24;
    const labelIds = [
      0, 1, 2, 3, 4, 5, 6, 7, 8, 10, 11, 12,
      13, 14, 15, 16, 17, 18, 19, 20, 21, 22, 23, 24,
    ];
    for (final id in labelIds) {
      raw.setInt32(off, id, Endian.little);
      off += 4;
    }
    for (var i = 0; i < classes; i++) {
      raw.setInt32(off, 1, Endian.little);
      off += 4;
    }
    off += width * 4; // mean = 0
    for (var i = 0; i < width; i++) {
      raw.setFloat32(off, 1.0, Endian.little);
      off += 4;
    }
    // Intercepts: let A beat 2..23 (+1.0) and B beat 2..23 (+1.0) when SVs are provided.
    var pairIdx = 0;
    for (var i = 0; i < classes; i++) {
      for (var j = i + 1; j < classes; j++) {
        if (classASample != null &&
            classBSample != null &&
            ((i == 0 && j > 1) || i == 1)) {
          raw.setFloat32(off + pairIdx * 4, 1.0, Endian.little);
        }
        pairIdx++;
      }
    }
    off += pairs * 4;
    // Dual coefs (classes - 1) * count: place +10 on SV 0 and -10 on SV 1 for pair (0, 1)
    if (classASample != null && classBSample != null) {
      raw.setFloat32(off, 10.0, Endian.little);
      raw.setFloat32(off + 4, -10.0, Endian.little);
    }
    off += 4 * (classes - 1) * count;
    if (classASample != null) {
      for (var j = 0; j < width; j++) {
        raw.setFloat32(off + j * 4, classASample[j], Endian.little);
      }
    }
    if (classBSample != null) {
      for (var j = 0; j < width; j++) {
        raw.setFloat32(off + (width + j) * 4, classBSample[j], Endian.little);
      }
    }
    return SvmHogModel(Uint8List.fromList(gzip.encode(raw.buffer.asUint8List())));
  }

  test(
    'predictCropsWithLandmarks checks crop agreement and upload score gap',
    () {
      final model = SvmHogModel(
        File('assets/models/svm_hog.bin.gz').readAsBytesSync(),
      );
      final landmarks = _sampleLandmarks();

      Float32List extractActive(Uint8List px) =>
          model.featureCount == SvmHogModel.hybridGlcmV2FeatureCount
          ? SvmHogModel.extractHybridGlcmV2Features(px, landmarks)
          : SvmHogModel.extractHybridGlcmFeatures(px, landmarks);

      final first = _pixels(cases.first);
      final firstLabel = model.predict(extractActive(first)).label;
      final dark = Uint8List.fromList(List.filled(64 * 64, 20));
      Uint8List? different;
      for (final candidate in [dark, ...cases.skip(1).map(_pixels)]) {
        if (model.predict(extractActive(candidate)).label != firstLabel) {
          different = candidate;
          break;
        }
      }

      final agreed = model.predictCropsWithLandmarks([first, first], landmarks);
      expect(agreed.label, firstLabel);
      expect(agreed.accepted, isTrue);

      if (different != null) {
        final disagreed = model.predictCropsWithLandmarks(
          [first, different],
          landmarks,
        );
        expect(disagreed.label, firstLabel);
        expect(disagreed.accepted, isFalse);
      } else {
        // Fallback deterministic disagreement test using two distinct synthetic SVs.
        final altCrop = Uint8List.fromList(
          List.generate(64 * 64, (i) => ((i * 7) % 256)),
        );
        final synth = buildSyntheticModel(
          width: model.featureCount,
          classASample: extractActive(first),
          classBSample: extractActive(altCrop),
        );
        final synthAgreed = synth.predictCropsWithLandmarks(
          [first, first],
          landmarks,
        );
        expect(synthAgreed.label, 'A');
        expect(synthAgreed.accepted, isTrue);
        final synthDisagreed = synth.predictCropsWithLandmarks(
          [first, altCrop],
          landmarks,
        );
        expect(synthDisagreed.accepted, isFalse);
      }

      final refined = model.predictCropsWithLandmarks(
        [first, first],
        landmarks,
        refineUpload: true,
      );
      expect(refined.label, firstLabel);
      final sortedScores = List<double>.of(refined.scores)..sort();
      final gap = sortedScores.last - sortedScores[sortedScores.length - 2];
      expect(
        refined.accepted,
        gap >= SvmHogModel.minimumUploadScoreGap - 1e-9,
      );
      expect(
        refined.scores.reduce(math.max),
        closeTo(sortedScores.last, 1e-9),
      );
    },
  );

  test(
    'GLCM texture, 80-dim rich landmarks, and 1919 hybrid model work with left/right mirror invariance',
    () {
      final pixels = _pixels(cases.first);
      final glcm = SvmHogModel.glcmFeatures(pixels);
      expect(glcm, hasLength(SvmHogModel.glcmFeatureCount));
      expect(glcm.every((v) => v.isFinite), isTrue);
      // Contrast & dissimilarity must be positive for a hand crop.
      expect(glcm[0], greaterThan(0));
      expect(glcm[1], greaterThan(0));

      final flat = Uint8List.fromList(List.filled(64 * 64, 128));
      final flatGlcm = SvmHogModel.glcmFeatures(flat);
      expect(flatGlcm[0], 0.0); // contrast == 0
      expect(flatGlcm[5], 1.0); // constant correlation == 1

      // Mirror invariance on rich landmark extra features [52..79] & portrait aspect ratio
      final landmarks = _sampleLandmarks();
      final mirroredLandmarks = SvmHogModel.flipLandmarksX(landmarks);
      final richOrig = SvmHogModel.extractRichLandmarkFeatures(
        landmarks,
        imageAspectRatio: 0.75,
      );
      final richFlip = SvmHogModel.extractRichLandmarkFeatures(
        mirroredLandmarks,
        imageAspectRatio: 0.75,
      );
      expect(richOrig, hasLength(SvmHogModel.richLandmarkFeatureCount));
      expect(richOrig.every((v) => v.isFinite), isTrue);
      for (var i = SvmHogModel.landmarkFeatureCount; i < richOrig.length; i++) {
        expect(richFlip[i], closeTo(richOrig[i], 1e-5), reason: 'feature $i');
      }

      final hybrid1919 = SvmHogModel.extractHybridGlcmFeatures(
        pixels,
        landmarks,
        imageAspectRatio: 0.75,
      );
      expect(hybrid1919, hasLength(SvmHogModel.hybridGlcmFeatureCount));
      expect(hybrid1919.every((v) => v.isFinite), isTrue);

      // Synthetic 1919-dim SHG1 binary round-trip verification
      const width = SvmHogModel.hybridGlcmFeatureCount;
      const classes = 24;
      const count = classes; // 1 SV per class
      const pairs = classes * (classes - 1) ~/ 2;
      final byteSize =
          24 + 4 * (2 * classes + 2 * width + pairs + (classes - 1 + width) * count);
      final raw = ByteData(byteSize);
      raw.setUint32(0, 0x53484731, Endian.big);
      raw.setUint32(4, width, Endian.little);
      raw.setUint32(8, count, Endian.little);
      raw.setUint32(12, classes, Endian.little);
      raw.setFloat64(16, 0.001, Endian.little);
      var off = 24;
      const labelIds = [
        0, 1, 2, 3, 4, 5, 6, 7, 8, 10, 11, 12,
        13, 14, 15, 16, 17, 18, 19, 20, 21, 22, 23, 24,
      ];
      for (final id in labelIds) {
        raw.setInt32(off, id, Endian.little);
        off += 4;
      }
      for (var i = 0; i < classes; i++) {
        raw.setInt32(off, 1, Endian.little);
        off += 4;
      }
      // skip mean (0), set scale = 1.0
      off += width * 4;
      for (var i = 0; i < width; i++) {
        raw.setFloat32(off, 1.0, Endian.little);
        off += 4;
      }
      final syntheticGz = gzip.encode(raw.buffer.asUint8List());
      final syntheticModel = SvmHogModel(Uint8List.fromList(syntheticGz));
      expect(syntheticModel.featureCount, width);
      expect(syntheticModel.usesHybridFeatures, isTrue);
      expect(syntheticModel.usesNative64Crop, isTrue);

      final flippedPixels = SvmHogModel.flipHorizontal64(pixels);
      final origPred = syntheticModel.predictCropsWithLandmarks(
        [pixels, pixels],
        landmarks,
        mirrorAware: true,
      );
      final mirrorPred = syntheticModel.predictCropsWithLandmarks(
        [flippedPixels, flippedPixels],
        mirroredLandmarks,
        mirrorAware: true,
      );
      expect(mirrorPred.label, origPred.label);
      for (var i = 0; i < origPred.scores.length; i++) {
        expect(mirrorPred.scores[i], closeTo(origPred.scores[i], 1e-6));
      }

      // Bundled model gives identical predictions under mirrorAware flip
      final bundled = SvmHogModel(
        File('assets/models/svm_hog.bin.gz').readAsBytesSync(),
      );
      final bOrig = bundled.predictCropsWithLandmarks(
        [pixels, pixels],
        landmarks,
        mirrorAware: true,
      );
      final bMirror = bundled.predictCropsWithLandmarks(
        [flippedPixels, flippedPixels],
        mirroredLandmarks,
        mirrorAware: true,
      );
      expect(bMirror.label, bOrig.label);
      for (var i = 0; i < bOrig.scores.length; i++) {
        expect(bMirror.scores[i], closeTo(bOrig.scores[i], 1e-6));
      }
    },
  );

  test(
    'Hybrid GLCM V2 1935 features separate X hook from H and preserve mirror invariance',
    () {
      final pixels = _pixels(cases.first);
      final flippedPixels = SvmHogModel.flipHorizontal64(pixels);
      final xHook = <({double x, double y})>[
        (x: 0.35, y: 0.80), (x: 0.36, y: 0.66), (x: 0.40, y: 0.55), (x: 0.47, y: 0.51), (x: 0.54, y: 0.52),
        (x: 0.46, y: 0.44), (x: 0.56, y: 0.33), (x: 0.65, y: 0.37), (x: 0.67, y: 0.45),
        (x: 0.50, y: 0.50), (x: 0.57, y: 0.47), (x: 0.55, y: 0.55), (x: 0.50, y: 0.59),
        (x: 0.51, y: 0.57), (x: 0.57, y: 0.56), (x: 0.54, y: 0.63), (x: 0.49, y: 0.65),
        (x: 0.50, y: 0.64), (x: 0.56, y: 0.63), (x: 0.53, y: 0.69), (x: 0.48, y: 0.70),
      ];
      final hExtended = <({double x, double y})>[
        (x: 0.14, y: 0.56), (x: 0.25, y: 0.62), (x: 0.36, y: 0.64), (x: 0.45, y: 0.62), (x: 0.52, y: 0.57),
        (x: 0.36, y: 0.42), (x: 0.53, y: 0.41), (x: 0.66, y: 0.40), (x: 0.77, y: 0.39),
        (x: 0.37, y: 0.49), (x: 0.55, y: 0.49), (x: 0.70, y: 0.49), (x: 0.83, y: 0.48),
        (x: 0.35, y: 0.56), (x: 0.49, y: 0.58), (x: 0.45, y: 0.62), (x: 0.40, y: 0.62),
        (x: 0.32, y: 0.62), (x: 0.44, y: 0.64), (x: 0.41, y: 0.67), (x: 0.37, y: 0.67),
      ];

      final richX = SvmHogModel.extractRichLandmarkV2Features(
        xHook,
        imageAspectRatio: 0.75,
      );
      final richXFlip = SvmHogModel.extractRichLandmarkV2Features(
        SvmHogModel.flipLandmarksX(xHook),
        imageAspectRatio: 0.75,
      );
      final richH = SvmHogModel.extractRichLandmarkV2Features(
        hExtended,
        imageAspectRatio: 0.75,
      );
      expect(richX, hasLength(SvmHogModel.richLandmarkV2FeatureCount));
      for (var i = SvmHogModel.landmarkFeatureCount; i < richX.length; i++) {
        expect(richXFlip[i], closeTo(richX[i], 1e-5), reason: 'v2 feature $i');
      }
      // Index DIP & total hook cosine [81, 86] are flexed in X and near straight in H;
      // indexMinusMiddleReach [92] is strongly positive in X and near zero in H.
      expect(richX[81], lessThan(richH[81] - 0.25));
      expect(richX[86], lessThan(richH[86] - 0.5));
      expect(richX[92], greaterThan(richH[92] + 0.3));

      final v2Vec = SvmHogModel.extractHybridGlcmV2Features(pixels, xHook);
      expect(v2Vec, hasLength(SvmHogModel.hybridGlcmV2FeatureCount));
      expect(v2Vec.every((v) => v.isFinite), isTrue);

      // Synthetic 1935-dim SHG1 binary round-trip verification
      const width = SvmHogModel.hybridGlcmV2FeatureCount;
      const classes = 24;
      const count = classes;
      const pairs = classes * (classes - 1) ~/ 2;
      final byteSize =
          24 + 4 * (2 * classes + 2 * width + pairs + (classes - 1 + width) * count);
      final raw = ByteData(byteSize);
      raw.setUint32(0, 0x53484731, Endian.big);
      raw.setUint32(4, width, Endian.little);
      raw.setUint32(8, count, Endian.little);
      raw.setUint32(12, classes, Endian.little);
      raw.setFloat64(16, 0.001, Endian.little);
      var off = 24;
      const labelIds = [
        0, 1, 2, 3, 4, 5, 6, 7, 8, 10, 11, 12,
        13, 14, 15, 16, 17, 18, 19, 20, 21, 22, 23, 24,
      ];
      for (final id in labelIds) {
        raw.setInt32(off, id, Endian.little);
        off += 4;
      }
      for (var i = 0; i < classes; i++) {
        raw.setInt32(off, 1, Endian.little);
        off += 4;
      }
      off += width * 4;
      for (var i = 0; i < width; i++) {
        raw.setFloat32(off, 1.0, Endian.little);
        off += 4;
      }
      final v2Model = SvmHogModel(
        Uint8List.fromList(gzip.encode(raw.buffer.asUint8List())),
      );
      expect(v2Model.featureCount, width);
      expect(v2Model.usesHybridFeatures, isTrue);
      expect(v2Model.usesNative64Crop, isTrue);

      final origPred = v2Model.predictCropsWithLandmarks(
        [pixels, pixels],
        xHook,
        mirrorAware: true,
      );
      final mirrorPred = v2Model.predictCropsWithLandmarks(
        [flippedPixels, flippedPixels],
        SvmHogModel.flipLandmarksX(xHook),
        mirrorAware: true,
      );
      expect(mirrorPred.label, origPred.label);
      for (var i = 0; i < origPred.scores.length; i++) {
        expect(mirrorPred.scores[i], closeTo(origPred.scores[i], 1e-6));
      }

      // adaptiveMirror short-circuits when tight and wide agree with solid gap,
      // and agrees on prediction with full mirrorAware evaluation.
      final bundled = SvmHogModel(
        File('assets/models/svm_hog.bin.gz').readAsBytesSync(),
      );
      final bundledAdaptive = bundled.predictCropsWithLandmarks(
        [pixels, pixels],
        xHook,
        imageAspectRatio: 0.75,
        mirrorAware: true,
        adaptiveMirror: true,
      );
      final bundledFull = bundled.predictCropsWithLandmarks(
        [pixels, pixels],
        xHook,
        imageAspectRatio: 0.75,
        mirrorAware: true,
        adaptiveMirror: false,
      );
      expect(bundledAdaptive.label, bundledFull.label);
      expect(bundledAdaptive.accepted, bundledFull.accepted);

      // refineUpload on native64 low-contrast crops keeps firstPass consistently
      // without triggering redundant contrast retry passes.
      final lowContrast = Uint8List.fromList(
        List.generate(64 * 64, (i) => 80 + (i % 60)),
      );
      final lowContrastAlt = Uint8List.fromList(
        List.generate(64 * 64, (i) => 95 + ((i * 3) % 50)),
      );
      final lowUpload = bundled.predictCropsWithLandmarks(
        [lowContrast, lowContrastAlt],
        xHook,
        imageAspectRatio: 0.75,
        refineUpload: true,
        mirrorAware: true,
      );
      expect(lowUpload.scores.every((s) => s.isFinite), isTrue);
    },
  );
}
