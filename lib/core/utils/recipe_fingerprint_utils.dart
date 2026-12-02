import 'dart:convert';
import 'dart:math' as math;

import 'package:crypto/crypto.dart';

import '../../data/models/ai_analysis_model.dart';
import '../../data/models/medical_report_model.dart';

/// Canonical text signature built from extracted medical recipe/report text.
class RecipeContentSignature {
  const RecipeContentSignature({
    required this.normalizedText,
    required this.contentHash,
    required this.distinctiveTokens,
    required this.allTokens,
  });

  static const RecipeContentSignature empty = RecipeContentSignature(
    normalizedText: '',
    contentHash: null,
    distinctiveTokens: <String>{},
    allTokens: <String>{},
  );

  final String normalizedText;
  final String? contentHash;
  final Set<String> distinctiveTokens;
  final Set<String> allTokens;

  /// True when OCR yielded enough distinctive or structural content to make
  /// reliable text-based duplicate decisions without relying on visual hashes.
  bool get hasReliableText =>
      distinctiveTokens.length >= 3 || allTokens.length >= 5;
}

/// Normalizes, fingerprints, and compares extracted prescription/report text
/// so camera re-captures with different resolution, framing, cropping, lighting,
/// or file size still match locally before calling Gemini AI.
abstract final class RecipeFingerprintUtils {
  static final RegExp _dateSeparatorPattern = RegExp(
    r'\b(\d{1,2})[./-](\d{1,2})[./-](\d{2,4})\b',
  );
  static final RegExp _dosageMergePattern = RegExp(
    r'(\d+(?:\.\d+)?)\s+(mg|mcg|ug|ml|gm|g|iu|tab|cap)\b',
    caseSensitive: false,
  );
  static final RegExp _punctuationSeparatorPattern = RegExp(
    r'[^\p{L}\p{N}.]+',
    unicode: true,
  );
  static final RegExp _edgeDotPattern = RegExp(r'^\.+|\.+$');
  static final RegExp _multiSpacePattern = RegExp(r'\s+');

  /// Common template/boilerplate words shared across unrelated prescriptions.
  /// Stripping these prevents false duplicates from two different patients
  /// sharing generic words like "Tab", "mg", "After Food", or "Clinic".
  static const Set<String> _boilerplateTokens = <String>{
    'tab',
    'tabs',
    'tablet',
    'tablets',
    'cap',
    'caps',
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
    'dr',
    'mr',
    'mrs',
    'ms',
    'miss',
    'name',
    'age',
    'sex',
    'gender',
    'male',
    'female',
    'date',
    'time',
    'mg',
    'mcg',
    'ug',
    'ml',
    'gm',
    'kg',
    'iu',
    'od',
    'bd',
    'tds',
    'tid',
    'qid',
    'hs',
    'sos',
    'stat',
    'prn',
    'bf',
    'af',
    'pc',
    'ac',
    'before',
    'after',
    'food',
    'meal',
    'meals',
    'morning',
    'evening',
    'night',
    'noon',
    'day',
    'days',
    'week',
    'weeks',
    'month',
    'months',
    'for',
    'the',
    'and',
    'with',
    'without',
    'take',
    'once',
    'twice',
    'thrice',
    'daily',
    'every',
    'hour',
    'hours',
    'hospital',
    'clinic',
    'medical',
    'centre',
    'center',
    'pharmacy',
    'laboratory',
    'lab',
    'report',
    'prescription',
    'patient',
    'doctor',
    'physician',
    'signature',
    'sign',
    'phone',
    'mob',
    'mobile',
    'tel',
    'address',
    'no',
    'id',
    'ref',
    'page',
    'total',
    'normal',
    'range',
    'unit',
    'units',
    'result',
    'results',
    'value',
    'status',
    'remarks',
    'note',
    'notes',
    'yrs',
    'year',
    'years',
  };

