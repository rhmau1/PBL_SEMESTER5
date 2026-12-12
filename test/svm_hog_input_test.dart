import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:sign_language/services/sign_classifier.dart';
import 'package:sign_language/services/svm_hog_classifier.dart';
import 'package:sign_language/services/svm_hog_input.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('rotates a stride-padded luma frame', () {
    final input = Uint8List.fromList([1, 2, 99, 3, 4, 99, 5, 6, 99]);
    final image = SvmHogInput.fromLuma(input, 2, 3, 3, 1, 90)!;
    expect([image.width, image.height], [3, 2]);
    expect(image.getBytes(), [5, 3, 1, 6, 4, 2]);
    expect(SvmHogInput.fromLuma(input, 3, 5, 3, 1, 90), isNull);
  });

  test('two square crops retain an off-center foreground', () {
    final image = img.Image(width: 150, height: 120, numChannels: 1);
    img.fill(image, color: img.ColorUint8.rgb(230, 230, 230));
    img.fillRect(
      image,
      x1: 15,
      y1: 20,
      x2: 36,
      y2: 94,
      color: img.ColorUint8.rgb(70, 70, 70),
    );
    final result = SvmHogInput.prepareHandCrops(image).crops;
    expect(result, hasLength(2));
    for (final crop in result) {
      expect(crop, hasLength(64 * 64));
      expect(crop[32 * 64 + 32], 70);
      expect(crop[0], 230);
    }
  });

  test('how tightly the photo is framed changes foreground size', () {
    final image = img.Image(width: 160, height: 160, numChannels: 1);
    img.fill(image, color: img.ColorUint8.rgb(230, 230, 230));
    img.fillRect(
      image,
      x1: 24,
      y1: 42,
      x2: 90,
      y2: 108,
      color: img.ColorUint8.rgb(70, 70, 70),
    );
    final tight = SvmHogInput.prepareHandCrops(image);
    final wide = SvmHogInput.prepareHandCrops(image, tightFraming: false);
    expect(tight.rejection, isNull);
    expect(wide.rejection, isNull);
    for (var i = 0; i < 2; i++) {
      expect(
        tight.crops[i].where((pixel) => pixel < 150).length,
        greaterThan(wide.crops[i].where((pixel) => pixel < 150).length),
      );
    }
  });

  test('foreground failure gives a reason before classification', () {
    final image = img.Image(width: 96, height: 96, numChannels: 1);
    final result = SvmHogInput.prepareHandCrops(image);
    expect(result.crops, isEmpty);
    expect(result.rejection, 'Area tangan tidak terdeteksi dengan jelas.');

    final tiny = SvmHogInput.prepareHandCrops(
      img.Image(width: 24, height: 24, numChannels: 1),
    );
    expect(tiny.crops, isEmpty);
    expect(tiny.rejection, 'Resolusi foto terlalu kecil.');
  });

  test('compensates for smooth lighting on photos', () {
    final image = img.Image(width: 128, height: 96, numChannels: 1);
    for (final pixel in image) {
      final foreground =
          pixel.x >= 44 && pixel.x <= 76 && pixel.y >= 23 && pixel.y <= 70;
      final gain = 0.48 + 0.5 * pixel.x / 127;
      pixel.r = ((foreground ? 95 : 245) * gain).round();
    }
    final baseline = SvmHogInput.prepareHandCrops(
      image,
      includePhotoChecks: true,
      correctUnevenLighting: false,
    );
    expect(baseline.rejection, isNull);
    expect(baseline.crops, isNotEmpty);
    final corrected = SvmHogInput.prepareHandCrops(
      image,
      includePhotoChecks: true,
    );
    expect(corrected.rejection, isNull);
    expect(corrected.crops.first, isNot(orderedEquals(baseline.crops.first)));
    expect(corrected.crops.first[32 * 64 + 32], lessThan(100));
    expect(corrected.crops.first.first, greaterThan(150));
  });

  test('a sharp boundary or a handless gradient gives no crops', () {
    final image = img.Image(width: 128, height: 96, numChannels: 1);
    for (final pixel in image) {
      pixel.r = pixel.x < 64 ? 110 : 240;
    }
    final sharp = SvmHogInput.prepareHandCrops(image, includePhotoChecks: true);
    expect(sharp.crops, isEmpty);
    expect(sharp.rejection, 'Area tangan tidak terdeteksi dengan jelas.');
    for (final pixel in image) {
      pixel.r = (110 + 130 * pixel.x / 127).round();
    }
    final smooth = SvmHogInput.prepareHandCrops(
      image,
      includePhotoChecks: true,
    );
    expect(smooth.crops, isEmpty);
    expect(smooth.rejection, 'Area tangan tidak terdeteksi dengan jelas.');
  });

  test('corrects a straight shadow boundary crossing the hand', () {
    for (final acrossX in [true, false]) {
      final image = img.Image(width: 128, height: 128, numChannels: 1);
      for (final pixel in image) {
        final hand =
            pixel.x >= 45 && pixel.x <= 83 && pixel.y >= 30 && pixel.y <= 98;
        final shadow = (acrossX ? pixel.x : pixel.y) < 58;
        pixel.r = ((hand ? 95 : 245) * (shadow ? .48 : .98)).round();
      }
      final before = SvmHogInput.prepareHandCrops(
        image,
        includePhotoChecks: true,
        correctUnevenLighting: false,
      );
      final after = SvmHogInput.prepareHandCrops(
        image,
        includePhotoChecks: true,
      );
      expect(before.crops, isNotEmpty);
      expect(after.rejection, isNull);
      expect(after.crops, hasLength(4));
      expect(after.crops.first, isNot(orderedEquals(before.crops.first)));
      expect(after.crops.first.first, greaterThan(150));
      expect(after.crops.first[32 * 64 + 32], lessThan(100));
    }
  });

  test(
    'does not flatten a photo when a shadow boundary crosses edges at different positions',
    () {
      final image = img.Image(width: 128, height: 128, numChannels: 1);
      for (final pixel in image) {
        pixel.r = pixel.x < 44 + pixel.y ~/ 4 ? 115 : 245;
      }
      final unflattened = SvmHogInput.prepareHandCrops(
        image,
        includePhotoChecks: true,
        correctUnevenLighting: false,
      );
      final result = SvmHogInput.prepareHandCrops(
        image,
        includePhotoChecks: true,
      );
      expect(result.crops, hasLength(unflattened.crops.length));
      for (var i = 0; i < result.crops.length; i++) {
        expect(result.crops[i], orderedEquals(unflattened.crops[i]));
      }
    },
  );

  test(
    'photo checks reuse the tight crop and preserve both baseline inputs',
    () {
      final image = img.Image(width: 150, height: 120, numChannels: 1);
      img.fill(image, color: img.ColorUint8.rgb(230, 230, 230));
      img.fillRect(
        image,
        x1: 15,
        y1: 20,
        x2: 36,
        y2: 94,
        color: img.ColorUint8.rgb(70, 70, 70),
      );
      final baseline = SvmHogInput.prepareHandCrops(image).crops;
      final photos = SvmHogInput.prepareHandCrops(
        image,
        includePhotoChecks: true,
      ).crops;
      expect(photos, hasLength(5));
      expect(photos.first, baseline.first);
      expect(photos.last, baseline.last);
      expect(photos[1], baseline.first.map((pixel) => 255 - pixel));
      expect(photos[2], hasLength(64 * 64));
      expect(photos[3], hasLength(64 * 64));
      expect(photos[3], isNot(orderedEquals(photos.first)));
    },
  );

  test(
    'real classifier rejects blank input after loading the bundled asset',
    () async {
      final classifier = SvmHogClassifier.instance;
      await Future.wait([classifier.initialize(), classifier.initialize()]);
      final prediction = await classifier.classifyLuma(
        bytes: Uint8List(96 * 96),
        width: 96,
        height: 96,
        stride: 96,
        pixelStride: 1,
        rotation: 0,
      );
      expect(prediction, isNull);
    },
  );

  test(
    'file inference returns an SVM result through the backend API',
    () async {
      final directory = await Directory.systemTemp.createTemp('svm_hog_test_');
      addTearDown(() => directory.delete(recursive: true));
      final image = img.Image(width: 150, height: 120, numChannels: 3);
      img.fill(image, color: img.ColorUint8.rgb(230, 230, 230));
      img.fillRect(
        image,
        x1: 25,
        y1: 25,
        x2: 65,
        y2: 95,
        color: img.ColorUint8.rgb(70, 70, 70),
      );
      final path = '${directory.path}/foreground.png';
      await File(path).writeAsBytes(img.encodePng(image));

      final landmarks = List.generate(
        21,
        (i) => (x: 0.2 + (i % 5) * 0.05, y: 0.25 + (i ~/ 5) * 0.12),
      );
      const detectorChannel = MethodChannel(
        'latih_isyarat/image_hand_landmarker',
      );
      final messenger =
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(
        detectorChannel,
        (_) async => [
          [
            for (final point in landmarks) [point.x, point.y],
          ],
        ],
      );
      addTearDown(
        () => messenger.setMockMethodCallHandler(detectorChannel, null),
      );

      final prediction = await SvmHogClassifier.instance
          .classifyFileWithLandmarks(path, landmarks);
      expect('ABCDEFGHIKLMNOPQRSTUVWXY', contains(prediction.label));
      expect(prediction.scores, hasLength(24));
      expect(prediction.scores.every((score) => score.isFinite), isTrue);

      await expectLater(
        SvmHogClassifier.instance.classifyFile(path),
        throwsA(
          isA<FormatException>().having(
            (error) => error.message,
            'message',
            contains('Tangan tidak terdeteksi oleh MediaPipe'),
          ),
        ),
      );

      final photo = await SignClassifier.instance.classifyFile(path);
      expect(photo.label, prediction.label);
      expect(photo.scores, prediction.scores);
      expect(photo.accepted, prediction.accepted);
      expect(photo.confidence, isNull);

      final upload = await SignClassifier.instance.classifyUploadFile(path);
      expect(upload.label, prediction.label);
      expect(upload.scores, hasLength(24));
      expect(upload.scores.every((score) => score.isFinite), isTrue);
      expect(upload.accepted, isTrue);
      expect(upload.confidence, isNull);

      final frame = await SignClassifier.instance.classifyLumaWithLandmarks(
        bytes: Uint8List.fromList([for (final pixel in image) pixel.r.toInt()]),
        width: image.width,
        height: image.height,
        stride: image.width,
        pixelStride: 1,
        rotation: 0,
        landmarks: landmarks,
      );
      expect(frame?.scores, hasLength(24));
      expect(frame?.scores.every((score) => score.isFinite), isTrue);
    },
  );

  test(
    'native64 ROI crop preserves crisp resolution compared to legacy 28x28 downsample',
    () {
      final image = img.Image(width: 128, height: 128, numChannels: 1);
      for (var y = 0; y < 128; y++) {
        for (var x = 0; x < 128; x++) {
          image.setPixelR(x, y, x.isEven ? 220 : 40);
        }
      }
      final legacy = SvmHogInput.prepareHandCropFromNormalizedRoi(
        image,
        normLeft: 0.1,
        normTop: 0.1,
        normRight: 0.9,
        normBottom: 0.9,
        native64: false,
      );
      final native64 = SvmHogInput.prepareHandCropFromNormalizedRoi(
        image,
        normLeft: 0.1,
        normTop: 0.1,
        normRight: 0.9,
        normBottom: 0.9,
        native64: true,
      );
      expect(legacy.first, hasLength(64 * 64));
      expect(native64.first, hasLength(64 * 64));
      expect(native64.first, isNot(orderedEquals(legacy.first)));
    },
  );

  test(
    'native64 hand envelope masking flattens distracting background around landmarks',
    () {
      final image = img.Image(width: 120, height: 120, numChannels: 1);
      for (var y = 0; y < 120; y++) {
        for (var x = 0; x < 120; x++) {
          image.setPixelR(x, y, x.isEven ? 240 : 10);
        }
      }
      final landmarks = List.generate(
        21,
        (i) => (x: 0.35 + (i % 5) * 0.06, y: 0.30 + (i ~/ 5) * 0.10),
      );
      final masked = SvmHogInput.prepareHandCropFromNormalizedRoi(
        image,
        normLeft: 0.35,
        normTop: 0.30,
        normRight: 0.59,
        normBottom: 0.70,
        native64: true,
        landmarks: landmarks,
      ).first;
      // Top-left corner sits far from hand bones and should be flattened to uniform background.
      expect(masked[0], masked[1]);
      expect(masked[0], masked[64]);
    },
  );

  test(
    'prepareHandCropFromGrayRoi matches prepareHandCropFromRoi byte-for-byte across channels and bounds',
    () {
      // RGB 3-channel image with interior and edge-touching ROI.
      final rgb = img.Image(width: 120, height: 100, numChannels: 3);
      for (var y = 0; y < rgb.height; y++) {
        for (var x = 0; x < rgb.width; x++) {
          rgb.setPixelRgb(
            x,
            y,
            (x * 2 + y) % 256,
            (y * 3 + x) % 256,
            ((x + y) * 5) % 256,
          );
        }
      }
      final rgbGray = SvmHogInput.imageToGrayBytes(rgb);
      final fakeLandmarks = List.generate(
        21,
        (i) => (x: 0.2 + (i % 5) * 0.1, y: 0.25 + (i ~/ 5) * 0.1),
      );

      for (final roi in const [
        (left: 20, top: 15, right: 80, bottom: 75, tight: true),
        (left: 0, top: 0, right: 45, bottom: 50, tight: false),
        (left: -12, top: 70, right: 43, bottom: 118, tight: true),
      ]) {
        final fromRgb = SvmHogInput.prepareHandCropFromRoi(
          rgb,
          left: roi.left,
          top: roi.top,
          right: roi.right,
          bottom: roi.bottom,
          tightFraming: roi.tight,
          landmarks: fakeLandmarks,
        );
        final fromGray = SvmHogInput.prepareHandCropFromGrayRoi(
          rgbGray,
          width: rgb.width,
          height: rgb.height,
          left: roi.left,
          top: roi.top,
          right: roi.right,
          bottom: roi.bottom,
          tightFraming: roi.tight,
          landmarks: fakeLandmarks,
        );
        expect(fromGray.length, fromRgb.length);
        for (var i = 0; i < fromRgb.length; i++) {
          expect(fromGray[i], orderedEquals(fromRgb[i]));
        }
      }

      // Normalized ROI wrapper consistency vs pixel ROI on 1-channel image.
      final single = img.Image(width: 80, height: 60, numChannels: 1);
      for (var y = 0; y < single.height; y++) {
        for (var x = 0; x < single.width; x++) {
          final v = (x * 3 + y * 4) % 256;
          single.setPixelRgb(x, y, v, v, v);
        }
      }
      final singleGray = SvmHogInput.imageToGrayBytes(single);
      final byNorm = SvmHogInput.prepareHandCropFromGrayNormalizedRoi(
        singleGray,
        width: single.width,
        height: single.height,
        normLeft: 0.1,
        normTop: 0.2,
        normRight: 0.7,
        normBottom: 0.85,
        tightFraming: true,
        landmarks: fakeLandmarks,
      );
      final byPixel = SvmHogInput.prepareHandCropFromRoi(
        single,
        left: (0.1 * (single.width - 1)).round(),
        top: (0.2 * (single.height - 1)).round(),
        right: (0.7 * (single.width - 1)).round(),
        bottom: (0.85 * (single.height - 1)).round(),
        tightFraming: true,
        landmarks: fakeLandmarks,
      );
      expect(byNorm.length, byPixel.length);
      for (var i = 0; i < byPixel.length; i++) {
        expect(byNorm[i], orderedEquals(byPixel[i]));
      }
    },
  );

  test(
    'fromLuma applies box-averaged subsampling when sample is greater than 1',
    () {
      // 400x4 luma plane forces sample = ceil(400 / 384) = 2 -> 200x2 averaged image.
      const width = 400;
      const height = 4;
      final plane = Uint8List(width * height);
      plane[0] = 10;
      plane[1] = 30;
      plane[width] = 30;
      plane[width + 1] = 50; // avg = 30
      plane[2] = 50;
      plane[3] = 70;
      plane[width + 2] = 90;
      plane[width + 3] = 110; // avg = 80
      plane[2 * width] = 20;
      plane[2 * width + 1] = 40;
      plane[3 * width] = 60;
      plane[3 * width + 1] = 80; // avg = 50
      plane[2 * width + 2] = 100;
      plane[2 * width + 3] = 140;
      plane[3 * width + 2] = 140;
      plane[3 * width + 3] = 180; // avg = 140

      final downsampled = SvmHogInput.fromLuma(
        plane,
        width,
        height,
        width,
        1,
        0,
      )!;
      expect([downsampled.width, downsampled.height], [200, 2]);
      expect(downsampled.getPixel(0, 0).r.toInt(), 30);
      expect(downsampled.getPixel(1, 0).r.toInt(), 80);
      expect(downsampled.getPixel(0, 1).r.toInt(), 50);
      expect(downsampled.getPixel(1, 1).r.toInt(), 140);
    },
  );

  test(
    'classifyGrayWithLandmarks returns valid prediction from precomputed grayscale buffer',
    () async {
      final image = img.Image(width: 240, height: 320, numChannels: 3);
      img.fill(image, color: img.ColorUint8.rgb(225, 225, 225));
      img.fillRect(
        image,
        x1: 72,
        y1: 96,
        x2: 168,
        y2: 224,
        color: img.ColorUint8.rgb(55, 55, 55),
      );
      final gray = SvmHogInput.imageToGrayBytes(image);
      final landmarks = List.generate(
        21,
        (i) => (x: 0.35 + (i % 5) * 0.06, y: 0.35 + (i ~/ 5) * 0.08),
      );
      final result = await SvmHogClassifier.instance.classifyGrayWithLandmarks(
        gray: gray,
        width: image.width,
        height: image.height,
        landmarks: landmarks,
        refineUpload: true,
      );
      expect(result.label, isNotEmpty);
      expect(result.scores, isNotEmpty);
    },
  );

  test(
    'prepareHandCropsFromLumaNormalizedRoi matches rotated luma crops across all orientations',
    () {
      const w = 120;
      const h = 90;
      const stride = 128; // padded stride
      final plane = Uint8List(h * stride);
      for (var y = 0; y < h; y++) {
        for (var x = 0; x < w; x++) {
          plane[y * stride + x] = (x * 2 + y * 3) % 256;
        }
      }
      final landmarks = List.generate(
        21,
        (i) => (x: 0.25 + (i % 5) * 0.1, y: 0.2 + (i ~/ 5) * 0.12),
      );
      expect(
        SvmHogInput.prepareHandCropsFromLumaNormalizedRoi(
          plane,
          w,
          h,
          stride - 20,
          1,
          90,
          normLeft: 0.25,
          normTop: 0.2,
          normRight: 0.65,
          normBottom: 0.68,
        ),
        isNull,
      );

      for (final rot in [0, 90, 180, 270]) {
        final direct = SvmHogInput.prepareHandCropsFromLumaNormalizedRoi(
          plane,
          w,
          h,
          stride,
          1,
          rot,
          normLeft: 0.25,
          normTop: 0.2,
          normRight: 0.65,
          normBottom: 0.68,
          tightFraming: true,
          native64: true,
          landmarks: landmarks,
        )!;
        final rotatedImg = SvmHogInput.fromLuma(plane, w, h, stride, 1, rot)!;
        final viaFromLuma = SvmHogInput.prepareHandCropFromNormalizedRoi(
          rotatedImg,
          normLeft: 0.25,
          normTop: 0.2,
          normRight: 0.65,
          normBottom: 0.68,
          tightFraming: true,
          native64: true,
          landmarks: landmarks,
        );
        expect(direct, hasLength(2));
        expect(direct[0], hasLength(64 * 64));
        expect(direct[1], hasLength(64 * 64));
        // Because <=384px uses sample=1 in fromLuma, full-res direct crop matches
        // within <=1 gray level of histogram median fill tolerance.
        for (var k = 0; k < 2; k++) {
          var maxDiff = 0;
          for (var p = 0; p < direct[k].length; p++) {
            final d = (direct[k][p] - viaFromLuma[k][p]).abs();
            if (d > maxDiff) maxDiff = d;
          }
          expect(maxDiff, lessThanOrEqualTo(2), reason: 'rot=$rot crop=$k');
        }
      }
    },
  );
}
