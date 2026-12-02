import 'dart:math' as math;

import '../../data/models/ai_analysis_model.dart';
import '../../data/models/medicine_model.dart';
import '../../data/models/test_result_model.dart';

/// Resilient clinical-content duplicate detector that tolerates minor OCR
/// variations, dosage spacing differences, and punctuation changes between scans.
abstract final class DuplicateMatcher {
  static const Set<String> _dosageFormPrefixes = <String>{
    'tab',
    'tablet',
    'tablets',
    'cap',
    'capsule',
    'capsules',
    'inj',
    'injection',
    'syp',
    'syrup',
    'susp',
    'suspension',
    'drop',
    'drops',
    'cream',
    'ointment',
    'oint',
    'gel',
    'powder',
    'sol',
    'solution',
    'spray',
    'rx',
  };

  /// Returns true when [candidate] represents the same medical document as [existing].
  static bool isSameClinicalDocument(
    AiAnalysisModel candidate,
    AiAnalysisModel existing,
  ) {
    if (candidate.documentType != existing.documentType &&
        candidate.documentType.name != 'other' &&
        existing.documentType.name != 'other') {
      return false;
    }

    final medCountA = candidate.medicines.length;
    final medCountB = existing.medicines.length;
    final testCountA = candidate.testResults.length;
    final testCountB = existing.testResults.length;

    if (medCountA > 0 && medCountB > 0) {
      final matchedMeds = _countMatchingMedicines(
        candidate.medicines,
        existing.medicines,
      );
      final minMeds = math.min(medCountA, medCountB);
      final overlap = matchedMeds / minMeds;

      if (minMeds == 1) {
        if (matchedMeds == 1 &&
            _patientMetadataCompatible(candidate, existing)) {
          return true;
        }
      } else if (overlap >= 0.65 &&
          _patientMetadataCompatible(candidate, existing)) {
        return true;
      }
    }

    if (testCountA > 0 && testCountB > 0) {
      final matchedTests = _countMatchingTests(
        candidate.testResults,
        existing.testResults,
      );
      final minTests = math.min(testCountA, testCountB);
      if (matchedTests / minTests >= 0.65 &&
          _patientMetadataCompatible(candidate, existing)) {
        return true;
      }
    }

    if (medCountA == 0 &&
        medCountB == 0 &&
        testCountA == 0 &&
        testCountB == 0) {
      return _summaryWordOverlap(candidate, existing) >= 0.65;
    }

    return false;
  }

  static int _countMatchingMedicines(
    List<MedicineModel> listA,
    List<MedicineModel> listB,
  ) {
    final usedIndices = <int>{};
    var matches = 0;

    for (final medA in listA) {
      final normNameA = normalizeMedicineName(medA.name);
      if (normNameA.isEmpty) continue;
      final normDoseA = _normalizeDosage(medA.dosage);

      for (var i = 0; i < listB.length; i++) {
        if (usedIndices.contains(i)) continue;
        final medB = listB[i];
        final normNameB = normalizeMedicineName(medB.name);
        if (normNameB.isEmpty) continue;
        final normDoseB = _normalizeDosage(medB.dosage);

        final nameMatches = _fuzzyTokenMatch(normNameA, normNameB);
        final doseMatches =
            normDoseA.isEmpty || normDoseB.isEmpty || normDoseA == normDoseB;

        if (nameMatches && doseMatches) {
          usedIndices.add(i);
          matches++;
          break;
        }
      }
    }
    return matches;
  }

  static int _countMatchingTests(
    List<TestResultModel> listA,
    List<TestResultModel> listB,
  ) {
    final usedIndices = <int>{};
    var matches = 0;

    for (final testA in listA) {
      final normNameA = _normalizeAlnum(testA.testName);
      final normValA = _normalizeDosage(testA.value);
      if (normNameA.isEmpty) continue;

      for (var i = 0; i < listB.length; i++) {
        if (usedIndices.contains(i)) continue;
        final testB = listB[i];
        final normNameB = _normalizeAlnum(testB.testName);
        final normValB = _normalizeDosage(testB.value);
        if (normNameB.isEmpty) continue;

        if (_fuzzyTokenMatch(normNameA, normNameB) && normValA == normValB) {
          usedIndices.add(i);
          matches++;
          break;
        }
      }
    }
    return matches;
  }

