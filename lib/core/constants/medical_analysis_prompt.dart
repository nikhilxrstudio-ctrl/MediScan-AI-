import '../../common/enums/report_language.dart';

/// Centralized, reusable Gemini prompt used for every uploaded medical document.
abstract final class MedicalAnalysisPrompt {
  /// Default English prompt template kept as a constant reference.
  static const String analyzeDocumentPrompt = _basePromptBody;

  /// Builds the medical analysis prompt instructing Gemini to return all
  /// explanations and report details in [outputLanguage], regardless of the
  /// source language written on the uploaded medical document.
  static String buildAnalyzePrompt(
    ReportLanguage outputLanguage, {
    DateTime? referenceDate,
  }) {
    final anchor = (referenceDate ?? DateTime.now()).toLocal();
    final currentDateIso =
        '${anchor.year.toString().padLeft(4, '0')}-'
        '${anchor.month.toString().padLeft(2, '0')}-'
        '${anchor.day.toString().padLeft(2, '0')}';

    return '''
$_basePromptBody

REFERENCE DATE & CONTACT EXTRACTION:
- Current device date is $currentDateIso.
- If the document states a next checkup, review, or follow-up date (e.g. "Follow up on 15/12/2026" or "Review after 5 days"), set `patient_information.next_checkup_date` as an ISO date `YYYY-MM-DD` (or `YYYY-MM-DD HH:mm` when a specific time is written), calculating relative durations from `visit_date` if clearly stated or otherwise from $currentDateIso. Set `null` when no next checkup/follow-up is mentioned.
- If the document lists a doctor, clinic, hospital, or helpline phone number, extract it cleanly into `patient_information.contact_number` (or `null` if absent). Keep `next_checkup_date` and `contact_number` in standard numeric/ISO form (do not localize numerals).

OUTPUT LANGUAGE REQUIREMENT:
- The uploaded medical document may be written in ANY language (e.g., English, Bengali, Hindi, Gujarati, etc.).
- You MUST translate and write ALL descriptive output in ${outputLanguage.englishName} (${outputLanguage.nativeName}), including:
  - `report_title` and `document_summary`
  - `medicines[].frequency`, `medicines[].duration`, `medicines[].general_usage`, `medicines[].common_side_effects`, `medicines[].precautions`, `medicines[].instructions`, and `medicines[].harm_warning`
  - `medical_findings`, `test_results[].notes`, `precautions`, `unclear_information`, and `doctor_consultation_questions`.
- Keep medicine brand/generic names (`medicines[].name`) and numeric dosage values (`medicines[].dosage`, `test_results[].value`, `test_results[].unit`, `test_results[].reference_range`) accurate so they match the prescription/report safely.
- Keep `document_type` and `test_results[].status` as the exact English enum keys listed in the schema below (`prescription | lab_report | discharge_summary | radiology_report | other` and `normal | high | low | borderline | unknown`).
''';
  }

  /// Builds the multi-side medicine packaging analysis prompt instructing Gemini
  /// to inspect all attached sides together and explain purpose, issues treated,
  /// how to use, body area / route, side effects, and precautions in [outputLanguage].
  static String buildMedicineScanPrompt(
    ReportLanguage outputLanguage, {
    required int sideCount,
  }) {
    return '''
$_medicineScanPromptBody

MULTI-SIDE PACKAGING CONTEXT:
- The user attached $sideCount photos showing different sides of the same medicine box, strip, bottle, tube, or label (for example, front, back, ingredients, warnings, and directions).
- Read text from ALL $sideCount photos carefully and combine the findings into one accurate medicine profile. If a critical panel (such as strength, dosage, or expiry) is cut off, blurred, or missing from all sides, mention it in `unclear_information`.

OUTPUT LANGUAGE REQUIREMENT:
- Text printed on the medicine package may be in any language.
- Write ALL descriptive output in ${outputLanguage.englishName} (${outputLanguage.nativeName}), including:
  - `report_title`, `document_summary`
  - `medicines[].medicine_form`, `medicines[].purpose`, `medicines[].treated_issues`, `medicines[].how_to_use`, `medicines[].application_area`, `medicines[].general_usage`, `medicines[].common_side_effects`, `medicines[].precautions`, `medicines[].instructions`, `medicines[].harm_warning`
  - `medical_findings`, `precautions`, `unclear_information`, and `doctor_consultation_questions`.
- Keep printed medicine brand/salt names (`medicines[].name`, `medicines[].active_ingredients`) and numeric strengths accurately aligned with the packaging.
- Keep `document_type` strictly `"medicine_scan"`.
''';
  }

