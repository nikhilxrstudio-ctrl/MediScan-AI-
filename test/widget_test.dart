import 'dart:io';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:mediscan_ai/app/theme/app_theme.dart';
import 'package:mediscan_ai/common/enums/document_type.dart';
import 'package:mediscan_ai/common/enums/report_language.dart';
import 'package:mediscan_ai/common/widgets/common_button.dart';
import 'package:mediscan_ai/core/constants/api_constants.dart';
import 'package:mediscan_ai/core/constants/app_constants.dart';
import 'package:mediscan_ai/core/constants/medical_analysis_prompt.dart';
import 'package:mediscan_ai/core/database/database_constants.dart';
import 'package:mediscan_ai/core/database/database_migrations.dart';
import 'package:mediscan_ai/core/network/api_exceptions.dart';
import 'package:mediscan_ai/core/utils/duplicate_matcher.dart';
import 'package:mediscan_ai/core/utils/file_utils.dart';
import 'package:mediscan_ai/core/utils/image_hash_utils.dart';
import 'package:mediscan_ai/core/utils/recipe_fingerprint_utils.dart';
import 'package:mediscan_ai/data/models/ai_analysis_model.dart';
import 'package:mediscan_ai/data/models/medical_report_model.dart';
import 'package:mediscan_ai/data/services/document_extraction_service.dart';

