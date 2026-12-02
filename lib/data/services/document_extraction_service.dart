import 'dart:io';
import 'dart:isolate';
import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import 'package:image/image.dart' as img;

import '../../core/utils/file_utils.dart';
import '../../core/utils/image_hash_utils.dart';
import '../../core/utils/logger.dart';
import '../../core/utils/recipe_fingerprint_utils.dart';

/// Locally extracted content from a captured or selected medical document.
///
/// Focuses on the actual recipe/document region rather than raw file size,
/// full-frame image dimensions, or surrounding background.
class ExtractedDocumentContent {
  const ExtractedDocumentContent({
    required this.rawText,
    required this.signature,
    required this.regionImageHash,
  });

  static const ExtractedDocumentContent empty = ExtractedDocumentContent(
    rawText: null,
    signature: RecipeContentSignature.empty,
    regionImageHash: null,
  );

  final String? rawText;
  final RecipeContentSignature signature;
  final String? regionImageHash;

  String? get compactRawText {
    final trimmed = rawText?.replaceAll(RegExp(r'\s+'), ' ').trim();
    if (trimmed == null || trimmed.isEmpty) return null;
    if (trimmed.length <= 4000) return trimmed;
    return trimmed.substring(0, 4000);
  }
}

class _CachedExtraction {
  const _CachedExtraction({
    required this.filePath,
    required this.modifiedMs,
    required this.content,
  });

  final String filePath;
  final int modifiedMs;
  final ExtractedDocumentContent content;
}

/// Extracts actual prescription/document text and region-cropped signatures
/// on-device via ML Kit OCR and document-region cropping before calling AI.
class DocumentExtractionService {
  _CachedExtraction? _lastCached;

  /// Extracts recipe text and cropped document-region hash from [filePath].
  /// Results for unchanged files are memoized so consecutive pre-scan and
  /// submit calls avoid running OCR twice.
  Future<ExtractedDocumentContent> extract(String filePath) async {
    if (!FileUtils.isImageFile(filePath)) {
      return ExtractedDocumentContent.empty;
    }

    final modifiedMs = _safeModifiedEpoch(filePath);
    final cached = _lastCached;
    if (cached != null &&
        cached.filePath == filePath &&
        cached.modifiedMs == modifiedMs) {
      return cached.content;
    }

    String? ocrText;
    var textBoxes = const <List<double>>[];

    final recognizer = TextRecognizer(script: TextRecognitionScript.latin);
    try {
      final inputImage = InputImage.fromFilePath(filePath);
      final recognized = await recognizer.processImage(inputImage);
      if (recognized.text.trim().isNotEmpty) {
        ocrText = recognized.text;
      }
      if (recognized.blocks.isNotEmpty) {
        textBoxes = recognized.blocks
            .map(
              (block) => <double>[
                block.boundingBox.left,
                block.boundingBox.top,
                block.boundingBox.right,
                block.boundingBox.bottom,
              ],
            )
            .toList(growable: false);
      }
    } on MissingPluginException {
      // Expected in host-side unit tests where native ML Kit channels are absent.
    } on PlatformException catch (e) {
      AppLogger.warning(
        'On-device OCR failed gracefully: ${e.message ?? e.code}',
        tag: 'DocExtract',
      );
    } catch (e) {
      AppLogger.warning(
        'Unexpected OCR failure: $e',
        tag: 'DocExtract',
      );
    } finally {
      try {
        await recognizer.close();
      } catch (_) {}
    }

    final signature = RecipeFingerprintUtils.extractSignature(ocrText);
    final regionHash = await _computeRegionCroppedHash(
      filePath: filePath,
      textBoxes: textBoxes,
    );

    final result = ExtractedDocumentContent(
      rawText: ocrText,
      signature: signature,
      regionImageHash: regionHash,
    );
    _lastCached = _CachedExtraction(
      filePath: filePath,
      modifiedMs: modifiedMs,
      content: result,
    );
    return result;
  }

  /// Exposed helper for unit-testing document region cropping & contrast-normalized
  /// perceptual hashing directly on encoded image bytes without native ML Kit.
  static String? computeCroppedRegionHashFromBytes(
    Uint8List bytes, {
    List<List<double>> textBoxes = const <List<double>>[],
  }) {
    if (bytes.isEmpty) return null;
    final decoded = img.decodeImage(bytes);
    if (decoded == null) return null;

    final upright = img.bakeOrientation(decoded);
    final cropRect = _resolveDocumentCropRect(upright, textBoxes);
    final cropped = img.copyCrop(
      upright,
      x: cropRect[0],
      y: cropRect[1],
      width: cropRect[2],
      height: cropRect[3],
    );

    if (ImageHashUtils.estimateLuminanceSpread(cropped) < 12) {
      return null;
    }
    return ImageHashUtils.computeNormalizedRegionHash(cropped);
  }

