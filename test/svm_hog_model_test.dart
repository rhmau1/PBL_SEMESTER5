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

  test('Hybrid SVM-HOG model extracts 1867 features and scores reference crops', () {
    final model = SvmHogModel(
      File('assets/models/svm_hog.bin.gz').readAsBytesSync(),
    );
    expect(model.featureCount, SvmHogModel.hybridFeatureCount);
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
      final features = SvmHogModel.extractHybridFeatures(
        _pixels(row),
        landmarks,
      );
      expect(features, hasLength(SvmHogModel.hybridFeatureCount));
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

  test(
    'predictCropsWithLandmarks checks crop agreement and upload score gap',
    () {
      final model = SvmHogModel(
        File('assets/models/svm_hog.bin.gz').readAsBytesSync(),
      );
      final landmarks = _sampleLandmarks();

      final first = _pixels(cases.first);
      final firstLabel = model
          .predict(SvmHogModel.extractHybridFeatures(first, landmarks))
          .label;
      Uint8List? different;
      for (final row in cases.skip(1)) {
        final candidate = _pixels(row);
        final candidateLabel = model
            .predict(SvmHogModel.extractHybridFeatures(candidate, landmarks))
            .label;
        if (candidateLabel != firstLabel) {
          different = candidate;
          break;
        }
      }
      expect(different, isNotNull);

      final agreed = model.predictCropsWithLandmarks([first, first], landmarks);
      expect(agreed.label, firstLabel);
      expect(agreed.accepted, isTrue);

      final disagreed = model.predictCropsWithLandmarks(
        [first, different!],
        landmarks,
      );
      expect(disagreed.label, firstLabel);
      expect(disagreed.accepted, isFalse);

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
}