void main() {
  test('FileUtils resolves image and PDF MIME types accurately', () {
    expect(FileUtils.extractExtension('report.PDF'), 'pdf');
    expect(FileUtils.resolveMimeType('scan.jpg'), 'image/jpeg');
    expect(FileUtils.resolveMimeType('lab.pdf'), 'application/pdf');
    expect(FileUtils.isSupportedExtension('rx.png'), isTrue);
    expect(FileUtils.isSupportedExtension('lab.pdf'), isTrue);
    expect(FileUtils.isSupportedExtension('archive.zip'), isFalse);
  });

  test('Gemini endpoint and centralized medical prompt are configured', () {
    expect(
      ApiConstants.geminiBaseUrl,
      'https://generativelanguage.googleapis.com',
    );
    expect(
      ApiConstants.generateContentPath('gemini-3.5-flash-lite'),
      '/v1beta/models/gemini-3.5-flash-lite:generateContent',
    );
    expect(
      MedicalAnalysisPrompt.analyzeDocumentPrompt,
      contains('patient_information'),
    );
    expect(
      MedicalAnalysisPrompt.analyzeDocumentPrompt,
      contains('doctor_consultation_questions'),
    );

    final gujaratiPrompt = MedicalAnalysisPrompt.buildAnalyzePrompt(
      ReportLanguage.gujarati,
    );
    expect(gujaratiPrompt, contains('Gujarati (ગુજરાતી)'));
    expect(ReportLanguage.fromCode('gu'), ReportLanguage.gujarati);
    expect(ReportLanguage.fromCode('unknown'), ReportLanguage.english);
  });

  test('AiAnalysisModel parses structured Gemini JSON and detects empty data', () {
    const emptyAnalysis = AiAnalysisModel();
    expect(emptyAnalysis.isEmptyAnalysis, isTrue);

    final parsed = AiAnalysisModel.fromJson(<String, dynamic>{
      'document_type': 'prescription',
      'document_summary': 'Outpatient antibiotic prescription.',
      'patient_information': <String, dynamic>{
        'name': 'Alex Doe',
        'age': '32',
      },
      'medicines': <Map<String, dynamic>>[
        <String, dynamic>{
          'name': 'Amoxicillin',
          'dosage': '500 mg',
          'frequency': 'Twice daily',
          'duration': '7 days',
          'general_usage': 'Treats bacterial infections.',
          'common_side_effects': 'Mild stomach upset.',
          'precautions': 'Complete full course.',
          'is_high_risk': true,
          'harm_warning': 'May trigger severe allergic reactions or kidney strain.',
        },
      ],
      'medical_findings': <String>['Bacterial throat infection'],
      'test_results': const <Map<String, dynamic>>[],
      'precautions': <String>['Stay hydrated.'],
      'unclear_information': const <String>[],
      'doctor_consultation_questions': <String>[
        'Should I follow up if fever continues?',
      ],
    });

    expect(parsed.isEmptyAnalysis, isFalse);
    expect(parsed.documentType, DocumentType.prescription);
    expect(parsed.patientInformation?.name, 'Alex Doe');
    expect(parsed.medicines.single.generalUsage, 'Treats bacterial infections.');
    expect(parsed.medicines.single.hasBodyHarmAlert, isTrue);

    final report = MedicalReportModel(
      id: 'id-1',
      fileName: 'scaled_6b955db8-e725-46d4-a38f-4dfd8b13b781.jpg',
      mimeType: 'image/jpeg',
      createdAt: DateTime(2026, 12, 2),
      analysis: parsed,
    );
    expect(report.displayTitle, 'Prescription Report');
    expect(report.hasRiskAlerts, isTrue);
    expect(report.totalRiskCount, 1);
    expect(report.riskIndicatorLabel, '1 Risk Alert');
  });

  test('ApiException maps Gemini 429 rate limit responses to QuotaExceededException', () {
    final dioError = DioException(
      requestOptions: RequestOptions(path: '/v1beta/models/gemini-3.5-flash-lite:generateContent'),
      type: DioExceptionType.badResponse,
      response: Response<Map<String, dynamic>>(
        requestOptions: RequestOptions(path: '/v1beta/models/gemini-3.5-flash-lite:generateContent'),
        statusCode: 429,
        data: <String, dynamic>{
          'error': <String, dynamic>{
            'code': 429,
            'message': 'Quota exceeded.',
            'status': 'RESOURCE_EXHAUSTED',
          },
        },
      ),
    );

    final mapped = ApiException.fromDioException(dioError);
    expect(mapped, isA<QuotaExceededException>());
  });

  test('SQLite schema constants and v1..v4 migrations are configured', () {
    expect(DatabaseConstants.databaseVersion, 4);
    final v1 = DatabaseMigrations.migrations[1];
    final v2 = DatabaseMigrations.migrations[2];
    final v3 = DatabaseMigrations.migrations[3];
    final v4 = DatabaseMigrations.migrations[4];
    expect(v1, isNotNull);
    expect(v1!.length, 6);
    expect(
      v1.any((sql) => sql.contains(DatabaseConstants.medicalReportsTable)),
      isTrue,
    );
    expect(
      v1.any((sql) => sql.contains('ON DELETE CASCADE')),
      isTrue,
    );
    expect(v2, isNotNull);
    expect(
      v2!.any((sql) => sql.contains(ReportColumns.fileHash)),
      isTrue,
    );
    expect(v3, isNotNull);
    expect(
      v3!.any((sql) => sql.contains(ReportColumns.imageHash)),
      isTrue,
    );
    expect(v4, isNotNull);
    expect(
      v4!.any((sql) => sql.contains(ReportColumns.extractedText)),
      isTrue,
    );
    expect(
      v4.any((sql) => sql.contains(ReportColumns.contentFingerprint)),
      isTrue,
    );
    expect(
      v4.any((sql) => sql.contains(ReportColumns.regionImageHash)),
      isTrue,
    );
  });

  test('ImageHashUtils and DuplicateMatcher detect retaken duplicate documents', () {
    expect(
      ImageHashUtils.hammingDistance(
        '0000000000000000:0000000000000000',
        '0000000000000003:0000000000000003',
      ),
      2,
    );
    expect(
      ImageHashUtils.areVisuallySimilar(
        '0000000000000000:0000000000000000',
        '000000000000000f:000000000000000f',
      ),
      isTrue,
    );
    expect(
      ImageHashUtils.areVisuallySimilar(
        '0000000000000000:0000000000000000',
        'ffffffffffffffff:ffffffffffffffff',
      ),
      isFalse,
    );

    final scan1 = AiAnalysisModel.fromJson(<String, dynamic>{
      'document_type': 'prescription',
      'patient_information': <String, dynamic>{'name': 'Manimohan'},
      'medicines': <Map<String, dynamic>>[
        <String, dynamic>{'name': 'Tab Salact', 'dosage': '1 mg'},
        <String, dynamic>{'name': 'Tab Dytor', 'dosage': '10 mg'},
      ],
    });
    final scan2Retake = AiAnalysisModel.fromJson(<String, dynamic>{
      'document_type': 'prescription',
      'patient_information': <String, dynamic>{'name': 'મણિમોહન'},
      'medicines': <Map<String, dynamic>>[
        <String, dynamic>{'name': 'Tab. Salact 1 mg', 'dosage': '1mg'},
        <String, dynamic>{'name': 'Dytor', 'dosage': '10 mg'},
      ],
    });
    final differentRx = AiAnalysisModel.fromJson(<String, dynamic>{
      'document_type': 'prescription',
      'patient_information': <String, dynamic>{'name': 'Suresh'},
      'medicines': <Map<String, dynamic>>[
        <String, dynamic>{'name': 'Tab Amoxicillin', 'dosage': '500 mg'},
        <String, dynamic>{'name': 'Tab Paracetamol', 'dosage': '650 mg'},
      ],
    });

    expect(DuplicateMatcher.isSameClinicalDocument(scan2Retake, scan1), isTrue);
    expect(DuplicateMatcher.isSameClinicalDocument(differentRx, scan1), isFalse);
  });

  test('RecipeFingerprintUtils detects retaken recipes despite crop/OCR drift and rejects distinct recipes', () {
    const recipeAScan1 = '''
      Apollo Care Clinic
      Dr. Mehta
      Patient: Rahul Patel  Age: 34  Date: 12/05/2026
      Rx
      1. Tab. Amoxicillin 500 mg  BD x 5 days
      2. Tab. Dytor 10 mg  OD After food
      3. Tab. Salact 1 mg  HS
    ''';

    // Simulates cropped retake with different resolution/lighting & minor OCR drift.
    const recipeAScan2CroppedRetake = '''
      Apollo Care Clinic
      Rahul Patel   12-05-2026
      Tab Amoxicilin 500mg
      Tab Dytor 10mg
      Tab Salact 1mg
    ''';

    // Different patient and different medicines from the same clinic header.
    const recipeBDifferentRx = '''
      Apollo Care Clinic
      Dr. Mehta
      Patient: Suresh Nair  Age: 45  Date: 19/05/2026
      Rx
      1. Tab. Azithromycin 500 mg  OD x 3 days
      2. Cap. Pantoprazole 40 mg  Before food
      3. Tab. Montair LC 10 mg  HS
    ''';

    final sigA1 = RecipeFingerprintUtils.extractSignature(recipeAScan1);
    final sigA2 = RecipeFingerprintUtils.extractSignature(recipeAScan2CroppedRetake);
    final sigB = RecipeFingerprintUtils.extractSignature(recipeBDifferentRx);

    expect(sigA1.hasReliableText, isTrue);
    expect(sigA2.hasReliableText, isTrue);
    expect(sigB.hasReliableText, isTrue);

    expect(RecipeFingerprintUtils.areSameRecipeContent(sigA1, sigA2), isTrue);
    expect(RecipeFingerprintUtils.areSameRecipeContent(sigA1, sigB), isFalse);
    expect(RecipeFingerprintUtils.areContentsConflicting(sigA1, sigB), isTrue);

    // Verify structured analysis fallback matches cropped OCR retake as well.
    final structuredA = AiAnalysisModel.fromJson(<String, dynamic>{
      'document_type': 'prescription',
      'patient_information': <String, dynamic>{
        'name': 'Rahul Patel',
        'doctor_name': 'Dr. Mehta',
        'facility': 'Apollo Care Clinic',
        'visit_date': '12/05/2026',
      },
      'medicines': <Map<String, dynamic>>[
        <String, dynamic>{'name': 'Amoxicillin', 'dosage': '500 mg'},
        <String, dynamic>{'name': 'Dytor', 'dosage': '10 mg'},
        <String, dynamic>{'name': 'Salact', 'dosage': '1 mg'},
      ],
    });
    final structuredSig = RecipeFingerprintUtils.buildSignatureFromAnalysis(
      structuredA,
    );
    expect(
      RecipeFingerprintUtils.areSameRecipeContent(sigA2, structuredSig),
      isTrue,
    );
  });

  test('DocumentExtractionService crops recipe region and ignores surrounding background & resolution', () {
    Uint8List buildSyntheticCapture({
      required int width,
      required int height,
      required int bgLum,
      required int docLeft,
      required int docTop,
      required int docRight,
      required int docBottom,
      required bool alternativePattern,
    }) {
      final image = img.Image(width: width, height: height);
      for (var y = 0; y < height; y++) {
        for (var x = 0; x < width; x++) {
          image.setPixelRgb(x, y, bgLum, bgLum, bgLum);
        }
      }
      // White prescription sheet inside camera frame.
      for (var y = docTop; y < docBottom; y++) {
        for (var x = docLeft; x < docRight; x++) {
          image.setPixelRgb(x, y, 235, 235, 235);
        }
      }
      // Draw deterministic prescription header + ink bars inside recipe bounds.
      final docW = docRight - docLeft;
      final docH = docBottom - docTop;
      final barStartX = docLeft + (docW * 0.12).round();
      final barEndX = docLeft + (docW * 0.85).round();
      final rowOffsets = alternativePattern
          ? const <double>[0.18, 0.35, 0.65, 0.82]
          : const <double>[0.15, 0.28, 0.45, 0.60, 0.78];

      for (var i = 0; i < rowOffsets.length; i++) {
        final y0 = docTop + (docH * rowOffsets[i]).round();
        final y1 = y0 + (docH * 0.06).round().clamp(3, 18);
        final x1 = alternativePattern && i.isOdd
            ? docLeft + (docW * 0.45).round()
            : barEndX;
        for (var y = y0; y < y1 && y < docBottom; y++) {
          for (var x = barStartX; x < x1 && x < docRight; x++) {
            image.setPixelRgb(x, y, 35, 35, 35);
          }
        }
      }
      return Uint8List.fromList(img.encodePng(image));
    }

    // Wide high-res camera frame on a dark table + detected recipe text box.
    final shot1 = buildSyntheticCapture(
      width: 640,
      height: 480,
      bgLum: 30,
      docLeft: 140,
      docTop: 70,
      docRight: 500,
      docBottom: 410,
      alternativePattern: false,
    );
    // Closer cropped lower-res shot on a brighter table surface.
    final shot2 = buildSyntheticCapture(
      width: 360,
      height: 300,
      bgLum: 95,
      docLeft: 24,
      docTop: 20,
      docRight: 336,
      docBottom: 280,
      alternativePattern: false,
    );
    // Genuinely different recipe pattern inside a similar white sheet.
    final differentShot = buildSyntheticCapture(
      width: 360,
      height: 300,
      bgLum: 95,
      docLeft: 24,
      docTop: 20,
      docRight: 336,
      docBottom: 280,
      alternativePattern: true,
    );

    final hash1 = DocumentExtractionService.computeCroppedRegionHashFromBytes(
      shot1,
      textBoxes: const <List<double>>[
        <double>[140, 70, 500, 410],
      ],
    );
    final hash2 = DocumentExtractionService.computeCroppedRegionHashFromBytes(
      shot2,
      textBoxes: const <List<double>>[
        <double>[24, 20, 336, 280],
      ],
    );
    final hashDiff =
        DocumentExtractionService.computeCroppedRegionHashFromBytes(
          differentShot,
          textBoxes: const <List<double>>[
            <double>[24, 20, 336, 280],
          ],
        );

    expect(hash1, isNotNull);
    expect(hash2, isNotNull);
    expect(hashDiff, isNotNull);
    expect(
      ImageHashUtils.hammingDistance(hash1!, hash2!),
      lessThanOrEqualTo(ImageHashUtils.regionSimilarityThreshold),
    );
    expect(
      ImageHashUtils.hammingDistance(hash1, hashDiff!),
      greaterThan(8),
    );
  });

  test('FileUtils.computeSha256 produces deterministic hashes for duplicate checks', () async {
    final tempDir = await Directory.systemTemp.createTemp('mediscan_hash_');
    try {
      final fileA = File('${tempDir.path}/a.txt')..writeAsStringSync('rx-data');
      final fileB = File('${tempDir.path}/b.txt')..writeAsStringSync('rx-data');
      final fileC = File('${tempDir.path}/c.txt')..writeAsStringSync('other');

      final hashA = await FileUtils.computeSha256(fileA.path);
      final hashB = await FileUtils.computeSha256(fileB.path);
      final hashC = await FileUtils.computeSha256(fileC.path);

      expect(hashA, equals(hashB));
      expect(hashA, isNot(equals(hashC)));
    } finally {
      await tempDir.delete(recursive: true);
    }
  });

  testWidgets('CommonButton renders under ScreenUtilInit', (tester) async {
    await tester.pumpWidget(
      ScreenUtilInit(
        designSize: AppConstants.designSize,
        builder: (_, _) => MaterialApp(
          theme: AppTheme.lightTheme,
          home: Scaffold(
            body: CommonButton(
              title: 'Upload Medical Report',
              onPressed: () {},
            ),
          ),
        ),
      ),
    );

    expect(find.text('Upload Medical Report'), findsOneWidget);
  });
}
