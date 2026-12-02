import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:image/image.dart' as img;

import 'file_utils.dart';
import 'logger.dart';

/// Computes 64-bit perceptual image hashes (`dHash:aHash`) for visual matching.
///
/// Supports both raw file hashing and contrast-normalized cropped document
/// region hashing so lighting and framing changes are tolerated.
abstract final class ImageHashUtils {
  static const int _dGridWidth = 9;
  static const int _dGridHeight = 8;

  /// Maximum Hamming distance (out of 64 bits) treated as visually matching
  /// for full-frame images.
  static const int defaultSimilarityThreshold = 12;

  /// Hamming distance threshold for contrast-normalized cropped document regions.
  static const int regionSimilarityThreshold = 14;

  /// Computes a combined perceptual signature (`dHash:aHash`) for image files,
  /// returning `null` for non-images (such as PDFs) or unreadable images.
  static Future<String?> computeDHash(String filePath) async {
    if (!FileUtils.isImageFile(filePath)) {
      return null;
    }

    try {
      final bytes = await File(filePath).readAsBytes();
      if (bytes.isEmpty) return null;

      final codec = await ui.instantiateImageCodec(
        bytes,
        targetWidth: _dGridWidth,
        targetHeight: _dGridHeight,
      );
      final frame = await codec.getNextFrame();
      final image = frame.image;
      final byteData = await image.toByteData(
        format: ui.ImageByteFormat.rawRgba,
      );
      image.dispose();
      codec.dispose();

      if (byteData == null) return null;
      final dHash = _dHashFromRgba(byteData);
      final aHash = _aHashFromRgba(byteData);
      return '$dHash:$aHash';
    } catch (e) {
      AppLogger.warning(
        'Unable to compute perceptual image hash: $e',
        tag: 'ImageHash',
      );
      return null;
    }
  }

  /// Computes a contrast-normalized `dHash:aHash` signature directly from an
  /// already-cropped recipe/document [img.Image].
  static String? computeNormalizedRegionHash(img.Image croppedRegion) {
    if (croppedRegion.width < 4 || croppedRegion.height < 4) {
      return null;
    }

    try {
      final resized = img.copyResize(
        croppedRegion,
        width: _dGridWidth,
        height: _dGridHeight,
        interpolation: img.Interpolation.average,
      );

      final grid = List<double>.filled(_dGridWidth * _dGridHeight, 0.0);
      var minLum = 255.0;
      var maxLum = 0.0;

      for (var y = 0; y < _dGridHeight; y++) {
        for (var x = 0; x < _dGridWidth; x++) {
          final pixel = resized.getPixel(x, y);
          final lum = 0.299 * pixel.r + 0.587 * pixel.g + 0.114 * pixel.b;
          grid[y * _dGridWidth + x] = lum;
          if (lum < minLum) minLum = lum;
          if (lum > maxLum) maxLum = lum;
        }
      }

      // Normalize luminance range so shadows/exposure shifts stay consistent.
      final range = maxLum - minLum;
      if (range > 1.0) {
        for (var i = 0; i < grid.length; i++) {
          grid[i] = ((grid[i] - minLum) / range) * 255.0;
        }
      }

      final dHash = _dHashFromLuminanceGrid(grid);
      final aHash = _aHashFromLuminanceGrid(grid);
      return '$dHash:$aHash';
    } catch (e) {
      AppLogger.warning(
        'Unable to compute normalized region hash: $e',
        tag: 'ImageHash',
      );
      return null;
    }
  }

  /// Computes average Hamming distance across `dHash` and `aHash` components.
  /// Supports both legacy single 16-hex hashes and `dHash:aHash` signatures.
  static int hammingDistance(String signatureA, String signatureB) {
    final partsA = signatureA.split(':');
    final partsB = signatureB.split(':');

    final dDistance = _hexHammingDistance(partsA.first, partsB.first);
    if (partsA.length > 1 && partsB.length > 1) {
      final aDistance = _hexHammingDistance(partsA[1], partsB[1]);
      return (dDistance + aDistance) ~/ 2;
    }
    return dDistance;
  }