  Future<String?> _computeRegionCroppedHash({
    required String filePath,
    required List<List<double>> textBoxes,
  }) async {
    try {
      final bytes = await File(filePath).readAsBytes();
      if (bytes.isEmpty) return null;
      return await Isolate.run(
        () => computeCroppedRegionHashFromBytes(bytes, textBoxes: textBoxes),
      );
    } catch (e) {
      AppLogger.warning(
        'Unable to crop document region for visual hashing: $e',
        tag: 'DocExtract',
      );
      return null;
    }
  }

  int _safeModifiedEpoch(String filePath) {
    try {
      return File(filePath).lastModifiedSync().millisecondsSinceEpoch;
    } catch (_) {
      return 0;
    }
  }

  /// Resolves the `[x, y, width, height]` bounding box of the recipe/document
  /// region using OCR text blocks when available, or a bright-paper foreground
  /// detector otherwise, ignoring surrounding table/camera background.
  static List<int> _resolveDocumentCropRect(
    img.Image image,
    List<List<double>> textBoxes,
  ) {
    final imgW = image.width;
    final imgH = image.height;
    if (imgW < 24 || imgH < 24) {
      return <int>[0, 0, imgW, imgH];
    }

    if (textBoxes.isNotEmpty) {
      var minX = double.infinity;
      var minY = double.infinity;
      var maxX = -double.infinity;
      var maxY = -double.infinity;

      for (final box in textBoxes) {
        if (box.length < 4) continue;
        if (box[0] < minX) minX = box[0];
        if (box[1] < minY) minY = box[1];
        if (box[2] > maxX) maxX = box[2];
        if (box[3] > maxY) maxY = box[3];
      }

      if (minX.isFinite && minY.isFinite && maxX > minX && maxY > minY) {
        final padX = (maxX - minX) * 0.06;
        final padY = (maxY - minY) * 0.06;
        final left = math.max(0, (minX - padX).floor());
        final top = math.max(0, (minY - padY).floor());
        final right = math.min(imgW, (maxX + padX).ceil());
        final bottom = math.min(imgH, (maxY + padY).ceil());
        final width = right - left;
        final height = bottom - top;
        if (width >= 24 && height >= 24) {
          return <int>[left, top, width, height];
        }
      }
    }

    return _detectPaperForegroundRect(image);
  }

  static List<int> _detectPaperForegroundRect(img.Image image) {
    final imgW = image.width;
    final imgH = image.height;
    const sampleWidth = 160;
    final sampleHeight = math.max(24, (imgH * sampleWidth / imgW).round());
    final small = img.copyResize(
      image,
      width: sampleWidth,
      height: sampleHeight,
    );

    var sumLum = 0.0;
    var minLum = 255.0;
    var maxLum = 0.0;
    final total = sampleWidth * sampleHeight;
    final lumGrid = List<double>.filled(total, 0.0);

    for (var y = 0; y < sampleHeight; y++) {
      for (var x = 0; x < sampleWidth; x++) {
        final p = small.getPixel(x, y);
        final lum = 0.299 * p.r + 0.587 * p.g + 0.114 * p.b;
        lumGrid[y * sampleWidth + x] = lum;
        sumLum += lum;
        if (lum < minLum) minLum = lum;
        if (lum > maxLum) maxLum = lum;
      }
    }

    final spread = maxLum - minLum;
    if (spread < 25) {
      // Uniform brightness: inset 10% margins to avoid desk edge artifacts.
      final marginX = (imgW * 0.1).round();
      final marginY = (imgH * 0.1).round();
      return <int>[
        marginX,
        marginY,
        math.max(24, imgW - marginX * 2),
        math.max(24, imgH - marginY * 2),
      ];
    }

    final meanLum = sumLum / total;
    final paperThreshold = math.max(minLum + spread * 0.45, meanLum * 0.95);
    final xs = <int>[];
    final ys = <int>[];

    for (var y = 0; y < sampleHeight; y++) {
      for (var x = 0; x < sampleWidth; x++) {
        if (lumGrid[y * sampleWidth + x] >= paperThreshold) {
          xs.add(x);
          ys.add(y);
        }
      }
    }

    if (xs.length < total * 0.12) {
      return <int>[0, 0, imgW, imgH];
    }

    xs.sort();
    ys.sort();
    // Use 3rd..97th percentile bounds to ignore bright specular desk glints.
    final loIdx = (xs.length * 0.03).floor();
    final hiIdx = math.min(xs.length - 1, (xs.length * 0.97).ceil());

    final scaleX = imgW / sampleWidth;
    final scaleY = imgH / sampleHeight;
    final left = math.max(0, (xs[loIdx] * scaleX).floor());
    final top = math.max(0, (ys[loIdx] * scaleY).floor());
    final right = math.min(imgW, (xs[hiIdx] * scaleX).ceil());
    final bottom = math.min(imgH, (ys[hiIdx] * scaleY).ceil());
    final width = right - left;
    final height = bottom - top;

    if (width < imgW * 0.25 || height < imgH * 0.25) {
      return <int>[0, 0, imgW, imgH];
    }
    return <int>[left, top, width, height];
  }
}