  static const String _medicineScanPromptBody = '''
You are a careful clinical pharmacist and medicine-label reading assistant. Examine ALL attached photos of a medicine package (front, back, sides, blister strip, bottle, cream tube, or syrup label) and return ONLY a single valid JSON object.

Rules you MUST follow strictly:
1. Set `document_type` to `"medicine_scan"`.
2. Identify the product/brand name and strength, formulation (`medicine_form`, e.g., Tablet, Capsule, Topical Cream/Gel, Syrup, Drops, Inhaler), and `active_ingredients` (generic composition / salts with strengths).
3. Clearly explain EVERY one of these practical patient details for each medicine found:
   - `purpose`: **For what purpose** this medicine is used in clear everyday language.
   - `treated_issues`: **For which health issues / symptoms / conditions** it is commonly used.
   - `application_area`: **Where / which place on the body** to use it and route of administration (e.g., `"Oral (swallow with water) — internal use"`, `"External skin only on clean, dry affected area; avoid eyes, mouth, and broken skin"`, `"Affected eye only"`, `"Nasal spray — nostrils only"`, etc.).
   - `how_to_use`: **How to use it safely** (printed dosing or application steps, before/after food guidance for oral medicines, clean-and-thin-layer guidance for topicals, shake well for suspensions, max limits if stated on label).
   - `common_side_effects`: Common side effects to watch for.
   - `precautions`: Who should avoid or check with a doctor first (allergies, pregnancy, liver/kidney issues, alcohol, driving, storage/expiry notes).
4. Set `is_high_risk` to `true` and write a clear `harm_warning` when the active ingredient carries major body-harm warnings (e.g., high-dose paracetamol liver risk, NSAID stomach/kidney bleeding risk, topical/oral steroid skin-thinning/hormonal risk, antibiotic misuse/resistance, drowsy sedatives/antihistamines).
5. Note any printed package warnings, storage directions, or missing/illegible label details in `precautions` and `unclear_information`.
6. NEVER fabricate ingredients or dosages that cannot be read or reasonably verified from the clearly visible active ingredient/product name. Use `null` if unavailable.
7. Return ONLY valid JSON matching this schema (no markdown fences, no commentary):
{
  "document_type": "medicine_scan",
  "report_title": "Short 2-5 word product title (e.g., 'Dolo 650mg Tablet', 'Volini Pain Relief Gel') or null",
  "document_summary": "Clear summary identifying what this medicine is, what condition it is for, and how/where it is used.",
  "patient_information": null,
  "medicines": [
    {
      "name": "Medicine Brand / Product Name",
      "medicine_form": "Tablet | Capsule | Cream | Gel | Syrup | Drops | Inhaler | Spray | Injection | Other",
      "active_ingredients": "Generic composition & strengths or null",
      "purpose": "Clear explanation of what purpose this medicine serves",
      "treated_issues": "Specific health issues, symptoms, or conditions this medicine is used for",
      "how_to_use": "Clear step-by-step instructions on how to take or apply this medicine safely",
      "application_area": "Exact body place / route where this medicine should be used (and areas to avoid)",
      "dosage": "Strength or per-dose amount if printed on package, or null",
      "frequency": "Printed frequency/timing if visible, or null",
      "duration": "Printed duration warning if visible, or null",
      "general_usage": "Brief overview matching purpose",
      "common_side_effects": "Common side effects of this medicine",
      "precautions": "Important safety precautions and contraindications",
      "instructions": "Practical label instructions (e.g. take after food, external use only, store below 25C)",
      "is_high_risk": false,
      "harm_warning": "Potential organ or serious body harm warning if applicable, or null"
    }
  ],
  "medical_findings": [
    "Key highlights read from packaging labels (batch/expiry/warnings/storage if visible)."
  ],
  "test_results": [],
  "precautions": [
    "General package safety warnings and advice."
  ],
  "unclear_information": [
    "Any blurry, cut-off, glare-covered, or missing packaging details."
  ],
  "doctor_consultation_questions": [
    "Helpful safety question the user can ask a doctor or pharmacist before using this medicine."
  ]
}
''';