  static bool areVisuallySimilar(
    String? hashA,
    String? hashB, {
    int maxDistance = defaultSimilarityThreshold,
  }) {
    if (hashA == null || hashB == null) return false;
    return hammingDistance(hashA, hashB) <= maxDistance;
  }

  static int _hexHammingDistance(String hexA, String hexB) {
    if (hexA.length != 16 || hexB.length != 16) {
      return 64;
    }
    final a = BigInt.tryParse(hexA, radix: 16);
    final b = BigInt.tryParse(hexB, radix: 16);
    if (a == null || b == null) return 64;

    var xor = a ^ b;
    var count = 0;
    while (xor != BigInt.zero) {
      xor &= xor - BigInt.one;
      count++;
    }
    return count;
  }

  static String _dHashFromRgba(ByteData rgba) {
    final grid = _rgbaToLuminanceGrid(rgba);
    return _dHashFromLuminanceGrid(grid);
  }

  static String _aHashFromRgba(ByteData rgba) {
    final grid = _rgbaToLuminanceGrid(rgba);
    return _aHashFromLuminanceGrid(grid);
  }

  static List<double> _rgbaToLuminanceGrid(ByteData rgba) {
    final grid = List<double>.filled(_dGridWidth * _dGridHeight, 0.0);
    for (var y = 0; y < _dGridHeight; y++) {
      for (var x = 0; x < _dGridWidth; x++) {
        final offset = (y * _dGridWidth + x) * 4;
        final r = rgba.getUint8(offset);
        final g = rgba.getUint8(offset + 1);
        final b = rgba.getUint8(offset + 2);
        grid[y * _dGridWidth + x] = 0.299 * r + 0.587 * g + 0.114 * b;
      }
    }
    return grid;
  }

  static String _dHashFromLuminanceGrid(List<double> grid) {
    var bits = BigInt.zero;
    var bitIndex = 0;

    for (var y = 0; y < _dGridHeight; y++) {
      for (var x = 0; x < _dGridWidth - 1; x++) {
        final leftLum = grid[y * _dGridWidth + x];
        final rightLum = grid[y * _dGridWidth + x + 1];
        if (leftLum > rightLum) {
          bits |= BigInt.one << bitIndex;
        }
        bitIndex++;
      }
    }

    return bits.toRadixString(16).padLeft(16, '0');
  }

  static String _aHashFromLuminanceGrid(List<double> grid) {
    final samples = <double>[];
    var sum = 0.0;

    for (var y = 0; y < _dGridHeight; y++) {
      for (var x = 0; x < _dGridWidth - 1; x++) {
        final lum = grid[y * _dGridWidth + x];
        samples.add(lum);
        sum += lum;
      }
    }

    final mean = samples.isEmpty ? 0.0 : sum / samples.length;
    var bits = BigInt.zero;
    for (var i = 0; i < samples.length; i++) {
      if (samples[i] >= mean) {
        bits |= BigInt.one << i;
      }
    }
    return bits.toRadixString(16).padLeft(16, '0');
  }

  /// Estimates standard deviation of luminance across an image region; used to
  /// avoid hashing completely uniform/blank crops.
  static double estimateLuminanceSpread(img.Image region) {
    final w = math.min(region.width, 24);
    final h = math.min(region.height, 24);
    if (w <= 1 || h <= 1) return 0;

    final resized = img.copyResize(region, width: w, height: h);
    var minLum = 255.0;
    var maxLum = 0.0;
    for (var y = 0; y < h; y++) {
      for (var x = 0; x < w; x++) {
        final p = resized.getPixel(x, y);
        final lum = 0.299 * p.r + 0.587 * p.g + 0.114 * p.b;
        if (lum < minLum) minLum = lum;
        if (lum > maxLum) maxLum = lum;
      }
    }
    return maxLum - minLum;
  }
}
