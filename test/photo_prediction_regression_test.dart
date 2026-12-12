import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:sign_language/models/sign_prediction.dart';
import 'package:sign_language/screens/camera_screen.dart';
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

  test(
    'remapSensorLandmarks maps raw sensor coordinates for 0, 90, 180, 270',
    () {
      const raw = [(x: 0.25, y: 0.8)];

      final r0 = remapSensorLandmarks(raw, 0);
      expect(r0.single.x, closeTo(0.25, 1e-9));
      expect(r0.single.y, closeTo(0.8, 1e-9));

      final r90 = remapSensorLandmarks(raw, 90);
      expect(r90.single.x, closeTo(0.2, 1e-9));
      expect(r90.single.y, closeTo(0.25, 1e-9));

      final r180 = remapSensorLandmarks(raw, 180);
      expect(r180.single.x, closeTo(0.75, 1e-9));
      expect(r180.single.y, closeTo(0.2, 1e-9));

      final r270 = remapSensorLandmarks(raw, 270);
      expect(r270.single.x, closeTo(0.8, 1e-9));
      expect(r270.single.y, closeTo(0.75, 1e-9));
    },
  );

  test(
    'StillImageHandDetector unmaps padded and center-cropped landmarks accurately',
    () {
      // 100x80 image padded by padX=20, padY=16 -> 140x112; center (0.5, 0.5) maps back to (0.5, 0.5).
      final padCenter = StillImageHandDetector.mapPaddedLandmarkToOriginal(
        0.5,
        0.5,
        width: 100,
        height: 80,
        padX: 20,
        padY: 16,
      );
      expect(padCenter.dx, closeTo(0.5, 1e-9));
      expect(padCenter.dy, closeTo(0.5, 1e-9));

      // Border of original image inside padded image: x=20/140 -> 0.0, y=96/112 -> 1.0.
      final padCorner = StillImageHandDetector.mapPaddedLandmarkToOriginal(
        20 / 140,
        96 / 112,
        width: 100,
        height: 80,
        padX: 20,
        padY: 16,
      );
      expect(padCorner.dx, closeTo(0.0, 1e-9));
      expect(padCorner.dy, closeTo(1.0, 1e-9));

      // Center crop (60x48 at left=20, top=16 of 100x80): normalized (0.0, 1.0) -> (0.2, 0.8).
      final cropCorner = StillImageHandDetector.mapCenterCropLandmarkToOriginal(
        0.0,
        1.0,
        width: 100,
        height: 80,
        cropLeft: 20,
        cropTop: 16,
        cropWidth: 60,
        cropHeight: 48,
      );
      expect(cropCorner.dx, closeTo(0.2, 1e-9));
      expect(cropCorner.dy, closeTo(0.8, 1e-9));
    },
  );

  test(
    'StillImageHandDetector retries border-padded and center-cropped passes when direct detect is empty',
    () async {
      const channel = MethodChannel('latih_isyarat/image_hand_landmarker');
      final messenger =
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      addTearDown(() => messenger.setMockMethodCallHandler(channel, null));

      final fakeHand = List.generate(21, (_) => <double>[0.5, 0.5]);
      final sample = img.Image(width: 400, height: 400, numChannels: 3);

      // Case A: pass 1 returns empty, pass 2 (border-padded) succeeds.
      var calls = 0;
      messenger.setMockMethodCallHandler(channel, (_) async {
        calls++;
        if (calls == 1) return <dynamic>[];
        return <dynamic>[fakeHand];
      });
      final paddedDetected = await const StillImageHandDetector().detect(sample);
      expect(calls, 2);
      expect(paddedDetected, hasLength(21));
      expect(paddedDetected.first.dx, closeTo(0.5, 1e-6));
      expect(paddedDetected.first.dy, closeTo(0.5, 1e-6));

      // Case B: pass 1 & 2 empty, pass 3 (80% center crop) succeeds at (0.0, 1.0) -> (0.1, 0.9).
      calls = 0;
      final cornerHand = List.generate(21, (_) => <double>[0.0, 1.0]);
      messenger.setMockMethodCallHandler(channel, (_) async {
        calls++;
        if (calls <= 2) return <dynamic>[];
        return <dynamic>[cornerHand];
      });
      final crop80Detected = await const StillImageHandDetector().detect(sample);
      expect(calls, 3);
      expect(crop80Detected, hasLength(21));
      expect(crop80Detected.first.dx, closeTo(0.1, 1e-6));
      expect(crop80Detected.first.dy, closeTo(0.9, 1e-6));

      // Case C: pass 1, 2, 3 empty, pass 4 (60% center crop) succeeds at (0.0, 1.0) -> (0.2, 0.8).
      calls = 0;
      messenger.setMockMethodCallHandler(channel, (_) async {
        calls++;
        if (calls <= 3) return <dynamic>[];
        return <dynamic>[cornerHand];
      });
      final crop60Detected = await const StillImageHandDetector().detect(sample);
      expect(calls, 4);
      expect(crop60Detected, hasLength(21));
      expect(crop60Detected.first.dx, closeTo(0.2, 1e-6));
      expect(crop60Detected.first.dy, closeTo(0.8, 1e-6));

      // Case D: tiny <384px images (e.g. 200x200 guide photos) are upscaled to 384px for MediaPipe.
      img.Image? sentToChannel;
      messenger.setMockMethodCallHandler(channel, (call) async {
        final args = call.arguments as Map<dynamic, dynamic>;
        sentToChannel = img.decodeJpg(args['bytes'] as Uint8List);
        return <dynamic>[fakeHand];
      });
      final tiny = img.Image(width: 200, height: 200, numChannels: 3);
      await const StillImageHandDetector().detect(tiny);
      expect(sentToChannel, isNotNull);
      expect(sentToChannel!.width, 384);
      expect(sentToChannel!.height, 384);
    },
  );
}