  static bool _patientMetadataCompatible(
    AiAnalysisModel a,
    AiAnalysisModel b,
  ) {
    final nameA = _normalizeAlnum(a.patientInformation?.name ?? '');
    final nameB = _normalizeAlnum(b.patientInformation?.name ?? '');
    if (nameA.isEmpty || nameB.isEmpty) {
      return true;
    }

    // If one scan transliterated/translated a non-ASCII script name while the
    // other kept ASCII, allow clinical overlap to decide rather than failing.
    final hasNonAsciiA = RegExp(r'[^\x00-\x7F]').hasMatch(
      a.patientInformation?.name ?? '',
    );
    final hasNonAsciiB = RegExp(r'[^\x00-\x7F]').hasMatch(
      b.patientInformation?.name ?? '',
    );
    if (hasNonAsciiA != hasNonAsciiB) {
      return true;
    }

    return _fuzzyTokenMatch(nameA, nameB);
  }

  static double _summaryWordOverlap(AiAnalysisModel a, AiAnalysisModel b) {
    final wordsA = _tokenizeWords(
      '${a.patientInformation?.name ?? ''} ${a.documentSummary}',
    );
    final wordsB = _tokenizeWords(
      '${b.patientInformation?.name ?? ''} ${b.documentSummary}',
    );
    if (wordsA.isEmpty || wordsB.isEmpty) return 0.0;

    final intersection = wordsA.intersection(wordsB).length;
    final union = wordsA.union(wordsB).length;
    return union == 0 ? 0.0 : intersection / union;
  }

  static Set<String> _tokenizeWords(String input) {
    return input
        .toLowerCase()
        .split(RegExp(r'[^\p{L}\p{N}]+', unicode: true))
        .where((w) => w.length >= 2)
        .toSet();
  }

  /// Normalizes medicine names by stripping dosage-form prefixes (`Tab.`, `Inj.`,
  /// `Cap.`), trailing strength tokens, and punctuation.
  static String normalizeMedicineName(String rawName) {
    final cleaned = rawName.toLowerCase().replaceAll(RegExp(r'[.,\-_/()]+'), ' ');
    final tokens = cleaned
        .split(RegExp(r'\s+'))
        .where((t) => t.isNotEmpty && !_dosageFormPrefixes.contains(t))
        .toList();

    // Strip trailing dosage-only tokens (e.g. "500", "2", "gm", "mg") if name precedes them.
    while (tokens.length > 1 &&
        RegExp(r'^(\d+(?:\.\d+)?|mg|gm|g|ml|mcg|iu)$').hasMatch(tokens.last)) {
      tokens.removeLast();
    }

    return tokens.join();
  }

  static String _normalizeDosage(String? rawDosage) {
    if (rawDosage == null) return '';
    return rawDosage.toLowerCase().replaceAll(RegExp(r'[\s.,]+'), '');
  }

  static String _normalizeAlnum(String raw) {
    return raw.toLowerCase().replaceAll(RegExp(r'[^\p{L}\p{N}]+', unicode: true), '');
  }

  static bool _fuzzyTokenMatch(String a, String b) {
    if (a == b) return true;
    if (a.length >= 4 && b.length >= 4 && (a.contains(b) || b.contains(a))) {
      return true;
    }
    final maxLen = math.max(a.length, b.length);
    if (maxLen <= 3) return false;
    final maxEdits = maxLen >= 7 ? 2 : 1;
    return _levenshtein(a, b) <= maxEdits;
  }

  static int _levenshtein(String s, String t) {
    final m = s.length;
    final n = t.length;
    if ((m - n).abs() > 3) return (m - n).abs();

    var prev = List<int>.generate(n + 1, (j) => j);
    var curr = List<int>.filled(n + 1, 0);

    for (var i = 1; i <= m; i++) {
      curr[0] = i;
      for (var j = 1; j <= n; j++) {
        final cost = s[i - 1] == t[j - 1] ? 0 : 1;
        curr[j] = math.min(
          math.min(curr[j - 1] + 1, prev[j] + 1),
          prev[j - 1] + cost,
        );
      }
      final tmp = prev;
      prev = curr;
      curr = tmp;
    }
    return prev[n];
  }
}
