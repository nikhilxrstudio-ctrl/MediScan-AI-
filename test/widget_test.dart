import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart' hide Response;
import 'package:image/image.dart' as img;
import 'package:mediscan_ai/app/theme/app_theme.dart';
import 'package:mediscan_ai/common/enums/app_status.dart';
import 'package:mediscan_ai/common/enums/document_type.dart';
import 'package:mediscan_ai/common/enums/report_language.dart';
import 'package:mediscan_ai/common/enums/upload_scan_mode.dart';
import 'package:mediscan_ai/common/widgets/common_bottom_sheet.dart';
import 'package:mediscan_ai/common/widgets/common_button.dart';
import 'package:mediscan_ai/common/widgets/common_card.dart';
import 'package:mediscan_ai/core/config/ai_config.dart';
import 'package:mediscan_ai/core/config/stripe_config.dart';
import 'package:mediscan_ai/core/constants/api_constants.dart';
import 'package:mediscan_ai/core/constants/app_constants.dart';
import 'package:mediscan_ai/core/constants/medical_analysis_prompt.dart';
import 'package:mediscan_ai/core/database/database_constants.dart';
import 'package:mediscan_ai/core/database/database_migrations.dart';
import 'package:mediscan_ai/core/network/api_client.dart';
import 'package:mediscan_ai/core/network/api_exceptions.dart';
import 'package:mediscan_ai/core/services/app_update_service.dart';
import 'package:mediscan_ai/core/services/device_action_service.dart';
import 'package:mediscan_ai/core/services/notification_service.dart';
import 'package:mediscan_ai/core/services/storage_service.dart';
import 'package:mediscan_ai/core/utils/checkup_date_utils.dart';
import 'package:mediscan_ai/core/utils/duplicate_matcher.dart';
import 'package:mediscan_ai/core/utils/file_utils.dart';
import 'package:mediscan_ai/core/utils/image_hash_utils.dart';
import 'package:mediscan_ai/core/utils/recipe_fingerprint_utils.dart';
import 'package:mediscan_ai/core/utils/validators.dart';
import 'package:mediscan_ai/data/models/ai_analysis_model.dart';
import 'package:mediscan_ai/data/models/app_update_info.dart';
import 'package:mediscan_ai/data/models/daily_usage_quota.dart';
import 'package:mediscan_ai/data/models/medical_report_model.dart';
import 'package:mediscan_ai/data/models/medicine_model.dart';
import 'package:mediscan_ai/data/models/patient_information_model.dart';
import 'package:mediscan_ai/data/repositories/medical_report_repository.dart';
import 'package:mediscan_ai/data/services/ai_service.dart';
import 'package:mediscan_ai/data/services/document_extraction_service.dart';
import 'package:mediscan_ai/data/services/stripe_payment_service.dart';
import 'package:mediscan_ai/features/analysis/controllers/analysis_controller.dart';
import 'package:mediscan_ai/features/analysis/views/widgets/analysis_bottom_action_bar.dart';
import 'package:mediscan_ai/features/analysis/views/widgets/analysis_medicines_section.dart';
import 'package:mediscan_ai/features/history/views/widgets/delete_report_bottom_sheet.dart';
import 'package:mediscan_ai/features/history/views/widgets/history_report_tile.dart';
import 'package:mediscan_ai/features/home/controllers/home_controller.dart';
import 'package:mediscan_ai/features/home/views/widgets/home_recent_reports_section.dart';
import 'package:mediscan_ai/features/notification_permission/controllers/notification_permission_controller.dart';
import 'package:mediscan_ai/features/notification_permission/views/notification_permission_screen.dart';
import 'package:mediscan_ai/features/onboarding/controllers/onboarding_controller.dart';
import 'package:mediscan_ai/features/onboarding/views/onboarding_screen.dart';
import 'package:mediscan_ai/features/paywall/controllers/active_plan_controller.dart';
import 'package:mediscan_ai/features/paywall/controllers/paywall_controller.dart';
import 'package:mediscan_ai/features/paywall/views/active_plan_screen.dart';
import 'package:mediscan_ai/features/paywall/views/paywall_screen.dart';
import 'package:mediscan_ai/features/settings/controllers/settings_controller.dart';
import 'package:mediscan_ai/features/settings/views/widgets/app_update_bottom_sheet.dart';
import 'package:mediscan_ai/features/settings/views/widgets/settings_active_plan_card.dart';
import 'package:mediscan_ai/features/settings/views/widgets/settings_daily_usage_card.dart';
import 'package:mediscan_ai/features/settings/views/widgets/settings_notification_card.dart';
import 'package:mediscan_ai/features/settings/views/widgets/settings_paywall_card.dart';
import 'package:mediscan_ai/features/settings/views/widgets/settings_update_card.dart';
import 'package:mediscan_ai/features/splash/views/splash_screen.dart';
import 'package:mediscan_ai/features/upload/controllers/upload_controller.dart';
import 'package:mediscan_ai/features/upload/views/upload_screen.dart';
import 'package:mediscan_ai/features/upload/views/widgets/daily_scan_limit_bottom_sheet.dart';
import 'package:mediscan_ai/features/upload/views/widgets/medicine_sides_picker.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:shared_preferences/shared_preferences.dart';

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
    expect(report.displayTitle, 'Amoxicillin Prescription');
    expect(report.hasRiskAlerts, isTrue);
    expect(report.totalRiskCount, 1);
    expect(report.riskIndicatorLabel, '1 Risk Alert');
    expect(report.riskBadgeLabel, '1 Risk');

    final titledReport = MedicalReportModel(
      id: 'id-2',
      fileName: 'scaled_6b955db8.jpg',
      mimeType: 'image/jpeg',
      createdAt: DateTime(2026, 12, 2),
      analysis: const AiAnalysisModel(
        documentType: DocumentType.prescription,
        reportTitle: 'Throat Infection Rx',
        documentSummary: 'Antibiotic treatment.',
      ),
    );
    expect(titledReport.displayTitle, 'Throat Infection Rx');

    final fallbackReport = MedicalReportModel(
      id: 'id-3',
      fileName: 'scaled_6b955db8-e725-46d4-a38f-4dfd8b13b781.jpg',
      mimeType: 'image/jpeg',
      createdAt: DateTime(2026, 12, 2),
      analysis: const AiAnalysisModel(documentType: DocumentType.prescription),
    );
    expect(fallbackReport.displayTitle, 'Prescription Report');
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

  test('SQLite schema constants and v1..v7 migrations are configured', () {
    expect(DatabaseConstants.databaseVersion, 7);
    final v1 = DatabaseMigrations.migrations[1];
    final v2 = DatabaseMigrations.migrations[2];
    final v3 = DatabaseMigrations.migrations[3];
    final v4 = DatabaseMigrations.migrations[4];
    final v5 = DatabaseMigrations.migrations[5];
    final v6 = DatabaseMigrations.migrations[6];
    final v7 = DatabaseMigrations.migrations[7];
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
    expect(v5, isNotNull);
    expect(
      v5!.any((sql) => sql.contains(ReportColumns.nextCheckupDate)),
      isTrue,
    );
    expect(
      v5.any((sql) => sql.contains(ReportColumns.contactNumber)),
      isTrue,
    );
    expect(v6, isNotNull);
    expect(
      v6!.any((sql) => sql.contains(ReportColumns.reportTitle)),
      isTrue,
    );
    expect(v7, isNotNull);
    expect(
      v7!.any((sql) => sql.contains(MedicineColumns.purpose)),
      isTrue,
    );
    expect(
      v7.any((sql) => sql.contains(MedicineColumns.treatedIssues)),
      isTrue,
    );
    expect(
      v7.any((sql) => sql.contains(MedicineColumns.howToUse)),
      isTrue,
    );
    expect(
      v7.any((sql) => sql.contains(MedicineColumns.applicationArea)),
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

  test('OnboardingController navigates 3 steps forward/back and invokes finish callback', () async {
    var proceededToPermission = false;
    final controller = OnboardingController(
      onNavigateNext: () => proceededToPermission = true,
    );
    controller.onInit();

    expect(controller.isFirstStep, isTrue);
    expect(controller.isLastStep, isFalse);

    controller.nextStep();
    expect(controller.currentStep.value, 1);

    await controller.selectLanguage(ReportLanguage.gujarati);
    expect(controller.selectedLanguage.value, ReportLanguage.gujarati);

    controller.previousStep();
    expect(controller.currentStep.value, 0);

    controller.nextStep();
    controller.nextStep();
    expect(controller.isLastStep, isTrue);
    expect(proceededToPermission, isFalse);

    controller.nextStep();
    expect(proceededToPermission, isTrue);
    controller.onClose();
  });

  testWidgets('NotificationPermissionController handles prompt, denied, permanentlyDenied, and resumed granted states', (tester) async {
    var osStatus = PermissionStatus.denied;
    var openedSettings = false;
    var completed = false;

    final controller = NotificationPermissionController(
      readStatus: () async => osStatus,
      requestStatus: () async => osStatus,
      openSettings: () async {
        openedSettings = true;
        return true;
      },
      onCompleteNavigation: () => completed = true,
    );
    controller.onInit();
    await tester.pump();

    expect(controller.uiState.value, NotificationPermissionUiState.prompt);

    // 1. User denies once -> temporary denied state.
    await controller.handlePrimaryAction();
    expect(controller.uiState.value, NotificationPermissionUiState.denied);
    expect(completed, isFalse);

    // 2. User denies permanently -> permanentlyDenied state with Open App Settings action.
    osStatus = PermissionStatus.permanentlyDenied;
    await controller.handlePrimaryAction();
    expect(
      controller.uiState.value,
      NotificationPermissionUiState.permanentlyDenied,
    );

    await controller.handlePrimaryAction();
    expect(openedSettings, isTrue);

    // 3. User enables notifications in system Settings and resumes the app.
    osStatus = PermissionStatus.granted;
    controller.didChangeAppLifecycleState(AppLifecycleState.resumed);
    await tester.pump();
    expect(controller.uiState.value, NotificationPermissionUiState.granted);

    await controller.handlePrimaryAction();
    expect(completed, isTrue);
    controller.onClose();
  });

  testWidgets('OnboardingScreen & NotificationPermissionScreen render clean UI', (tester) async {
    Get.testMode = true;
    final onboardingController = Get.put(OnboardingController());

    await tester.pumpWidget(
      ScreenUtilInit(
        designSize: AppConstants.designSize,
        builder: (_, _) => GetMaterialApp(
          theme: AppTheme.lightTheme,
          home: const OnboardingScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(AnimatedFractionallySizedBox), findsNWidgets(3));
    expect(find.text('Step 1 of 3'), findsNothing);
    expect(find.text('Skip'), findsNothing);
    expect(find.text('Smart Medical Scan'), findsOneWidget);
    expect(find.text('Next'), findsOneWidget);

    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();
    expect(find.text('Report Language'), findsOneWidget);

    final permissionController = Get.put(
      NotificationPermissionController(
        readStatus: () async => PermissionStatus.denied,
        requestStatus: () async => PermissionStatus.denied,
      ),
    );

    await tester.pumpWidget(
      ScreenUtilInit(
        designSize: AppConstants.designSize,
        builder: (_, _) => GetMaterialApp(
          theme: AppTheme.lightTheme,
          home: const NotificationPermissionScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Allow Notifications'), findsOneWidget);
    expect(find.text('Not Now'), findsOneWidget);

    onboardingController.onClose();
    permissionController.onClose();
    Get.reset();
  });

  testWidgets('HomeRecentReportsSection expands empty card inside SliverFillRemaining without overflow', (tester) async {
    await tester.pumpWidget(
      ScreenUtilInit(
        designSize: AppConstants.designSize,
        builder: (_, _) => MaterialApp(
          theme: AppTheme.lightTheme,
          home: Scaffold(
            body: CustomScrollView(
              physics: const NeverScrollableScrollPhysics(),
              slivers: <Widget>[
                SliverFillRemaining(
                  hasScrollBody: false,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      SizedBox(height: 180.h),
                      Expanded(
                        child: HomeRecentReportsSection(
                          status: AppStatus.empty,
                          reports: const <MedicalReportModel>[],
                          errorMessage: '',
                          onRetry: () {},
                          onViewAll: () {},
                          onReportTap: (_) {},
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('No Recent Reports'), findsOneWidget);
    final cardSize = tester.getSize(find.byType(CommonCard));
    expect(cardSize.height, greaterThan(260));
  });

  testWidgets('SettingsController checks OS notification permission live every time and renders SettingsNotificationCard', (tester) async {
    var osStatus = PermissionStatus.denied;
    var openedSettings = false;
    final repo = MedicalReportRepository(
      aiService: AiService(apiClient: ApiClient()),
      documentExtractionService: DocumentExtractionService(),
    );

    final settingsController = SettingsController(
      repository: repo,
      readPermissionStatus: () async => osStatus,
      requestPermissionStatus: () async {
        osStatus = PermissionStatus.granted;
        return osStatus;
      },
      openSettings: () async {
        openedSettings = true;
        return true;
      },
    );
    settingsController.onInit();
    await tester.pump();

    expect(
      settingsController.notificationState.value,
      NotificationPermissionUiState.denied,
    );
    expect(settingsController.isNotificationGranted, isFalse);

    // Tapping when denied invokes the Allow-Notifications sheet callback instead
    // of jumping directly to OS App Info.
    var sheetOpened = false;
    await settingsController.handleNotificationToggle(
      onShowAllowSheet: () => sheetOpened = true,
    );
    expect(sheetOpened, isTrue);
    expect(openedSettings, isFalse);

    // Tapping Allow inside the sheet requests live OS permission directly.
    final granted = await settingsController.requestNotificationPermissionFromSheet();
    expect(granted, isTrue);
    expect(settingsController.isNotificationGranted, isTrue);

    // Turning OFF inside Settings mutes notifications in-app without leaving to App Info.
    await settingsController.handleNotificationToggle();
    expect(settingsController.isNotificationGranted, isFalse);
    expect(settingsController.isMutedInApp.value, isTrue);
    expect(openedSettings, isFalse);

    osStatus = PermissionStatus.permanentlyDenied;
    settingsController.didChangeAppLifecycleState(AppLifecycleState.resumed);
    await tester.pump();
    expect(
      settingsController.notificationState.value,
      NotificationPermissionUiState.permanentlyDenied,
    );

    await tester.pumpWidget(
      ScreenUtilInit(
        designSize: AppConstants.designSize,
        builder: (_, _) => MaterialApp(
          theme: AppTheme.lightTheme,
          home: Scaffold(
            body: SettingsNotificationCard(
              isAllowed: false,
              permissionState: settingsController.notificationState.value,
              isUpdating: false,
              onToggle: () {},
            ),
          ),
        ),
      ),
    );
    expect(find.text('Notification Settings'), findsOneWidget);
    expect(find.text('Allow Notifications'), findsOneWidget);
    expect(
      find.text('Notifications off • Tap to allow'),
      findsOneWidget,
    );

    settingsController.onClose();
  });

  testWidgets('HomeController shows allow-notifications sheet when OS permission is denied on open or resume', (tester) async {
    var osStatus = PermissionStatus.denied;
    final repo = MedicalReportRepository(
      aiService: AiService(apiClient: ApiClient()),
      documentExtractionService: DocumentExtractionService(),
    );

    final homeController = HomeController(
      repository: repo,
      readPermissionStatus: () async => osStatus,
      requestPermissionStatus: () async {
        osStatus = PermissionStatus.granted;
        return osStatus;
      },
    );
    homeController.onInit();

    await homeController.checkNotificationPrompt(isInitialOpen: true);
    expect(homeController.showNotificationPrompt.value, isTrue);

    // User clicks Allow inside the Home bottom sheet -> requests OS permission & enables.
    homeController.showNotificationPrompt.value = false;
    final allowed = await homeController.allowNotificationsFromSheet();
    expect(allowed, isTrue);
    expect(
      homeController.notificationOsState.value,
      NotificationPermissionUiState.granted,
    );

    // User denies notifications in device Settings and returns to the app -> prompts again.
    osStatus = PermissionStatus.denied;
    homeController.didChangeAppLifecycleState(AppLifecycleState.resumed);
    await tester.pump();
    expect(homeController.showNotificationPrompt.value, isTrue);

    homeController.onClose();
  });

  test('CheckupDateUtils and PatientInformationModel parse checkup dates and phone numbers', () {
    expect(
      MedicalAnalysisPrompt.analyzeDocumentPrompt,
      contains('next_checkup_date'),
    );
    expect(
      MedicalAnalysisPrompt.analyzeDocumentPrompt,
      contains('contact_number'),
    );

    final isoDate = CheckupDateUtils.parseCheckupDate('2026-12-15');
    expect(isoDate, DateTime(2026, 12, 15));
    expect(CheckupDateUtils.formatCheckupDate('2026-12-15'), 'Dec 15, 2026');

    final slashDate = CheckupDateUtils.parseCheckupDate('18/12/2026');
    expect(slashDate, DateTime(2026, 12, 18));

    final relativeDate = CheckupDateUtils.parseCheckupDate(
      'After 5 days',
      referenceDate: DateTime(2026, 12, 2),
    );
    expect(relativeDate, DateTime(2026, 12, 7));

    expect(
      CheckupDateUtils.sanitizePhoneNumber('+91 98765-43210'),
      '+919876543210',
    );
    expect(CheckupDateUtils.sanitizePhoneNumber('N/A'), isEmpty);

    const checkupOnly = PatientInformationModel(nextCheckupDate: '2026-12-20');
    expect(checkupOnly.isEmpty, isFalse);

    const contactOnly = PatientInformationModel(contactNumber: '9876543210');
    expect(contactOnly.isEmpty, isFalse);
  });

  testWidgets(
    'AnalysisBottomActionBar uses 60/40 ratio when both exist, 100% when single, and dispatches native calendar/dialer',
    (tester) async {
      final calls = <MethodCall>[];
      const testChannel = MethodChannel('com.example.mediscan_ai/device_actions');
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        testChannel,
        (MethodCall methodCall) async {
          calls.add(methodCall);
          return true;
        },
      );
      addTearDown(
        () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          testChannel,
          null,
        ),
      );

      final report = MedicalReportModel(
        id: 'rep-checkup-1',
        fileName: 'rx.jpg',
        mimeType: 'image/jpeg',
        createdAt: DateTime(2026, 12, 2, 10),
        analysis: const AiAnalysisModel(
          documentType: DocumentType.prescription,
          documentSummary: 'Follow-up after antibiotics.',
          patientInformation: PatientInformationModel(
            doctorName: 'Dr. Mehta',
            facility: 'City Care Clinic',
            nextCheckupDate: '2026-12-10',
            contactNumber: '+91 98765 43210',
          ),
        ),
      );

      final analysisController = AnalysisController(
        deviceActionService: DeviceActionService(channel: testChannel),
      );
      analysisController.report.value = report;
      analysisController.status.value = AppStatus.success;

      await tester.pumpWidget(
        ScreenUtilInit(
          designSize: const Size(375, 812),
          minTextAdapt: true,
          builder: (context, child) => GetMaterialApp(
            theme: AppTheme.lightTheme,
            home: Scaffold(
              body: const SizedBox.shrink(),
              bottomNavigationBar: AnalysisBottomActionBar(
                nextCheckupLabel: analysisController.formattedNextCheckupDate,
                contactNumber: analysisController.contactNumber,
                onSetReminder: analysisController.openCheckupReminder,
                onCall: analysisController.callContactNumber,
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Next Checkup: Dec 10, 2026'), findsOneWidget);
      expect(find.text('+91 98765 43210'), findsOneWidget);
      expect(find.text('Set Reminder'), findsOneWidget);
      expect(find.text('Call'), findsOneWidget);

      final buttonRowFinder = find.ancestor(
        of: find.byType(CommonButton),
        matching: find.byType(Row),
      );
      final expandeds = tester
          .widgetList<Expanded>(
            find.descendant(
              of: buttonRowFinder.first,
              matching: find.byType(Expanded),
            ),
          )
          .toList();
      expect(expandeds.length, 2);
      expect(expandeds[0].flex, 6);
      expect(expandeds[1].flex, 4);

      // Contact number chip is aligned to the right edge of the bottom bar.
      final checkupBox = tester.getRect(
        find.text('Next Checkup: Dec 10, 2026'),
      );
      final phoneBox = tester.getRect(find.text('+91 98765 43210'));
      final callButtonBox = tester.getRect(find.text('Call'));
      expect(phoneBox.left, greaterThan(checkupBox.right));
      expect(phoneBox.right, greaterThanOrEqualTo(callButtonBox.right));

      await tester.tap(find.text('Set Reminder'));
      await tester.pump();
      await tester.tap(find.text('Call'));
      await tester.pump();

      expect(calls.length, 2);
      expect(calls[0].method, 'openCalendarReminder');
      final calendarArgs = Map<String, dynamic>.from(calls[0].arguments as Map);
      expect(calendarArgs['title'], 'Follow-up with Dr. Mehta');
      expect(calendarArgs['location'], 'City Care Clinic');

      expect(calls[1].method, 'dialPhoneNumber');
      final dialArgs = Map<String, dynamic>.from(calls[1].arguments as Map);
      expect(dialArgs['phoneNumber'], '+919876543210');

      // Single button mode (only contact number -> full-width Call button).
      await tester.pumpWidget(
        ScreenUtilInit(
          designSize: const Size(375, 812),
          minTextAdapt: true,
          builder: (context, child) => GetMaterialApp(
            theme: AppTheme.lightTheme,
            home: Scaffold(
              body: const SizedBox.shrink(),
              bottomNavigationBar: AnalysisBottomActionBar(
                contactNumber: '+91 98765 43210',
                onCall: analysisController.callContactNumber,
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Call'), findsOneWidget);
      expect(find.text('Set Reminder'), findsNothing);
      expect(find.byType(Expanded), findsNothing);

      analysisController.onClose();
    },
  );

  test('AiConfig resolves secure storage key and proxy URL cleanly', () {
    expect(
      AiConfig.resolveApiKey('  AIzaSecureStoredKey1234567890  '),
      'AIzaSecureStoredKey1234567890',
    );
    expect(AiConfig.resolveApiKey('   '), AiConfig.apiKey.trim());
    expect(
      AiConfig.normalizeProxyUrl(' https://medivault-ai-proxy.example.workers.dev/ '),
      'https://medivault-ai-proxy.example.workers.dev',
    );
    expect(AiConfig.normalizeProxyUrl('   '), '');
  });

  test(
    'AiService routes requests through Cloudflare proxy URL without x-goog-api-key header',
    () async {
      final tempDir = await Directory.systemTemp.createTemp('mediscan_proxy_');
      try {
        final canvas = img.Image(width: 8, height: 8);
        img.fill(canvas, color: img.ColorRgb8(245, 240, 255));
        final sampleImage = File('${tempDir.path}/rx.png')
          ..writeAsBytesSync(img.encodePng(canvas));

        Uri? capturedUri;
        Map<String, dynamic>? capturedHeaders;

        final dio = Dio();
        dio.interceptors.add(
          InterceptorsWrapper(
            onRequest: (options, handler) {
              capturedUri = options.uri;
              capturedHeaders = Map<String, dynamic>.from(options.headers);
              handler.resolve(
                Response<dynamic>(
                  requestOptions: options,
                  statusCode: 200,
                  data: <String, dynamic>{
                    'candidates': <Map<String, dynamic>>[
                      <String, dynamic>{
                        'finishReason': 'STOP',
                        'content': <String, dynamic>{
                          'parts': <Map<String, dynamic>>[
                            <String, dynamic>{
                              'text':
                                  '{"document_type":"prescription","report_title":"Proxy Test","document_summary":"Verified through proxy"}',
                            },
                          ],
                        },
                      },
                    ],
                  },
                ),
              );
            },
          ),
        );

        final aiService = AiService(
          apiClient: ApiClient(dio: dio),
          proxyBaseUrl: 'https://medivault-ai-proxy.example.workers.dev/',
        );

        final analysis = await aiService.analyzeDocument(
          filePath: sampleImage.path,
          mimeType: 'image/png',
          apiKey: '',
        );

        expect(
          capturedUri.toString(),
          'https://medivault-ai-proxy.example.workers.dev/v1beta/models/${AiConfig.modelName}:generateContent',
        );
        expect(capturedHeaders?.containsKey('x-goog-api-key'), isFalse);
        expect(analysis.reportTitle, 'Proxy Test');
      } finally {
        await tempDir.delete(recursive: true);
      }
    },
  );

  testWidgets(
    'StorageService persists configured API key in FlutterSecureStorage and uses it without UI prompts',
    (tester) async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      final secureVault = <String, String>{};
      const secureChannel = MethodChannel(
        'plugins.it_nomads.com/flutter_secure_storage',
      );
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        secureChannel,
        (MethodCall call) async {
          final args = Map<String, dynamic>.from(call.arguments as Map? ?? {});
          switch (call.method) {
            case 'read':
              return secureVault[args['key'] as String?];
            case 'write':
              secureVault[args['key'] as String] = args['value'] as String;
              return null;
            case 'delete':
              secureVault.remove(args['key'] as String?);
              return null;
            case 'deleteAll':
              secureVault.clear();
              return null;
          }
          return null;
        },
      );
      addTearDown(
        () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          secureChannel,
          null,
        ),
      );

      final storage = StorageService(
        bundledApiKey: 'AIzaTestBundledKeyForSecureStorage',
      );
      await storage.init();

      expect(
        secureVault[AppConstants.geminiApiKeySecureKey],
        'AIzaTestBundledKeyForSecureStorage',
      );
      expect(storage.hasGeminiApiKey(), isTrue);
      expect(storage.getGeminiApiKey(), 'AIzaTestBundledKeyForSecureStorage');

      // Re-reading on subsequent launches when bundledKey matches or defaults preserves key.
      await storage.clearAll();
      expect(
        secureVault[AppConstants.geminiApiKeySecureKey],
        'AIzaTestBundledKeyForSecureStorage',
      );
      expect(storage.getGeminiApiKey(), 'AIzaTestBundledKeyForSecureStorage');
    },
  );

  test(
    'UploadController runs document analysis directly without prompting user for API key',
    () async {
      TestWidgetsFlutterBinding.ensureInitialized();
      Get.testMode = true;
      final tempDir = await Directory.systemTemp.createTemp('mediscan_upload_');
      final sampleImage = File('${tempDir.path}/sample_rx.png');
      final canvas = img.Image(width: 8, height: 8);
      img.fill(canvas, color: img.ColorRgb8(245, 240, 255));
      await sampleImage.writeAsBytes(img.encodePng(canvas));

      try {
        final repo = _FakeUploadApiKeyRepository(initialHasKey: true);
        final notifications = _FakeUploadNotificationService();
        final controller = UploadController(
          repository: repo,
          notificationService: notifications,
        );
        controller.selectedFilePath.value = sampleImage.path;

        await controller.analyzeReport();

        expect(repo.analyzeCalls, 1);
        expect(controller.status.value, AppStatus.success);
        expect(notifications.completedCount, 1);
      } finally {
        Get.reset();
        await tempDir.delete(recursive: true);
      }
    },
  );

  test('MedicineModel & DocumentType.medicineScan parse all medicine pack fields', () {
    final parsed = AiAnalysisModel.fromJson(<String, dynamic>{
      'document_type': 'medicine_scan',
      'report_title': 'Volini Pain Relief Gel',
      'document_summary': 'Topical analgesic gel for joint and muscle pain.',
      'medicines': <Map<String, dynamic>>[
        <String, dynamic>{
          'name': 'Volini Gel',
          'medicine_form': 'Gel',
          'active_ingredients': 'Diclofenac Diethylamine 1.16% + Menthol',
          'purpose': 'Relieves localized inflammation, swelling, and pain.',
          'treated_issues': 'Back pain, knee pain, sprains, and muscle soreness.',
          'how_to_use': 'Apply a thin layer gently 3 to 4 times daily; wash hands after use.',
          'application_area': 'External skin over affected muscles/joints only; avoid eyes and broken skin.',
          'common_side_effects': 'Mild redness, itching, or warmth at application site.',
          'precautions': 'Do not bandage tightly or apply on open wounds.',
          'is_high_risk': false,
        },
      ],
    });

    expect(parsed.documentType, DocumentType.medicineScan);
    expect(parsed.medicines.length, 1);
    final med = parsed.medicines.first;
    expect(med.medicineForm, 'Gel');
    expect(med.purpose, contains('inflammation'));
    expect(med.treatedIssues, contains('Back pain'));
    expect(med.applicationArea, contains('External skin'));
    expect(med.howToUse, contains('thin layer'));
    expect(parsed.toJson()['document_type'], 'medicine_scan');
  });

  test(
    'Validators.validateMedicineSideImages requires at least 2 valid image files',
    () async {
      final tempDir = await Directory.systemTemp.createTemp('mediscan_sides_');
      try {
        final canvas = img.Image(width: 8, height: 8);
        img.fill(canvas, color: img.ColorRgb8(240, 240, 255));
        final pngBytes = img.encodePng(canvas);

        final side1 = File('${tempDir.path}/front.png')..writeAsBytesSync(pngBytes);
        final side2 = File('${tempDir.path}/back.png')..writeAsBytesSync(pngBytes);
        final pdfFile = File('${tempDir.path}/leaflet.pdf')..writeAsBytesSync([1, 2, 3]);

        expect(await Validators.validateMedicineSideImages(<String>[side1.path]), isNotNull);
        expect(
          await Validators.validateMedicineSideImages(<String>[side1.path, pdfFile.path]),
          contains('must be an image file'),
        );
        expect(
          await Validators.validateMedicineSideImages(<String>[side1.path, side2.path]),
          isNull,
        );
      } finally {
        await tempDir.delete(recursive: true);
      }
    },
  );

  test(
    'UploadController enforces minimum 2 medicine sides and analyzes multi-side scan',
    () async {
      TestWidgetsFlutterBinding.ensureInitialized();
      Get.testMode = true;
      final tempDir = await Directory.systemTemp.createTemp('mediscan_med_ctrl_');
      try {
        final canvas = img.Image(width: 8, height: 8);
        img.fill(canvas, color: img.ColorRgb8(240, 240, 255));
        final pngBytes = img.encodePng(canvas);

        final front = File('${tempDir.path}/front.png')..writeAsBytesSync(pngBytes);
        final back = File('${tempDir.path}/back.png')..writeAsBytesSync(pngBytes);

        final repo = _FakeUploadApiKeyRepository(initialHasKey: true);
        final notifications = _FakeUploadNotificationService();
        final controller = UploadController(
          repository: repo,
          notificationService: notifications,
        );
        controller.switchScanMode(UploadScanMode.medicine);

        expect(controller.isMedicineMode, isTrue);
        expect(controller.medicineSidePaths.length, 2);
        expect(controller.hasMinimumMedicineSides, isFalse);

        // With only 1 side uploaded, submission fails validation cleanly.
        controller.medicineSidePaths[0] = front.path;
        expect(controller.hasMinimumMedicineSides, isFalse);
        await controller.analyzeReport();
        expect(controller.status.value, AppStatus.error);
        expect(repo.medicineAnalyzeCalls, 0);

        // Adding a 3rd slot increases slots, removing index 2 drops it back.
        controller.addMedicineSideSlot();
        expect(controller.medicineSidePaths.length, 3);
        controller.removeMedicineSide(2);
        expect(controller.medicineSidePaths.length, 2);

        // Upload 2nd side -> now ready & succeeds cleanly.
        controller.medicineSidePaths[1] = back.path;
        expect(controller.hasMinimumMedicineSides, isTrue);
        expect(controller.canSubmitAnalysis, isTrue);

        await controller.analyzeReport();
        expect(repo.medicineAnalyzeCalls, 1);
        expect(controller.status.value, AppStatus.success);
        expect(notifications.completedCount, 1);
      } finally {
        Get.reset();
        await tempDir.delete(recursive: true);
      }
    },
  );

  testWidgets(
    'AnalysisMedicinesSection renders purpose, treated issues, body area, usage, and side effects',
    (tester) async {
      await tester.pumpWidget(
        ScreenUtilInit(
          designSize: AppConstants.designSize,
          builder: (_, _) => MaterialApp(
            theme: AppTheme.lightTheme,
            home: const Scaffold(
              body: SingleChildScrollView(
                child: AnalysisMedicinesSection(
                  isMedicineScan: true,
                  medicines: <MedicineModel>[
                    MedicineModel(
                      name: 'Dolo 650 mg',
                      medicineForm: 'Tablet',
                      activeIngredients: 'Paracetamol 650 mg',
                      purpose: 'Reduces fever and relieves mild-to-moderate pain.',
                      treatedIssues: 'Fever, headache, body ache, toothache',
                      applicationArea: 'Oral (swallow whole with water)',
                      howToUse: 'Take 1 tablet after food when needed, at least 4-6 hours apart.',
                      commonSideEffects: 'Nausea or mild stomach discomfort',
                      precautions: 'Avoid excess total paracetamol above 4000 mg/day.',
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Medicine Details'), findsOneWidget);
      expect(find.text('Dolo 650 mg'), findsOneWidget);
      expect(find.text('Tablet'), findsOneWidget);
      expect(find.textContaining('Purpose (Why Used)'), findsOneWidget);
      expect(find.textContaining('Used For (Health Issues)'), findsOneWidget);
      expect(find.textContaining('Where to Use (Body Area)'), findsOneWidget);
      expect(find.textContaining('How to Use'), findsOneWidget);
      expect(find.textContaining('Side Effects'), findsOneWidget);
    },
  );

  testWidgets('MedicineSidesPicker renders 2 required slots and side counter', (
    tester,
  ) async {
    await tester.pumpWidget(
      ScreenUtilInit(
        designSize: AppConstants.designSize,
        builder: (_, _) => MaterialApp(
          theme: AppTheme.lightTheme,
          home: Scaffold(
            body: SingleChildScrollView(
              child: MedicineSidesPicker(
                sidePaths: const <String?>[null, null],
                uploadedCount: 0,
                canAddMoreSides: true,
                isEnabled: true,
                onPickGalleryForSide: (_) {},
                onCaptureCameraForSide: (_) {},
                onRemoveSide: (_) {},
                onPickMultipleFromGallery: () {},
                onAddExtraSideSlot: () {},
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('0 of 2 minimum side photos added'), findsOneWidget);
    expect(find.text('Side 1 • Front View'), findsOneWidget);
    expect(find.text('Side 2 • Back / Label'), findsOneWidget);
    expect(find.text('Required'), findsNWidgets(2));
  });

  testWidgets(
    'UploadScreen smoothly switches between Medical Report and Medicine Pack tabs',
    (tester) async {
      Get.testMode = true;
      final repo = _FakeUploadApiKeyRepository(initialHasKey: true);
      final notifications = _FakeUploadNotificationService();
      final controller = Get.put<UploadController>(
        UploadController(repository: repo, notificationService: notifications),
      );
      addTearDown(Get.reset);

      await tester.pumpWidget(
        ScreenUtilInit(
          designSize: AppConstants.designSize,
          builder: (_, _) => GetMaterialApp(
            theme: AppTheme.lightTheme,
            home: const UploadScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(controller.scanMode.value, UploadScanMode.report);
      expect(find.text('Select Document Source'), findsOneWidget);

      await tester.tap(find.text('Medicine Pack'));
      await tester.pump(const Duration(milliseconds: 120));
      await tester.pumpAndSettle();

      expect(controller.scanMode.value, UploadScanMode.medicine);
      expect(find.text('Upload All Sides of Medicine'), findsOneWidget);
      expect(find.text('Analyze Medicine'), findsOneWidget);

      await tester.tap(find.text('Medical Report'));
      await tester.pump(const Duration(milliseconds: 120));
      await tester.pumpAndSettle();

      expect(controller.scanMode.value, UploadScanMode.report);
      expect(find.text('Select Document Source'), findsOneWidget);
      expect(find.text('Analyze Report'), findsOneWidget);
    },
  );

  testWidgets(
    'StorageService enforces 3 report / 5 medicine daily limits and refreshes automatically next day',
    (tester) async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      final secureVault = <String, String>{};
      const secureChannel = MethodChannel(
        'plugins.it_nomads.com/flutter_secure_storage',
      );
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        secureChannel,
        (MethodCall call) async {
          final args = Map<String, dynamic>.from(call.arguments as Map? ?? {});
          switch (call.method) {
            case 'read':
              return secureVault[args['key'] as String?];
            case 'write':
              secureVault[args['key'] as String] = args['value'] as String;
              return null;
            case 'delete':
              secureVault.remove(args['key'] as String?);
              return null;
            case 'deleteAll':
              secureVault.clear();
              return null;
          }
          return null;
        },
      );
      addTearDown(
        () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          secureChannel,
          null,
        ),
      );

      var clock = DateTime(2026, 12, 3, 23, 55);
      final storage = StorageService(nowProvider: () => clock);
      await storage.init();

      var quota = storage.getDailyUsageQuota();
      expect(quota.reportUsed, 0);
      expect(quota.reportLimit, 3);
      expect(quota.medicineUsed, 0);
      expect(quota.medicineLimit, 5);

      for (var i = 0; i < 3; i++) {
        quota = await storage.incrementDailyScanCount(UploadScanMode.report);
      }
      for (var i = 0; i < 5; i++) {
        quota = await storage.incrementDailyScanCount(UploadScanMode.medicine);
      }

      expect(quota.reportUsed, 3);
      expect(quota.hasReachedReportLimit, isTrue);
      expect(quota.medicineUsed, 5);
      expect(quota.hasReachedMedicineLimit, isTrue);

      // Buying MediVault Plus immediately raises daily limits to 15 reports / 25 medicines.
      await storage.saveStripeSubscriptionDetails(
        planId: 'plus_monthly',
        subscriptionId: 'sub_plus_1',
        expiresAt: clock.add(const Duration(days: 30)),
      );
      final plusQuota = storage.getDailyUsageQuota();
      expect(plusQuota.reportLimit, 15);
      expect(plusQuota.reportRemaining, 12);
      expect(plusQuota.hasReachedReportLimit, isFalse);
      expect(plusQuota.medicineLimit, 25);
      expect(plusQuota.medicineRemaining, 20);
      expect(plusQuota.hasReachedMedicineLimit, isFalse);
      expect(plusQuota.isUnlimited, isFalse);

      // Upgrading to MediVault Premium grants unlimited daily scans immediately.
      await storage.saveStripeSubscriptionDetails(
        planId: 'premium_yearly',
        subscriptionId: 'sub_plus_1',
        expiresAt: clock.add(const Duration(days: 365)),
      );
      final premiumQuota = storage.getDailyUsageQuota();
      expect(premiumQuota.isUnlimited, isTrue);
      expect(premiumQuota.hasReachedReportLimit, isFalse);
      expect(premiumQuota.hasReachedMedicineLimit, isFalse);

      // Canceling immediately reverts daily limits back to Free (3 reports / 5 medicines).
      await storage.clearProSubscription();
      final canceledQuota = storage.getDailyUsageQuota();
      expect(canceledQuota.reportLimit, 3);
      expect(canceledQuota.medicineLimit, 5);
      expect(canceledQuota.hasReachedReportLimit, isTrue);
      expect(canceledQuota.hasReachedMedicineLimit, isTrue);

      // Advance clock across midnight -> both counters automatically refresh to 0!
      clock = DateTime(2026, 12, 4, 0, 1);
      final refreshed = storage.getDailyUsageQuota();
      expect(refreshed.reportUsed, 0);
      expect(refreshed.reportRemaining, 3);
      expect(refreshed.hasReachedReportLimit, isFalse);
      expect(refreshed.medicineUsed, 0);
      expect(refreshed.medicineRemaining, 5);
      expect(refreshed.hasReachedMedicineLimit, isFalse);

      // Re-initialize from persisted vault on new day -> stays refreshed cleanly.
      final reloadedStorage = StorageService(nowProvider: () => clock);
      final reloadedQuota = await reloadedStorage.loadDailyUsageQuota();
      expect(reloadedQuota.reportUsed, 0);
      expect(reloadedQuota.medicineUsed, 0);
    },
  );

  test(
    'UploadController checks daily quota first and triggers onDailyLimitReached when limit is hit',
    () async {
      TestWidgetsFlutterBinding.ensureInitialized();
      Get.testMode = true;
      final tempDir = await Directory.systemTemp.createTemp('mediscan_quota_');
      try {
        final canvas = img.Image(width: 8, height: 8);
        img.fill(canvas, color: img.ColorRgb8(245, 240, 255));
        final sampleImage = File('${tempDir.path}/rx.png')
          ..writeAsBytesSync(img.encodePng(canvas));

        final repo = _FakeUploadApiKeyRepository(
          initialHasKey: true,
          quotaOverride: DailyUsageQuota(
            reportUsed: 3,
            medicineUsed: 2,
            nextResetAt: DateTime(2026, 12, 4),
          ),
        );
        final notifications = _FakeUploadNotificationService();
        final controller = UploadController(
          repository: repo,
          notificationService: notifications,
        );
        controller.selectedFilePath.value = sampleImage.path;

        UploadScanMode? blockedMode;
        DailyUsageQuota? blockedQuota;
        await controller.analyzeReport(
          onDailyLimitReached: (mode, quota) {
            blockedMode = mode;
            blockedQuota = quota;
          },
        );

        expect(repo.analyzeCalls, 0);
        expect(blockedMode, UploadScanMode.report);
        expect(blockedQuota?.reportUsed, 3);
        expect(blockedQuota?.medicineRemaining, 3);
        expect(controller.status.value, AppStatus.initial);
      } finally {
        Get.reset();
        await tempDir.delete(recursive: true);
      }
    },
  );

  testWidgets(
    'SettingsDailyUsageCard and DailyScanLimitBottomSheet display separate report and medicine limits',
    (tester) async {
      final quota = DailyUsageQuota(
        reportUsed: 3,
        medicineUsed: 2,
        nextResetAt: DateTime.now().add(const Duration(hours: 6, minutes: 15)),
      );

      final unlimitedQuota = DailyUsageQuota.forPlan(
        reportUsed: 4,
        medicineUsed: 7,
        nextResetAt: DateTime.now().add(const Duration(hours: 6)),
        activePlanId: 'premium_yearly',
      );
      await tester.pumpWidget(
        ScreenUtilInit(
          designSize: AppConstants.designSize,
          builder: (_, _) => MaterialApp(
            theme: AppTheme.lightTheme,
            home: Scaffold(
              body: SingleChildScrollView(
                child: Column(
                  children: <Widget>[
                    SettingsDailyUsageCard(quota: quota),
                    DailyScanLimitBottomSheet(
                      mode: UploadScanMode.report,
                      quota: quota,
                      onSwitchToOtherMode: () {},
                      onUpgrade: () {},
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Upgrade for More Scans'), findsOneWidget);
      expect(find.text('Daily Scan Limits'), findsOneWidget);
      expect(find.text('3 of 3 used today'), findsOneWidget);
      expect(find.text('2 of 5 used today'), findsOneWidget);
      expect(find.text('Limit reached'), findsOneWidget);
      expect(find.text('3 left'), findsOneWidget);
      expect(find.text('Daily Report Limit Reached'), findsOneWidget);
      expect(find.text('Scan Medicine Pack (3 left)'), findsOneWidget);

      await tester.pumpWidget(
        ScreenUtilInit(
          designSize: AppConstants.designSize,
          builder: (_, _) => MaterialApp(
            theme: AppTheme.lightTheme,
            home: Scaffold(
              body: SettingsDailyUsageCard(quota: unlimitedQuota),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Unlimited'), findsNWidgets(2));
      expect(
        find.text('Unlimited daily scans active with MediVault Premium'),
        findsOneWidget,
      );
    },
  );

  test(
    'AppUpdateInfo compares semantic versions and build numbers accurately',
    () {
      final update = AppUpdateInfo.fromJson(<String, dynamic>{
        'latest_version': '1.0.6',
        'build_number': 7,
        'version_tag': 'v1.0.6+7',
        'version_name': 'MediVault AI 1.0.6(7)',
        'apk_url': 'https://example.com/MediVault-AI-v1.0.6.apk',
        'apk_size_bytes': 20971520,
        'release_notes': <String>[
          'Added in-app update checker and installer',
        ],
      });

      expect(update.displayVersion, '1.0.6(7)');
      expect(update.formattedSize, '20.0 MB');
      expect(
        update.isNewerThan(currentVersion: '1.0.5', currentBuild: 6),
        isTrue,
      );
      expect(
        update.isNewerThan(currentVersion: '1.0.6', currentBuild: 6),
        isTrue,
      );
      expect(
        update.isNewerThan(currentVersion: '1.0.6', currentBuild: 7),
        isFalse,
      );
      expect(
        update.isNewerThan(currentVersion: '1.1.0', currentBuild: 1),
        isFalse,
      );
    },
  );

  test(
    'AppUpdateService checks manifest against native app version',
    () async {
      TestWidgetsFlutterBinding.ensureInitialized();
      const testChannel = MethodChannel(
        'com.example.mediscan_ai/device_actions_update_test',
      );
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(
        testChannel,
        (MethodCall methodCall) async {
          if (methodCall.method == 'getAppInfo') {
            return <String, dynamic>{
              'versionName': '1.0.5',
              'buildNumber': 6,
            };
          }
          if (methodCall.method == 'installApk') {
            return 'PERMISSION_REQUIRED';
          }
          return null;
        },
      );
      addTearDown(
        () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(testChannel, null),
      );

      final dio = Dio();
      dio.interceptors.add(
        InterceptorsWrapper(
          onRequest: (options, handler) {
            handler.resolve(
              Response<dynamic>(
                requestOptions: options,
                statusCode: 200,
                data: <String, dynamic>{
                  'latest_version': '1.0.6',
                  'build_number': 7,
                  'version_tag': 'v1.0.6+7',
                  'version_name': 'MediVault AI 1.0.6(7)',
                  'apk_url': 'https://example.com/MediVault-AI-v1.0.6.apk',
                  'apk_size_bytes': 19922944,
                  'released_at': 'Dec 3, 2026',
                  'release_notes': <String>[
                    'Direct in-app check for updates and installer',
                  ],
                },
              ),
            );
          },
        ),
      );

      final service = AppUpdateService(
        deviceActionService: DeviceActionService(channel: testChannel),
        dio: dio,
        manifestUrl: 'https://example.com/version.json',
      );

      final result = await service.checkForUpdates();
      expect(result.installed.displayLabel, '1.0.5(6)');
      expect(result.isUpdateAvailable, isTrue);
      expect(result.latest.versionTitle, 'MediVault AI 1.0.6(7)');
      expect(
        await service.installDownloadedApk('/tmp/fake.apk'),
        ApkInstallResult.permissionRequired,
      );
    },
  );

  testWidgets(
    'SettingsUpdateCard and AppUpdateBottomSheet render up-to-date, available, and in-app download progress states',
    (tester) async {
      const update = AppUpdateInfo(
        latestVersion: '1.0.6',
        buildNumber: 7,
        versionTag: 'v1.0.6+7',
        versionTitle: 'MediVault AI 1.0.6(7)',
        apkUrl: 'https://example.com/MediVault-AI-v1.0.6.apk',
        apkSizeBytes: 19922944,
        releasedAt: 'Dec 3, 2026',
        releaseNotes: <String>[
          'Direct in-app check for updates and installer',
        ],
      );

      await tester.pumpWidget(
        ScreenUtilInit(
          designSize: AppConstants.designSize,
          builder: (_, _) => MaterialApp(
            theme: AppTheme.lightTheme,
            home: Scaffold(
              body: SingleChildScrollView(
                child: Column(
                  children: <Widget>[
                    SettingsUpdateCard(
                      installedVersionLabel: '1.0.6(7)',
                      isChecking: false,
                      hasChecked: true,
                      isUpdateAvailable: false,
                      latestUpdate: update,
                      onCheckForUpdates: () {},
                      onPreviewUpdate: () {},
                    ),
                    SettingsUpdateCard(
                      installedVersionLabel: '1.0.5(6)',
                      isChecking: false,
                      hasChecked: true,
                      isUpdateAvailable: true,
                      latestUpdate: update,
                      onCheckForUpdates: () {},
                      onPreviewUpdate: () {},
                    ),
                    AppUpdateBottomSheet(
                      installedVersionLabel: '1.0.5(6)',
                      update: update,
                      isUpdateAvailable: true,
                      stage: AppUpdateInstallStage.downloading,
                      downloadProgress: 0.5,
                      downloadedBytes: 9961472,
                      totalBytes: 19922944,
                      onPrimaryAction: () {},
                      onCancelDownload: () {},
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pump();

      expect(find.text('All up to date • 1.0.6(7)'), findsOneWidget);
      expect(find.text('1.0.6(7) New'), findsOneWidget);
      expect(find.text('Update Available: MediVault AI 1.0.6(7)'), findsOneWidget);
      expect(find.text('What’s New in MediVault AI 1.0.6(7)'), findsOneWidget);
      expect(find.text('50%'), findsOneWidget);
      expect(find.text('Cancel Download'), findsOneWidget);
      expect(find.text('Open Download Page in Browser'), findsNothing);
    },
  );

  testWidgets(
    'DeleteReportBottomSheet confirms record deletion and respects cancel',
    (WidgetTester tester) async {
      final report = MedicalReportModel(
        id: 'report-delete-1',
        fileName: 'blood_panel.pdf',
        mimeType: 'application/pdf',
        createdAt: DateTime(2026, 3, 12, 9, 30),
        analysis: const AiAnalysisModel(
          documentType: DocumentType.labReport,
          reportTitle: 'CBC Blood Panel',
          documentSummary: 'Routine complete blood count report.',
        ),
      );

      var cancelTapped = 0;
      var deleteTapped = 0;

      await tester.pumpWidget(
        ScreenUtilInit(
          designSize: AppConstants.designSize,
          builder: (_, _) => MaterialApp(
            theme: AppTheme.lightTheme,
            home: Scaffold(
              body: DeleteReportBottomSheet(
                report: report,
                onCancel: () => cancelTapped++,
                onConfirmDelete: () => deleteTapped++,
              ),
            ),
          ),
        ),
      );
      await tester.pump();

      expect(find.text('Delete Saved Report?'), findsOneWidget);
      expect(find.text(report.displayTitle), findsOneWidget);
      expect(
        find.text('${report.documentType.label} • ${report.formattedCreatedAt}'),
        findsOneWidget,
      );

      await tester.tap(find.text('Cancel'));
      await tester.pump();
      expect(cancelTapped, 1);
      expect(deleteTapped, 0);

      await tester.tap(find.text('Delete'));
      await tester.pump();
      expect(deleteTapped, 1);
    },
  );

  testWidgets(
    'SplashScreen hides loader and renders centered animated brand content',
    (WidgetTester tester) async {
      await tester.pumpWidget(
        ScreenUtilInit(
          designSize: AppConstants.designSize,
          builder: (_, _) => MaterialApp(
            theme: AppTheme.lightTheme,
            home: const SplashScreen(),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 1200));
      await tester.pumpAndSettle();

      expect(find.byType(CircularProgressIndicator), findsNothing);
      expect(find.text(AppConstants.appName), findsOneWidget);
      expect(find.text(AppConstants.appTagline), findsOneWidget);
    },
  );

  testWidgets(
    'HistoryReportTile shows compact risk chip cleanly beside trailing arrow',
    (WidgetTester tester) async {
      final report = MedicalReportModel(
        id: 'report-risk-tile',
        fileName: 'rx.pdf',
        mimeType: 'application/pdf',
        createdAt: DateTime(2026, 12, 3, 15, 32),
        analysis: const AiAnalysisModel(
          documentType: DocumentType.prescription,
          reportTitle: 'Viral Fever and Cough Treatment',
          medicines: <MedicineModel>[
            MedicineModel(
              name: 'Azithromycin',
              isHighRisk: true,
              harmWarning: 'May upset stomach.',
            ),
          ],
        ),
      );

      await tester.pumpWidget(
        ScreenUtilInit(
          designSize: AppConstants.designSize,
          builder: (_, _) => MaterialApp(
            theme: AppTheme.lightTheme,
            home: Scaffold(
              body: HistoryReportTile(
                report: report,
                showSummary: false,
                onTap: () {},
              ),
            ),
          ),
        ),
      );
      await tester.pump();

      expect(find.text('1 Risk'), findsOneWidget);
      expect(find.text('1 Risk Alert'), findsNothing);
    },
  );

  testWidgets(
    'SettingsPaywallCard and PaywallScreen display plans and persist activation',
    (WidgetTester tester) async {
      final storage = _FakeProStorageService();

      Get.reset();
      addTearDown(Get.reset);

      var paywallTapped = 0;

      final expirySample = DateTime(2027, 1, 15, 17, 30);

      await tester.pumpWidget(
        ScreenUtilInit(
          designSize: AppConstants.designSize,
          builder: (_, _) => MaterialApp(
            theme: AppTheme.lightTheme,
            home: Scaffold(
              body: Column(
                children: <Widget>[
                  SettingsPaywallCard(
                    isProActive: false,
                    activePlanLabel: '',
                    onTap: () => paywallTapped++,
                  ),
                  SettingsPaywallCard(
                    isProActive: true,
                    activePlanLabel: 'MediVault Plus (Monthly)',
                    activePlanPrice: '₹99/mo',
                    activePlanExpiresAt: expirySample,
                    canUpgrade: true,
                    onTap: () {},
                  ),
                ],
              ),
            ),
          ),
        ),
      );
      await tester.pump();

      expect(find.text('MediVault AI Pro'), findsOneWidget);
      expect(find.text('MediVault Plus (Monthly)'), findsOneWidget);
      expect(find.text('PRO'), findsOneWidget);
      expect(find.text('ACTIVE'), findsOneWidget);
      expect(find.text('₹99/mo • Tap to upgrade plan'), findsOneWidget);
      expect(
        find.text(
          'Expires: ${PaywallPlanHelper.formatExpiryDateTime(expirySample)}',
        ),
        findsOneWidget,
      );

      await tester.tap(find.text('PRO'));
      await tester.pump();
      expect(paywallTapped, 1);

      tester.view.physicalSize = const Size(375, 812);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final fakeStripe = _FakeStripePaymentService();
      final paywallController = Get.put<PaywallController>(
        PaywallController(
          storageService: storage,
          stripePaymentService: fakeStripe,
        ),
      );

      expect(StripeConfig.isConfigured, isTrue);

      await tester.pumpWidget(
        ScreenUtilInit(
          designSize: AppConstants.designSize,
          builder: (_, _) => GetMaterialApp(
            theme: AppTheme.lightTheme,
            home: PaywallScreen(
              customCardFieldBuilder: (onCompleteChanged) => TextButton(
                onPressed: () => onCompleteChanged(true),
                child: const Text('Mock Valid Card'),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Top tier tabs, middle dynamic features, bottom INR billing cards, and CTA appear on one frame without scrolling.
      expect(find.text('Upgrade MediVault AI'), findsOneWidget);
      expect(find.text('MediVault Plus'), findsOneWidget);
      expect(find.text('MediVault Premium'), findsOneWidget);
      expect(find.text('MediVault Premium Features'), findsOneWidget);
      expect(find.text('Unlimited Report & Lab Scans'), findsOneWidget);
      expect(find.text('All 10 Languages + Caregiver Kit'), findsOneWidget);
      expect(find.text('Monthly'), findsOneWidget);
      expect(find.text('Yearly'), findsOneWidget);
      expect(find.text('Save 16%'), findsOneWidget);
      expect(find.text('₹199'), findsOneWidget);
      expect(find.text('₹1,999'), findsOneWidget);
      expect(
        find.text('Continue with Premium • ₹1,999/yr'),
        findsOneWidget,
      );

      // Selecting MediVault Plus tab updates middle features and bottom INR billing prices.
      await tester.tap(find.text('MediVault Plus'));
      await tester.pumpAndSettle();
      expect(find.text('MediVault Plus Features'), findsOneWidget);
      expect(find.text('15 Report Scans / Day'), findsOneWidget);
      expect(find.text('Up to 5 Output Languages'), findsOneWidget);
      expect(find.text('₹99'), findsOneWidget);
      expect(find.text('₹999'), findsOneWidget);
      expect(
        find.text('Continue with Plus • ₹999/yr'),
        findsOneWidget,
      );

      // Selecting Monthly keeps the tier's same features and updates CTA price.
      await tester.tap(find.text('Monthly'));
      await tester.pumpAndSettle();
      expect(find.text('15 Report Scans / Day'), findsOneWidget);
      expect(find.text('Up to 5 Output Languages'), findsOneWidget);
      expect(
        find.text('Continue with Plus • ₹99/mo'),
        findsOneWidget,
      );

      // Tapping CTA opens the single-step custom StripeCheckoutSheet in-app.
      await tester.tap(find.text('Continue with Plus • ₹99/mo'));
      await tester.pumpAndSettle();

      expect(find.text('Complete Subscription'), findsOneWidget);
      expect(find.text('Card Details'), findsOneWidget);
      expect(find.text('Pay ₹99 Securely'), findsOneWidget);

      // Simulating an open software keyboard keeps top background space and zero overflow.
      tester.view.viewInsets = const FakeViewPadding(bottom: 300);
      addTearDown(tester.view.resetViewInsets);
      await tester.pumpAndSettle();

      final sheetRect = tester.getRect(find.byType(CommonBottomSheet));
      expect(sheetRect.top, greaterThanOrEqualTo(56.0));
      expect(sheetRect.bottom, lessThanOrEqualTo(812.0 - 300.0));

      await tester.ensureVisible(find.text('Pay ₹99 Securely'));
      await tester.pumpAndSettle();

      tester.view.resetViewInsets();
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byType(TextFormField).at(0),
        'Nikhil Patel',
      );
      await tester.enterText(
        find.byType(TextFormField).at(1),
        'nikhil@example.com',
      );

      // Tapping Pay before completing card details shows inline validation error.
      await tester.tap(find.text('Pay ₹99 Securely'));
      await tester.pump();
      expect(
        find.text(
          'Please enter a valid card number, expiry (MM/YY), and CVC.',
        ),
        findsOneWidget,
      );

      await tester.tap(find.text('Mock Valid Card'));
      await tester.pump();

      await tester.tap(find.text('Pay ₹99 Securely'));
      await tester.pumpAndSettle();

      expect(fakeStripe.lastPlanId, 'plus_monthly');
      expect(fakeStripe.lastCustomerEmail, 'nikhil@example.com');
      expect(paywallController.isProActive, isTrue);
      expect(paywallController.activePlanId.value, 'plus_monthly');
      expect(paywallController.activePlanStartedAt.value, isNotNull);
      expect(paywallController.activePlanExpiresAt.value, isNotNull);
      expect(
        PaywallPlanHelper.formatPlanLabel(paywallController.activePlanId.value),
        'MediVault Plus (Monthly)',
      );
      expect(storage.isProActive(), isTrue);
      expect(storage.getProSubscriptionPlanId(), 'plus_monthly');
      expect(storage.getProSubscriptionId(), 'sub_test_123');
      expect(storage.getProCustomerEmail(), 'nikhil@example.com');
      expect(storage.getProSubscriptionStartedAt(), isNotNull);
      expect(storage.getProSubscriptionExpiresAt(), isNotNull);

      // Verify strict Yearly-only upgrade rules (no Monthly or downgrades once subscribed).
      expect(
        PaywallPlanHelper.isUpgradeAllowed(
          activePlanId: 'plus_monthly',
          targetTier: PaywallTier.plus,
          targetCycle: PaywallBillingCycle.yearly,
        ),
        isTrue,
      );
      expect(
        PaywallPlanHelper.isUpgradeAllowed(
          activePlanId: 'plus_monthly',
          targetTier: PaywallTier.premium,
          targetCycle: PaywallBillingCycle.monthly,
        ),
        isFalse,
      );
      expect(
        PaywallPlanHelper.isUpgradeAllowed(
          activePlanId: 'plus_monthly',
          targetTier: PaywallTier.premium,
          targetCycle: PaywallBillingCycle.yearly,
        ),
        isTrue,
      );
      expect(
        PaywallPlanHelper.isUpgradeAllowed(
          activePlanId: 'plus_yearly',
          targetTier: PaywallTier.plus,
          targetCycle: PaywallBillingCycle.monthly,
        ),
        isFalse,
      );
      expect(
        PaywallPlanHelper.isUpgradeAllowed(
          activePlanId: 'premium_monthly',
          targetTier: PaywallTier.plus,
          targetCycle: PaywallBillingCycle.yearly,
        ),
        isFalse,
      );
      expect(
        PaywallPlanHelper.isUpgradeAllowed(
          activePlanId: 'premium_monthly',
          targetTier: PaywallTier.premium,
          targetCycle: PaywallBillingCycle.yearly,
        ),
        isTrue,
      );
      expect(PaywallPlanHelper.hasAnyUpgradeAvailable('premium_yearly'), isFalse);

      // Re-rendering PaywallScreen with active plus_monthly hides Monthly cards and shows Yearly upgrade only.
      await tester.pumpWidget(
        ScreenUtilInit(
          designSize: AppConstants.designSize,
          builder: (_, _) => GetMaterialApp(
            theme: AppTheme.lightTheme,
            home: PaywallScreen(
              customCardFieldBuilder: (onCompleteChanged) => TextButton(
                onPressed: () => onCompleteChanged(true),
                child: const Text('Mock Valid Card'),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.textContaining('Active: MediVault Plus (Monthly)'), findsOneWidget);
      expect(find.text('Monthly'), findsNothing);
      expect(find.text('Yearly'), findsOneWidget);
      expect(find.text('Upgrade to Yearly'), findsOneWidget);
      expect(find.text('Upgrade to Plus • ₹999/yr'), findsOneWidget);

      await tester.tap(find.text('MediVault Premium'));
      await tester.pumpAndSettle();
      expect(find.text('Monthly'), findsNothing);
      expect(find.text('Upgrade to Yearly'), findsOneWidget);
      expect(find.text('Upgrade to Premium • ₹1,999/yr'), findsOneWidget);

      // When active plan is Premium Yearly, both tabs disable downgrades cleanly.
      await storage.saveStripeSubscriptionDetails(
        planId: 'premium_yearly',
        subscriptionId: 'sub_test_123',
        customerEmail: 'nikhil@example.com',
        startedAt: DateTime(2026, 12, 3, 17, 30),
        expiresAt: DateTime(2027, 12, 3, 17, 30),
      );
      paywallController.onInit();
      await tester.pumpAndSettle();

      expect(find.text('Current Plan Active'), findsOneWidget);
      await tester.tap(find.text('MediVault Plus'));
      await tester.pumpAndSettle();
      expect(find.text('Included in Your Active Plan'), findsOneWidget);
      expect(find.text('Upgrade Only • No Downgrades'), findsOneWidget);

      final restored = await paywallController.restorePurchase(
        customerEmail: 'nikhil@example.com',
      );
      expect(restored, isTrue);
    },
  );

  testWidgets(
    'SettingsActivePlanCard and ActivePlanScreen display actual dates and cancel subscription',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(375, 812);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      Get.reset();
      addTearDown(Get.reset);

      final storage = _FakeProStorageService();
      final fakeStripe = _FakeStripePaymentService();
      final repo = MedicalReportRepository(
        aiService: AiService(apiClient: ApiClient()),
        storageService: storage,
        documentExtractionService: DocumentExtractionService(),
      );
      final settingsController = Get.put<SettingsController>(
        SettingsController(
          repository: repo,
          storageService: storage,
          readPermissionStatus: () async => PermissionStatus.granted,
        ),
      );
      expect(settingsController.dailyQuota.value.reportLimit, 3);
      expect(settingsController.dailyQuota.value.medicineLimit, 5);

      final startedSample = DateTime(2026, 12, 3, 17, 30);
      final expirySample = DateTime(2027, 1, 3, 17, 30);

      await storage.saveStripeSubscriptionDetails(
        planId: 'plus_monthly',
        subscriptionId: 'sub_test_123',
        customerEmail: 'nikhil@example.com',
        expiresAt: expirySample,
      );
      expect(settingsController.isProActive, isTrue);
      expect(settingsController.dailyQuota.value.reportLimit, 15);
      expect(settingsController.dailyQuota.value.medicineLimit, 25);
      fakeStripe.lastPlanId = 'plus_monthly';
      fakeStripe.nextVerifyStartedAt = startedSample;
      fakeStripe.nextVerifyExpiresAt = expirySample;

      final synced = await fakeStripe.syncSubscriptionToStorage(storage);
      expect(synced, isTrue);
      expect(storage.getProSubscriptionStartedAt(), startedSample);

      await tester.pumpWidget(
        ScreenUtilInit(
          designSize: AppConstants.designSize,
          builder: (_, _) => GetMaterialApp(
            theme: AppTheme.lightTheme,
            home: Scaffold(
              body: SettingsActivePlanCard(
                activePlanLabel: 'MediVault Plus (Monthly)',
                onTap: () {
                  Get.put<ActivePlanController>(
                    ActivePlanController(
                      storageService: storage,
                      stripePaymentService: fakeStripe,
                    ),
                  );
                  Get.to<void>(() => const ActivePlanScreen());
                },
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Current Plan Details'), findsOneWidget);
      expect(find.text('MediVault Plus (Monthly)'), findsOneWidget);
      expect(find.text('ACTIVE'), findsNothing);
      expect(find.textContaining('Start:'), findsNothing);
      expect(find.textContaining('End:'), findsNothing);

      await tester.tap(find.text('Current Plan Details'));
      await tester.pumpAndSettle();

      expect(find.byType(CircularProgressIndicator), findsNothing);
      expect(find.text('Current Plan'), findsWidgets);
      expect(find.text('Plan Name'), findsOneWidget);
      expect(find.text('Start Date & Time'), findsOneWidget);
      expect(find.text('End Date & Time'), findsOneWidget);
      expect(
        find.text(PaywallPlanHelper.formatExpiryDateTime(startedSample)),
        findsOneWidget,
      );
      expect(
        find.text(PaywallPlanHelper.formatExpiryDateTime(expirySample)),
        findsOneWidget,
      );
      expect(find.text('Billing Cycle Progress'), findsOneWidget);
      expect(find.text('Billing Details'), findsOneWidget);
      expect(find.text('nikhil@example.com'), findsOneWidget);
      expect(find.text('Upgrade to Yearly or Premium'), findsOneWidget);
      expect(find.text('15 Report Scans / Day'), findsNothing);
      expect(find.text('Unlimited Report & Lab Scans'), findsNothing);
      expect(find.byType(SingleChildScrollView), findsOneWidget);
      expect(
        Get.find<ActivePlanController>().scrollController.position.maxScrollExtent,
        0.0,
      );
      expect(find.text('Cancel Plan'), findsOneWidget);
      expect(find.text('Done'), findsOneWidget);

      await tester.tap(find.text('Cancel Plan'));
      await tester.pumpAndSettle();

      expect(find.text('Cancel Plan?'), findsOneWidget);
      await tester.tap(find.text('Confirm Cancel'));
      await tester.pumpAndSettle();

      expect(fakeStripe.lastCanceledSubscriptionId, 'sub_test_123');
      expect(storage.isProActive(), isFalse);
      expect(settingsController.isProActive, isFalse);
      expect(settingsController.dailyQuota.value.reportLimit, 3);
      expect(settingsController.dailyQuota.value.medicineLimit, 5);
      expect(find.text('Start Date & Time'), findsNothing);
    },
  );
}

class _FakeStripePaymentService extends StripePaymentService {
  String lastPlanId = '';
  String lastCustomerEmail = '';
  String lastCanceledSubscriptionId = '';
  DateTime? nextVerifyStartedAt;
  DateTime? nextVerifyExpiresAt;

  @override
  Future<void> ensureInitialized() async {}

  @override
  Future<StripeCheckoutResult> subscribeWithCard({
    required String planId,
    required String customerName,
    required String customerEmail,
    String? currentSubscriptionId,
  }) async {
    lastPlanId = planId;
    lastCustomerEmail = customerEmail;
    return StripeCheckoutResult.success(
      subscriptionId: currentSubscriptionId ?? 'sub_test_123',
      customerId: 'cus_test_123',
      planId: planId,
      startedAt: DateTime(2026, 12, 3, 17, 30),
      expiresAt: DateTime(2027, 1, 3, 17, 30),
    );
  }

  @override
  Future<StripeVerificationResult> verifySubscription({
    String? subscriptionId,
    String? customerEmail,
  }) async {
    return StripeVerificationResult(
      active: true,
      planId: lastPlanId.isNotEmpty ? lastPlanId : 'plus_monthly',
      subscriptionId: subscriptionId ?? 'sub_test_123',
      status: 'active',
      startedAt: nextVerifyStartedAt ?? DateTime(2026, 12, 3, 17, 30),
      expiresAt: nextVerifyExpiresAt ?? DateTime(2027, 1, 3, 17, 30),
    );
  }

  @override
  Future<StripeCancellationResult> cancelSubscription({
    String? subscriptionId,
    String? customerEmail,
  }) async {
    lastCanceledSubscriptionId = subscriptionId ?? '';
    return StripeCancellationResult(
      succeeded: true,
      subscriptionId: lastCanceledSubscriptionId,
      status: 'canceled',
    );
  }
}

class _FakeProStorageService extends StorageService {
  String _planId = '';
  String _subId = '';
  String _email = '';
  String _name = '';
  DateTime? _startedAt;
  DateTime? _expiresAt;

  @override
  ReportLanguage getReportLanguage() => ReportLanguage.english;

  @override
  String getProSubscriptionPlanId() => _planId;

  @override
  Future<bool> setProSubscriptionPlanId(
    String? planId, {
    bool notify = true,
  }) async {
    _planId = planId?.trim() ?? '';
    if (notify) {
      subscriptionVersion.value++;
    }
    return true;
  }

  @override
  bool isProActive() => _planId.isNotEmpty;

  @override
  String getProSubscriptionId() => _subId;

  @override
  String getProCustomerEmail() => _email;

  @override
  String getProCustomerName() => _name;

  @override
  DateTime? getProSubscriptionStartedAt() => _startedAt;

  @override
  DateTime? getProSubscriptionExpiresAt() => _expiresAt;

  @override
  Future<void> saveStripeSubscriptionDetails({
    required String planId,
    String? subscriptionId,
    String? customerEmail,
    String? customerName,
    DateTime? startedAt,
    DateTime? expiresAt,
  }) async {
    _planId = planId.trim();
    if ((subscriptionId ?? '').trim().isNotEmpty) {
      _subId = subscriptionId!.trim();
    }
    if ((customerEmail ?? '').trim().isNotEmpty) {
      _email = customerEmail!.trim();
    }
    if ((customerName ?? '').trim().isNotEmpty) {
      _name = customerName!.trim();
    }
    if (startedAt != null) {
      _startedAt = startedAt;
    }
    if (expiresAt != null) {
      _expiresAt = expiresAt;
    }
    subscriptionVersion.value++;
  }

  @override
  Future<void> clearProSubscription() async {
    _planId = '';
    _subId = '';
    _startedAt = null;
    _expiresAt = null;
    subscriptionVersion.value++;
  }
}

class _FakeUploadNotificationService extends NotificationService {
  int completedCount = 0;

  @override
  Future<bool> ensurePermission() async => true;

  @override
  Future<void> showAnalysisCompletedNotification({
    required String reportTitle,
    String? reportId,
  }) async {
    completedCount++;
  }

  @override
  Future<void> showAnalysisFailedNotification({required String reason}) async {}
}

class _FakeUploadApiKeyRepository extends MedicalReportRepository {
  _FakeUploadApiKeyRepository({
    required bool initialHasKey,
    this.quotaOverride,
  }) : _hasKey = initialHasKey,
       super(
         aiService: AiService(apiClient: ApiClient()),
         documentExtractionService: DocumentExtractionService(),
       );

  final bool _hasKey;
  final DailyUsageQuota? quotaOverride;
  int analyzeCalls = 0;
  int medicineAnalyzeCalls = 0;

  @override
  DailyUsageQuota getDailyUsageQuota() =>
      quotaOverride ?? super.getDailyUsageQuota();

  @override
  bool hasConfiguredGeminiApiKey() => _hasKey;

  @override
  Future<MedicalReportModel?> findExistingReportForFile({
    required String filePath,
    ReportLanguage? outputLanguage,
  }) async {
    return null;
  }

  @override
  Future<AnalyzeDocumentOutcome> analyzeDocumentWithDuplicateCheck({
    required String filePath,
    ReportLanguage? outputLanguage,
    ProgressCallback? onUploadProgress,
    CancelToken? cancelToken,
  }) async {
    analyzeCalls++;

    final report = MedicalReportModel(
      id: 'fake-report-1',
      fileName: 'sample_rx.png',
      mimeType: 'image/png',
      fileSizeBytes: 120,
      localFilePath: filePath,
      createdAt: DateTime(2026, 12, 3),
      analysis: const AiAnalysisModel(
        documentType: DocumentType.prescription,
        documentSummary: 'OK',
      ),
    );
    return AnalyzeDocumentOutcome(report: report, isDuplicate: false);
  }

  @override
  Future<MedicalReportModel?> findExistingMedicineScan({
    required List<String> filePaths,
    ReportLanguage? outputLanguage,
  }) async {
    return null;
  }

  @override
  Future<AnalyzeDocumentOutcome> analyzeMedicinePackageWithDuplicateCheck({
    required List<String> filePaths,
    ReportLanguage? outputLanguage,
    ProgressCallback? onUploadProgress,
    CancelToken? cancelToken,
  }) async {
    medicineAnalyzeCalls++;
    final report = MedicalReportModel(
      id: 'fake-med-1',
      fileName: 'Medicine Pack (${filePaths.length} sides)',
      mimeType: 'image/png',
      fileSizeBytes: 240,
      localFilePath: filePaths.first,
      createdAt: DateTime(2026, 12, 3),
      analysis: const AiAnalysisModel(
        documentType: DocumentType.medicineScan,
        reportTitle: 'Sample Medicine',
        documentSummary: 'Pain and fever medicine',
        medicines: <MedicineModel>[
          MedicineModel(
            name: 'Sample Medicine 500mg',
            purpose: 'Fever relief',
            treatedIssues: 'Fever, headache',
            applicationArea: 'Oral',
            howToUse: 'Take with water after meals',
            commonSideEffects: 'Mild stomach upset',
          ),
        ],
      ),
    );
    return AnalyzeDocumentOutcome(report: report, isDuplicate: false);
  }
}
