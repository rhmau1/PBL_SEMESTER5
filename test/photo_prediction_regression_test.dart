import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:sign_language/models/sign_prediction.dart';
import 'package:sign_language/services/sign_classifier.dart';
import 'package:sign_language/services/still_image_hand_detector.dart';
import 'package:sign_language/services/svm_hog_model.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('upload contrast clips only outside the selected percentile range', () {
    final crop = Uint8List.fromList([
      0,
      ...List.filled(8, 40),
      80,
      ...List.filled(10, 120),
      255,
    ]);
    final stretched = SvmHogModel.stretchUploadContrast(crop);
    expect(stretched[1], 0);
    expect(stretched[9], 128);
    expect(stretched[10], 255);
    expect(crop[1], 40);
    final flat = Uint8List.fromList([40, 45, 50]);
    expect(SvmHogModel.stretchUploadContrast(flat), same(flat));
  });

  test('accepts confidence at the 50 percent boundary without a vote', () {
    expect(
      const SignPrediction(label: 'A', confidence: 0.50, scores: []).accepted,
      isTrue,
    );
    expect(
      const SignPrediction(label: 'A', confidence: 0.499, scores: []).accepted,
      isFalse,
    );
    expect(
      const SignPrediction(
        label: 'A',
        confidence: null,
        scores: [],
        agreement: false,
      ).accepted,
      isFalse,
    );
  });

  test(
    'landmark distances use the same scale in portrait and square photos',
    () {
      final square = List.generate(21, (i) => (x: i / 80, y: i / 80));
      final portrait = square.map((p) => (x: p.x * 2, y: p.y)).toList();
      final reference = SvmHogModel.extractLandmarkFeatures(square);
      final corrected = SvmHogModel.extractLandmarkFeatures(
        portrait,
        imageAspectRatio: 0.5,
      );
      expect(corrected, hasLength(52));
      expect(corrected, orderedEquals(reference));
      expect(
        SvmHogModel.extractLandmarkFeatures(portrait),
        isNot(orderedEquals(reference)),
      );
    },
  );

  test(
    'upload keeps the specific multiple-hand error from MediaPipe',
    () async {
      final dir = await Directory.systemTemp.createTemp('latih_isyarat_photo_');
      final file = File('${dir.path}/sample.png');
      await file.writeAsBytes(img.encodePng(img.Image(width: 24, height: 32)));
      addTearDown(() async {
        await file.delete();
        await dir.delete();
      });
      const channel = MethodChannel('latih_isyarat/image_hand_landmarker');
      final messenger =
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(channel, (_) async => [[], []]);
      addTearDown(() => messenger.setMockMethodCallHandler(channel, null));

      await expectLater(
        SignClassifier.instance.classifyUploadFile(file.path),
        throwsA(
          isA<HandImageException>().having(
            (error) => error.message,
            'message',
            'Gunakan satu tangan dalam setiap gambar.',
          ),
        ),
      );
    },
  );
}
