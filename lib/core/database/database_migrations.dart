import 'package:sqflite/sqflite.dart';

import '../utils/logger.dart';
import 'database_constants.dart';

/// Versioned SQLite schema definitions and incremental migration runner.
///
/// To migrate the schema in future releases:
/// 1. Increment [DatabaseConstants.databaseVersion].
/// 2. Add the new version entry (e.g. `2: [...]`) to [migrations].
abstract final class DatabaseMigrations {
  static final Map<int, List<String>> migrations = <int, List<String>>{
    1: _v1Statements,
    2: _v2Statements,
    3: _v3Statements,
    4: _v4Statements,
    5: _v5Statements,
    6: _v6Statements,
    7: _v7Statements,
  };

  static final List<String> _v1Statements = <String>[
    '''
    CREATE TABLE IF NOT EXISTS ${DatabaseConstants.medicalReportsTable} (
      ${ReportColumns.id} TEXT PRIMARY KEY,
      ${ReportColumns.fileName} TEXT NOT NULL,
      ${ReportColumns.mimeType} TEXT NOT NULL,
      ${ReportColumns.fileSizeBytes} INTEGER,
      ${ReportColumns.localFilePath} TEXT,
      ${ReportColumns.outputLanguage} TEXT NOT NULL DEFAULT 'en',
      ${ReportColumns.documentType} TEXT NOT NULL,
      ${ReportColumns.documentSummary} TEXT NOT NULL,
      ${ReportColumns.patientName} TEXT,
      ${ReportColumns.patientAge} TEXT,
      ${ReportColumns.patientGender} TEXT,
      ${ReportColumns.visitDate} TEXT,
      ${ReportColumns.doctorName} TEXT,
      ${ReportColumns.facility} TEXT,
      ${ReportColumns.medicalFindingsJson} TEXT NOT NULL,
      ${ReportColumns.precautionsJson} TEXT NOT NULL,
      ${ReportColumns.unclearInformationJson} TEXT NOT NULL,
      ${ReportColumns.consultationQuestionsJson} TEXT NOT NULL,
      ${ReportColumns.createdAt} INTEGER NOT NULL
    )
    ''',
    '''
    CREATE INDEX IF NOT EXISTS idx_medical_reports_created_at
    ON ${DatabaseConstants.medicalReportsTable} (${ReportColumns.createdAt} DESC)
    ''',
    '''
    CREATE TABLE IF NOT EXISTS ${DatabaseConstants.reportMedicinesTable} (
      ${MedicineColumns.id} INTEGER PRIMARY KEY AUTOINCREMENT,
      ${MedicineColumns.reportId} TEXT NOT NULL,
      ${MedicineColumns.sortOrder} INTEGER NOT NULL DEFAULT 0,
      ${MedicineColumns.name} TEXT NOT NULL,
      ${MedicineColumns.dosage} TEXT,
      ${MedicineColumns.frequency} TEXT,
      ${MedicineColumns.duration} TEXT,
      ${MedicineColumns.generalUsage} TEXT,
      ${MedicineColumns.commonSideEffects} TEXT,
      ${MedicineColumns.precautions} TEXT,
      ${MedicineColumns.instructions} TEXT,
      ${MedicineColumns.isHighRisk} INTEGER NOT NULL DEFAULT 0,
      ${MedicineColumns.harmWarning} TEXT,
      FOREIGN KEY (${MedicineColumns.reportId})
        REFERENCES ${DatabaseConstants.medicalReportsTable} (${ReportColumns.id})
        ON DELETE CASCADE
    )
    ''',
    '''
    CREATE INDEX IF NOT EXISTS idx_report_medicines_report_id
    ON ${DatabaseConstants.reportMedicinesTable} (${MedicineColumns.reportId})
    ''',
    '''
    CREATE TABLE IF NOT EXISTS ${DatabaseConstants.reportTestResultsTable} (
      ${TestResultColumns.id} INTEGER PRIMARY KEY AUTOINCREMENT,
      ${TestResultColumns.reportId} TEXT NOT NULL,
      ${TestResultColumns.sortOrder} INTEGER NOT NULL DEFAULT 0,
      ${TestResultColumns.testName} TEXT NOT NULL,
      ${TestResultColumns.value} TEXT NOT NULL,
      ${TestResultColumns.unit} TEXT,
      ${TestResultColumns.referenceRange} TEXT,
      ${TestResultColumns.status} TEXT,
      ${TestResultColumns.notes} TEXT,
      FOREIGN KEY (${TestResultColumns.reportId})
        REFERENCES ${DatabaseConstants.medicalReportsTable} (${ReportColumns.id})
        ON DELETE CASCADE
    )
    ''',
    '''
    CREATE INDEX IF NOT EXISTS idx_report_test_results_report_id
    ON ${DatabaseConstants.reportTestResultsTable} (${TestResultColumns.reportId})
    ''',
  ];