  /// Builds a normalized content signature from raw OCR or extracted text.
  static RecipeContentSignature extractSignature(String? rawText) {
    if (rawText == null || rawText.trim().isEmpty) {
      return RecipeContentSignature.empty;
    }

    final normalizedDates = rawText.toLowerCase().replaceAllMapped(
      _dateSeparatorPattern,
      (match) => '${match.group(1)}${match.group(2)}${match.group(3)}',
    );
    final mergedDosages = normalizedDates.replaceAllMapped(
      _dosageMergePattern,
      (match) => '${match.group(1)}${match.group(2)}',
    );

    final rawTokens = mergedDosages
        .replaceAll(_punctuationSeparatorPattern, ' ')
        .replaceAll(_multiSpacePattern, ' ')
        .trim()
        .split(' ');

    final allTokens = <String>{};
    final distinctiveTokens = <String>{};

    for (final raw in rawTokens) {
      final cleaned = raw.replaceAll(_edgeDotPattern, '').trim();
      if (cleaned.isEmpty) continue;

      final hasDigit = cleaned.contains(RegExp(r'\d'));
      // Ignore single-character non-numeric OCR artifacts ('a', 'l', '.').
      if (cleaned.length < 2 && !hasDigit) continue;
      // Ignore single-digit fragments unless merged with a unit ('500mg').
      if (cleaned.length == 1 && hasDigit) continue;

      allTokens.add(cleaned);
      if (!_boilerplateTokens.contains(cleaned)) {
        distinctiveTokens.add(cleaned);
      }
    }

    if (allTokens.isEmpty) {
      return RecipeContentSignature.empty;
    }

    final canonicalTokens =
        (distinctiveTokens.isNotEmpty ? distinctiveTokens : allTokens).toList()
          ..sort();
    final normalizedText = canonicalTokens.join(' ');
    final contentHash = canonicalTokens.length >= 2
        ? sha256.convert(utf8.encode(normalizedText)).toString()
        : null;

    return RecipeContentSignature(
      normalizedText: normalizedText,
      contentHash: contentHash,
      distinctiveTokens: distinctiveTokens,
      allTokens: allTokens,
    );
  }

  /// Synthesizes a searchable fallback signature from an already-analyzed
  /// [AiAnalysisModel] so pre-v4 SQLite reports without stored OCR text can
  /// still be matched against new camera captures before calling Gemini AI.
  static RecipeContentSignature buildSignatureFromAnalysis(
    AiAnalysisModel analysis,
  ) {
    final buffer = StringBuffer();
    final patient = analysis.patientInformation;
    if (patient != null) {
      buffer
        ..write(' ')
        ..write(patient.name ?? '')
        ..write(' ')
        ..write(patient.age ?? '')
        ..write(' ')
        ..write(patient.visitDate ?? '')
        ..write(' ')
        ..write(patient.doctorName ?? '')
        ..write(' ')
        ..write(patient.facility ?? '');
    }

    for (final med in analysis.medicines) {
      buffer
        ..write(' ')
        ..write(med.name)
        ..write(' ')
        ..write(med.dosage ?? '')
        ..write(' ')
        ..write(med.frequency ?? '')
        ..write(' ')
        ..write(med.duration ?? '');
    }

    for (final test in analysis.testResults) {
      buffer
        ..write(' ')
        ..write(test.testName)
        ..write(' ')
        ..write(test.value)
        ..write(' ')
        ..write(test.unit ?? '');
    }

    for (final finding in analysis.medicalFindings) {
      buffer
        ..write(' ')
        ..write(finding);
    }

    final structuredSig = extractSignature(buffer.toString());
    if (structuredSig.hasReliableText) {
      return structuredSig;
    }

    buffer
      ..write(' ')
      ..write(analysis.documentSummary);
    return extractSignature(buffer.toString());
  }

  /// Convenience wrapper for extracting fallback signature from a stored report.
  static RecipeContentSignature buildSignatureFromReport(
    MedicalReportModel report,
  ) {
    return buildSignatureFromAnalysis(report.analysis);
  }