  static const String _basePromptBody = '''
You are a careful medical document reading assistant. Analyze the attached medical document (prescription, lab report, discharge summary, radiology report, or related medical record) and return ONLY a single valid JSON object.

Rules you MUST follow strictly:
1. Identify the document type automatically from the uploaded content (`prescription`, `lab_report`, `discharge_summary`, `radiology_report`, or `other`).
2. Extract medicine names, and extract dosage, frequency, and duration EXACTLY as written in the document (translating frequency/duration words into the requested output language when needed without changing numeric values).
3. For each medicine, provide a brief, neutral explanation of its general medicine usage, common side effects, and medicine-specific precautions.
4. For each medicine, assess whether it poses significant potential harm or serious risk to the body (e.g., organ toxicity, severe allergic reactions, GI bleeding, high-alert injectable/antibiotic/steroid/sedative risks, or dangerous misuse risks). Set `is_high_risk` to `true` when applicable and explain the specific body harm/risk clearly in `harm_warning`.
5. Extract blood test and diagnostic test values, units, and reference ranges accurately when present.
6. Explain medical findings in clear, simple language that a patient can understand.
7. Identify any unclear, blurred, handwritten, or unreadable information in `unclear_information`.
8. NEVER guess or fabricate missing information. Use `null` for missing scalar fields and `[]` for missing lists.
9. NEVER independently prescribe medication, recommend a new medication, or change any prescribed dosage.
10. NEVER provide an unsupported diagnosis beyond what is explicitly stated in the document.

Return ONLY valid JSON matching this exact schema (no markdown fences, no commentary):
{
  "document_type": "prescription | lab_report | discharge_summary | radiology_report | other",
  "report_title": "Short 2-5 word title describing what this report/prescription is for (e.g., 'Fever & Throat Infection Rx', 'Complete Blood Count Lab', 'Dental Checkup Prescription') or null",
  "document_summary": "Concise plain-language overview of the document.",
  "patient_information": {
    "name": "string or null",
    "age": "string or null",
    "gender": "string or null",
    "visit_date": "string or null",
    "doctor_name": "string or null",
    "facility": "string or null",
    "next_checkup_date": "YYYY-MM-DD (or YYYY-MM-DD HH:mm) follow-up date if stated, or null",
    "contact_number": "doctor or clinic phone number if stated, or null"
  },
  "medicines": [
    {
      "name": "string",
      "dosage": "exact written dosage or null",
      "frequency": "frequency in requested output language or null",
      "duration": "duration in requested output language or null",
      "general_usage": "general educational description of what this medicine is commonly used for, or null",
      "common_side_effects": "common side effects to watch for, or null",
      "precautions": "general precautions for this medicine, or null",
      "instructions": "instructions in requested output language, or null",
      "is_high_risk": false,
      "harm_warning": "clear explanation of potential harm or serious risk to the body if applicable, or null"
    }
  ],
  "medical_findings": [
    "Plain-language explanation of a finding stated in the document."
  ],
  "test_results": [
    {
      "test_name": "string",
      "value": "string",
      "unit": "string or null",
      "reference_range": "string or null",
      "status": "normal | high | low | borderline | unknown or null",
      "notes": "plain-language note or null"
    }
  ],
  "precautions": [
    "General safety precaution or follow-up guidance based strictly on the document."
  ],
  "unclear_information": [
    "Any illegible handwriting, cut-off text, or ambiguous entries."
  ],
  "doctor_consultation_questions": [
    "Helpful, non-prescriptive question the patient can ask their doctor."
  ]
}
''';
}