  static final List<String> _v2Statements = <String>[
    '''
    ALTER TABLE ${DatabaseConstants.medicalReportsTable}
    ADD COLUMN ${ReportColumns.fileHash} TEXT
    ''',
    '''
    CREATE INDEX IF NOT EXISTS idx_medical_reports_hash_lang
    ON ${DatabaseConstants.medicalReportsTable} (${ReportColumns.fileHash}, ${ReportColumns.outputLanguage})
    ''',
  ];

  static final List<String> _v3Statements = <String>[
    '''
    ALTER TABLE ${DatabaseConstants.medicalReportsTable}
    ADD COLUMN ${ReportColumns.imageHash} TEXT
    ''',
  ];

  static final List<String> _v4Statements = <String>[
    '''
    ALTER TABLE ${DatabaseConstants.medicalReportsTable}
    ADD COLUMN ${ReportColumns.extractedText} TEXT
    ''',
    '''
    ALTER TABLE ${DatabaseConstants.medicalReportsTable}
    ADD COLUMN ${ReportColumns.contentFingerprint} TEXT
    ''',
    '''
    ALTER TABLE ${DatabaseConstants.medicalReportsTable}
    ADD COLUMN ${ReportColumns.regionImageHash} TEXT
    ''',
    '''
    CREATE INDEX IF NOT EXISTS idx_medical_reports_fingerprint_lang
    ON ${DatabaseConstants.medicalReportsTable} (${ReportColumns.contentFingerprint}, ${ReportColumns.outputLanguage})
    ''',
  ];

  static final List<String> _v5Statements = <String>[
    '''
    ALTER TABLE ${DatabaseConstants.medicalReportsTable}
    ADD COLUMN ${ReportColumns.nextCheckupDate} TEXT
    ''',
    '''
    ALTER TABLE ${DatabaseConstants.medicalReportsTable}
    ADD COLUMN ${ReportColumns.contactNumber} TEXT
    ''',
  ];

  static final List<String> _v6Statements = <String>[
    '''
    ALTER TABLE ${DatabaseConstants.medicalReportsTable}
    ADD COLUMN ${ReportColumns.reportTitle} TEXT
    ''',
  ];

  static final List<String> _v7Statements = <String>[
    '''
    ALTER TABLE ${DatabaseConstants.reportMedicinesTable}
    ADD COLUMN ${MedicineColumns.medicineForm} TEXT
    ''',
    '''
    ALTER TABLE ${DatabaseConstants.reportMedicinesTable}
    ADD COLUMN ${MedicineColumns.activeIngredients} TEXT
    ''',
    '''
    ALTER TABLE ${DatabaseConstants.reportMedicinesTable}
    ADD COLUMN ${MedicineColumns.purpose} TEXT
    ''',
    '''
    ALTER TABLE ${DatabaseConstants.reportMedicinesTable}
    ADD COLUMN ${MedicineColumns.treatedIssues} TEXT
    ''',
    '''
    ALTER TABLE ${DatabaseConstants.reportMedicinesTable}
    ADD COLUMN ${MedicineColumns.howToUse} TEXT
    ''',
    '''
    ALTER TABLE ${DatabaseConstants.reportMedicinesTable}
    ADD COLUMN ${MedicineColumns.applicationArea} TEXT
    ''',
  ];

  /// Executes all migrations from version 1 up to [targetVersion].
  static Future<void> runCreate(Database db, int targetVersion) async {
    await runUpgrade(db, 0, targetVersion);
  }

  /// Executes incremental SQL statements from [oldVersion] + 1 to [newVersion]
  /// atomically inside a database transaction.
  static Future<void> runUpgrade(
    Database db,
    int oldVersion,
    int newVersion,
  ) async {
    await db.transaction((txn) async {
      for (var version = oldVersion + 1; version <= newVersion; version++) {
        final statements = migrations[version];
        if (statements == null || statements.isEmpty) continue;

        AppLogger.info(
          'Applying SQLite migration v$version (${statements.length} statements)',
          tag: 'Database',
        );
        for (final sql in statements) {
          await txn.execute(sql);
        }
      }
    });
  }
}