  /// Returns true when two extracted recipe signatures represent the same
  /// medical document despite crop, angle, resolution, lighting, or minor OCR typos.
  static bool areSameRecipeContent(
    RecipeContentSignature candidate,
    RecipeContentSignature existing,
  ) {
    if (candidate.contentHash != null &&
        existing.contentHash != null &&
        candidate.contentHash == existing.contentHash) {
      return true;
    }

    final dA = candidate.distinctiveTokens;
    final dB = existing.distinctiveTokens;

    if (dA.length >= 3 && dB.length >= 3) {
      final matched = _countFuzzyTokenMatches(dA, dB);
      final minLen = math.min(dA.length, dB.length);
      final unionLen = dA.length + dB.length - matched;
      final overlap = matched / minLen;
      final jaccard = unionLen > 0 ? matched / unionLen : 0.0;

      if (matched >= 5 && overlap >= 0.65 && jaccard >= 0.42) {
        return true;
      }
      if (matched >= 3 && overlap >= 0.72 && jaccard >= 0.45) {
        return true;
      }
      return false;
    }

    // Fallback when prescriptions have minimal non-boilerplate vocabulary.
    final allA = candidate.allTokens;
    final allB = existing.allTokens;
    if (allA.length >= 4 && allB.length >= 4) {
      final matched = _countFuzzyTokenMatches(allA, allB);
      final minLen = math.min(allA.length, allB.length);
      final unionLen = allA.length + allB.length - matched;
      final overlap = matched / minLen;
      final jaccard = unionLen > 0 ? matched / unionLen : 0.0;
      return matched >= 4 && overlap >= 0.80 && jaccard >= 0.60;
    }

    return false;
  }

  /// Returns true when both signatures have substantial extracted OCR text
  /// that clearly describes DIFFERENT documents, preventing false matches from
  /// shared clinic letterhead visual layouts.
  static bool areContentsConflicting(
    RecipeContentSignature candidate,
    RecipeContentSignature existing,
  ) {
    if (candidate.distinctiveTokens.length < 4 ||
        existing.distinctiveTokens.length < 4) {
      return false;
    }
    final matched = _countFuzzyTokenMatches(
      candidate.distinctiveTokens,
      existing.distinctiveTokens,
    );
    final minLen = math.min(
      candidate.distinctiveTokens.length,
      existing.distinctiveTokens.length,
    );
    return (matched / minLen) < 0.42;
  }

  static int _countFuzzyTokenMatches(Set<String> setA, Set<String> setB) {
    final listA = setA.toList(growable: false);
    final listB = setB.toList(growable: false);
    final usedB = <int>{};
    var matches = 0;

    // Pass 1: exact matches first so greedy 1-to-1 pairing stays optimal.
    final unmatchedA = <String>[];
    for (final tokenA in listA) {
      var foundExact = false;
      for (var j = 0; j < listB.length; j++) {
        if (!usedB.contains(j) && tokenA == listB[j]) {
          usedB.add(j);
          matches++;
          foundExact = true;
          break;
        }
      }
      if (!foundExact) {
        unmatchedA.add(tokenA);
      }
    }

    // Pass 2: typo/OCR-tolerant 1-edit match for longer alpha words (length >= 5)
    // without relaxing numeric dosages or short drug codes.
    for (final tokenA in unmatchedA) {
      if (tokenA.length < 5 || _isPurelyNumeric(tokenA)) continue;
      for (var j = 0; j < listB.length; j++) {
        if (usedB.contains(j)) continue;
        final tokenB = listB[j];
        if (tokenB.length < 5 || _isPurelyNumeric(tokenB)) continue;
        if ((tokenA.length - tokenB.length).abs() > 1) continue;
        if (_levenshteinAtMostOne(tokenA, tokenB)) {
          usedB.add(j);
          matches++;
          break;
        }
      }
    }

    return matches;
  }

  static bool _isPurelyNumeric(String value) {
    return RegExp(r'^\d+(?:\.\d+)?$').hasMatch(value);
  }

  static bool _levenshteinAtMostOne(String a, String b) {
    if (a == b) return true;
    final lenA = a.length;
    final lenB = b.length;
    if ((lenA - lenB).abs() > 1) return false;

    if (lenA == lenB) {
      var diffs = 0;
      for (var i = 0; i < lenA; i++) {
        if (a.codeUnitAt(i) != b.codeUnitAt(i)) {
          diffs++;
          if (diffs > 1) return false;
        }
      }
      return diffs <= 1;
    }

    final shorter = lenA < lenB ? a : b;
    final longer = lenA < lenB ? b : a;
    var i = 0;
    var j = 0;
    var skipped = false;
    while (i < shorter.length && j < longer.length) {
      if (shorter.codeUnitAt(i) == longer.codeUnitAt(j)) {
        i++;
        j++;
      } else {
        if (skipped) return false;
        skipped = true;
        j++;
      }
    }
    return true;
  }
}
