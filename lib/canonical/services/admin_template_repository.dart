import 'package:flutter/foundation.dart';

/// Generated official letter output after token replacement from an authoritative source template.
class GeneratedLetter {
  const GeneratedLetter({
    required this.templateId,
    required this.templateName,
    required this.letterheadTitle,
    required this.centreIdentity,
    required this.referenceNumber,
    required this.appointmentDate,
    required this.assessorName,
    required this.assessorRole,
    required this.candidateName,
    required this.candidateId,
    required this.candidateProgramme,
    required this.candidateFaculty,
    required this.subject,
    required this.salutation,
    required this.mergedBody,
    required this.termsOfReference,
    required this.acceptanceStatusText,
    required this.isAccepted,
    this.acceptedDateText,
    this.acceptanceAuditTrail,
    required this.signatoryName,
    required this.signatoryTitle,
    required this.signatoryInstitution,
    required this.auditInformation,
    required this.templateVersion,
    this.isPrototypeSample = false,
    this.reportDueAtText,
    this.confirmedSessionDateText,
    this.confirmedSessionTimeText,
    this.meetingUrl,
    this.venue,
    this.letterVersion = 1,
  });

  final String templateId;
  final String templateName;
  final String letterheadTitle;
  final String centreIdentity;
  final String referenceNumber;
  final String appointmentDate;
  final String assessorName;
  final String assessorRole;
  final String candidateName;
  final String candidateId;
  final String candidateProgramme;
  final String candidateFaculty;
  final String subject;
  final String salutation;
  final String mergedBody;
  final List<String> termsOfReference;
  final String acceptanceStatusText;
  final bool isAccepted;
  final String? acceptedDateText;
  final String? acceptanceAuditTrail;
  final String signatoryName;
  final String signatoryTitle;
  final String signatoryInstitution;
  final String auditInformation;
  final String templateVersion;
  final bool isPrototypeSample;
  final String? reportDueAtText;
  final String? confirmedSessionDateText;
  final String? confirmedSessionTimeText;
  final String? meetingUrl;
  final String? venue;
  final int letterVersion;
}

/// Official Letter Template managed by OUMGC Administrator.
class AdminLetterTemplate {
  const AdminLetterTemplate({
    required this.templateId,
    required this.templateName,
    required this.documentType,
    required this.roleType,
    required this.programmeFacultyApplicability,
    required this.versionNumber,
    required this.effectiveDate,
    required this.isActive,
    required this.letterheadTitle,
    required this.centreIdentity,
    required this.salutationFormat,
    required this.bodyContentTemplate,
    required this.termsOfReference,
    required this.signatoryTitle,
    required this.signatoryName,
    required this.signatoryInstitution,
    required this.auditInformation,
    this.auditHistory = const [],
  });

  final String templateId;
  final String templateName;
  final String documentType; // e.g. 'Appointment Letter'
  final String roleType; // e.g. 'External Assessor', 'Internal Assessor'
  final String programmeFacultyApplicability; // e.g. 'Doctor of Business Administration (DBA) / Faculty of Business and Management (FAC-FBM)'
  final String versionNumber; // e.g. '2026.2'
  final DateTime effectiveDate;
  final bool isActive;
  final String letterheadTitle;
  final String centreIdentity;
  final String salutationFormat;
  final String bodyContentTemplate;
  final List<String> termsOfReference;
  final String signatoryTitle;
  final String signatoryName;
  final String signatoryInstitution;
  final String auditInformation;
  final List<String> auditHistory;

  String get roleApplicability => roleType;

  AdminLetterTemplate copyWith({
    String? templateId,
    String? templateName,
    String? documentType,
    String? roleType,
    String? programmeFacultyApplicability,
    String? versionNumber,
    DateTime? effectiveDate,
    bool? isActive,
    String? letterheadTitle,
    String? centreIdentity,
    String? salutationFormat,
    String? bodyContentTemplate,
    List<String>? termsOfReference,
    String? signatoryTitle,
    String? signatoryName,
    String? signatoryInstitution,
    String? auditInformation,
    List<String>? auditHistory,
  }) {
    return AdminLetterTemplate(
      templateId: templateId ?? this.templateId,
      templateName: templateName ?? this.templateName,
      documentType: documentType ?? this.documentType,
      roleType: roleType ?? this.roleType,
      programmeFacultyApplicability: programmeFacultyApplicability ?? this.programmeFacultyApplicability,
      versionNumber: versionNumber ?? this.versionNumber,
      effectiveDate: effectiveDate ?? this.effectiveDate,
      isActive: isActive ?? this.isActive,
      letterheadTitle: letterheadTitle ?? this.letterheadTitle,
      centreIdentity: centreIdentity ?? this.centreIdentity,
      salutationFormat: salutationFormat ?? this.salutationFormat,
      bodyContentTemplate: bodyContentTemplate ?? this.bodyContentTemplate,
      termsOfReference: termsOfReference ?? this.termsOfReference,
      signatoryTitle: signatoryTitle ?? this.signatoryTitle,
      signatoryName: signatoryName ?? this.signatoryName,
      signatoryInstitution: signatoryInstitution ?? this.signatoryInstitution,
      auditInformation: auditInformation ?? this.auditInformation,
      auditHistory: auditHistory ?? this.auditHistory,
    );
  }

  /// Generates the merged official letter using the active template structure and parameters.
  GeneratedLetter generateLetter({
    required String candidateName,
    required String candidateId,
    required String candidateProgramme,
    required String candidateFaculty,
    required String assessorName,
    required String assessorRole,
    required String referenceNumber,
    required DateTime appointmentDate,
    required String acceptanceStatus,
    required bool isAccepted,
    String? acceptedDateText,
    String? acceptanceAuditTrail,
    double? honorariumAmount,
    DateTime? sessionDate,
    String? sessionTime,
    String? meetingUrl,
    String? venue,
    DateTime? publicationDate,
    DateTime? reportDueAt,
    String? researchTitle,
    int letterVersion = 1,
    DateTime? acceptanceDeadline,
  }) {
    final dateStr = '${appointmentDate.year}-${appointmentDate.month.toString().padLeft(2, '0')}-${appointmentDate.day.toString().padLeft(2, '0')}';
    final pubDate = publicationDate ?? appointmentDate;
    final calcDueAt = reportDueAt ?? pubDate.add(const Duration(days: 30));
    final reportDueAtStr = '${calcDueAt.year}-${calcDueAt.month.toString().padLeft(2, '0')}-${calcDueAt.day.toString().padLeft(2, '0')}';
    final deadlineStr = acceptanceDeadline != null
        ? '${acceptanceDeadline.year}-${acceptanceDeadline.month.toString().padLeft(2, '0')}-${acceptanceDeadline.day.toString().padLeft(2, '0')}'
        : '2026-10-24';
    final sessionDateStr = sessionDate != null
        ? '${sessionDate.year}-${sessionDate.month.toString().padLeft(2, '0')}-${sessionDate.day.toString().padLeft(2, '0')}'
        : '2026-11-04';
    final timeStr = sessionTime ?? '10:00 AM - 12:00 PM';
    final meetStr = meetingUrl ?? 'https://meet.google.com/oum-dba-sazrin';
    final venueStr = venue ?? 'Online via Google Meet';
    final titleStr = researchTitle ?? 'MAXIMIZING JOB PERFORMANCE AMONG PUBLIC SECTOR EMPLOYEES IN MALAYSIA';

    var body = bodyContentTemplate;
    body = body.replaceAll('{{candidateName}}', candidateName);
    body = body.replaceAll('{{candidateMatric}}', candidateId);
    body = body.replaceAll('{{candidateId}}', candidateId);
    body = body.replaceAll('{{candidateProgramme}}', candidateProgramme);
    body = body.replaceAll('{{programme}}', candidateProgramme);
    body = body.replaceAll('{{candidateFaculty}}', candidateFaculty);
    body = body.replaceAll('{{programmeFaculty}}', candidateFaculty);
    body = body.replaceAll('{{assessorName}}', assessorName);
    body = body.replaceAll('{{assessorRole}}', assessorRole);
    body = body.replaceAll('{{referenceNumber}}', referenceNumber);
    body = body.replaceAll('{{appointmentDate}}', dateStr);
    body = body.replaceAll('{{acceptanceStatus}}', acceptanceStatus);
    body = body.replaceAll('{{signatoryName}}', signatoryName);
    body = body.replaceAll('{{signatoryTitle}}', signatoryTitle);
    body = body.replaceAll('{{signatoryInstitution}}', signatoryInstitution);
    body = body.replaceAll('{{reportDueAt}}', reportDueAtStr);
    body = body.replaceAll('{{sessionDate}}', sessionDateStr);
    body = body.replaceAll('{{sessionTime}}', timeStr);
    body = body.replaceAll('{{meetingUrl}}', meetStr);
    body = body.replaceAll('{{venue}}', venueStr);
    body = body.replaceAll('{{researchTitle}}', titleStr);
    body = body.replaceAll('{{title}}', '');
    body = body.replaceAll('{{name}}', assessorName);

    var salutation = salutationFormat;
    salutation = salutation.replaceAll('{{title}}', '');
    salutation = salutation.replaceAll('{{name}}', assessorName);
    salutation = salutation.replaceAll('{{assessorName}}', assessorName);

    // Merge Terms of Reference
    final mergedTor = termsOfReference.map((tor) {
      var item = tor;
      item = item.replaceAll('{{candidateName}}', candidateName);
      item = item.replaceAll('{{candidateMatric}}', candidateId);
      item = item.replaceAll('{{acceptanceDeadline}}', deadlineStr);
      item = item.replaceAll('{{sessionDate}}', sessionDateStr);
      item = item.replaceAll('{{sessionTime}}', timeStr);
      item = item.replaceAll('{{meetingUrl}}', meetStr);
      item = item.replaceAll('{{venue}}', venueStr);
      item = item.replaceAll('{{reportDueAt}}', reportDueAtStr);
      if (honorariumAmount != null && honorariumAmount > 0) {
        item = item.replaceAll('{{honorariumAmount}}', 'RM ${honorariumAmount.toStringAsFixed(2)}');
      }
      return item;
    }).toList();

    return GeneratedLetter(
      templateId: templateId,
      templateName: templateName,
      letterheadTitle: letterheadTitle,
      centreIdentity: centreIdentity,
      referenceNumber: referenceNumber,
      appointmentDate: dateStr,
      assessorName: assessorName,
      assessorRole: assessorRole,
      candidateName: candidateName,
      candidateId: candidateId,
      candidateProgramme: candidateProgramme,
      candidateFaculty: candidateFaculty,
      subject: 'APPOINTMENT AS ${assessorRole.toUpperCase()} FOR DOCTORAL PROPOSAL DEFENCE',
      salutation: salutation,
      mergedBody: body,
      termsOfReference: mergedTor,
      acceptanceStatusText: acceptanceStatus,
      isAccepted: isAccepted,
      acceptedDateText: acceptedDateText,
      acceptanceAuditTrail: acceptanceAuditTrail,
      signatoryName: signatoryName,
      signatoryTitle: signatoryTitle,
      signatoryInstitution: signatoryInstitution,
      auditInformation: auditInformation,
      templateVersion: versionNumber,
      isPrototypeSample: false,
      reportDueAtText: reportDueAtStr,
      confirmedSessionDateText: sessionDateStr,
      confirmedSessionTimeText: timeStr,
      meetingUrl: meetStr,
      venue: venueStr,
      letterVersion: letterVersion,
    );
  }
}

/// Administrator-Only Appointment Template Repository.
///
/// Features:
/// - Upload source template
/// - Template name and document type
/// - Role applicability
/// - Programme/faculty applicability
/// - Version number
/// - Effective date
/// - Active/inactive status
/// - Preview
/// - Audit history
/// - Dynamic letter merging
/// - "Prototype Demonstration Sample" fallback when no approved source template exists
class AdminTemplateRepository {
  AdminTemplateRepository._();

  static final List<AdminLetterTemplate> _templates = [];

  static bool _isInitialized = false;

  static void _ensureInitialized() {
    if (_isInitialized && _templates.isNotEmpty) return;
    _templates.clear();
    _templates.addAll(_buildInitialTemplates());
    _isInitialized = true;
  }

  static List<AdminLetterTemplate> _buildInitialTemplates() {
    return [
      // 1. External Assessor Template grounded in Appointment letter template -external Assessor_for orbit.docx
      AdminLetterTemplate(
        templateId: 'OUMGC-TPL-EXT-ASSESSOR-DOCX-2026',
        templateName: 'Official OUMGC Proposal Defence External Assessor Appointment Letter (DOCX Canonical)',
        documentType: 'Appointment Letter',
        roleType: 'External Assessor',
        programmeFacultyApplicability: 'Doctor of Business Administration (DBA) / Faculty of Business and Management (FAC-FBM)',
        versionNumber: '2026.3-DOCX',
        effectiveDate: DateTime(2026, 10, 1),
        isActive: true,
        letterheadTitle: 'OPEN UNIVERSITY MALAYSIA',
        centreIdentity: 'OUM GRADUATE CENTRE (OUMGC)',
        salutationFormat: 'Dear Prof./Assoc. Prof./Dr.,',
        bodyContentTemplate:
            'We are pleased to inform you that you have been appointed as an assessor for the {{programme}} proposal of the following student:\n\n'
            'Name of Student : {{candidateName}}\n'
            'Matric No : {{candidateMatric}}\n'
            'Name of the Programme : {{programme}}\n'
            'Title of Thesis : {{researchTitle}}\n\n'
            'As an appointed assessor for the attached research proposal, you are kindly requested to:\n'
            '1. Prepare the assessment report based on the research proposal; and\n'
            '2. Attend the Proposal Defence session.\n\n'
            'For your reference, please find the following documents attached:\n'
            '• Research Proposal\n'
            '• Acceptance Form (Appendix A)\n'
            '• PGR11-1: Proposal Assessment Report and Guide for Proposal Assessment (Appendix B)\n\n'
            'We would appreciate it if you could submit the completed assessment report by {{reportDueAt}} to facilitate further action.\n\n'
            'The Proposal Defence is scheduled for {{sessionDate}}, {{sessionTime}} via Google Meet ({{meetingUrl}}). You will only be notified if there are any changes; otherwise, the session will proceed as scheduled.\n\n'
            'An honorarium of RM 300.00 will be paid upon completion of the assessment.\n\n'
            'If you are agreeable to the terms and conditions outlined above, kindly complete and confirm your acceptance digitally via the ORBIT Academic Portal. If you are unable to accept the appointment, kindly inform us and formally decline the appointment within seven (7) days from the date of this letter.',
        termsOfReference: const [
          '1. Report Due Date: 30 calendar days from publication (Strict deadline: {{reportDueAt}}).',
          '2. Honorarium: An honorarium of RM 300.00 will be paid upon completion of the assessment and defence session.',
          '3. Confirmed Defence Session: {{sessionDate}}, {{sessionTime}} ({{meetingUrl}}).',
          '4. Confidentiality & Non-Disclosure: Research proposal materials are strictly confidential. Any conflict of interest must be formally declared to OUMGC.',
          '5. Attendance: You are requested to attend the virtual proposal defence session and participate in panel deliberations.',
        ],
        signatoryName: 'Assoc. Prof. Ts. Dr. Shishi Kumar A/L Piaralal',
        signatoryTitle: 'Director',
        signatoryInstitution: 'OUM Graduate Centre (OUMGC), Open University Malaysia',
        auditInformation:
            'Source Template: OUMGC-TPL-EXT-ASSESSOR-DOCX-2026 (v2026.3-DOCX · Grounded in uploaded DOCX · System Hash: SHA256:E89D017F)',
        auditHistory: const [
          '2026-10-01 08:30: Authoritative DOCX template uploaded and parsed by OUMGC Secretariat.',
          '2026-10-02 10:00: Approved by Senate Governance & OUMGC Director Assoc. Prof. Ts. Dr. Shishi Kumar.',
          '2026-10-10 09:00: Activated as authoritative source template for External Assessors.',
        ],
      ),

      // 2. Internal Assessor Template (Role-aware variant with honorarium completely stripped)
      AdminLetterTemplate(
        templateId: 'OUMGC-TPL-INT-ASSESSOR-DOCX-2026',
        templateName: 'Official OUMGC Proposal Defence Internal Assessor Appointment Letter (DOCX Canonical)',
        documentType: 'Appointment Letter',
        roleType: 'Internal Assessor',
        programmeFacultyApplicability: 'Doctor of Business Administration (DBA) / Faculty of Business and Management (FAC-FBM)',
        versionNumber: '2026.3-INT-DOCX',
        effectiveDate: DateTime(2026, 10, 1),
        isActive: true,
        letterheadTitle: 'OPEN UNIVERSITY MALAYSIA',
        centreIdentity: 'OUM GRADUATE CENTRE (OUMGC)',
        salutationFormat: 'Dear Prof./Assoc. Prof./Dr.,',
        bodyContentTemplate:
            'We are pleased to inform you that you have been appointed as an assessor for the {{programme}} proposal of the following student:\n\n'
            'Name of Student : {{candidateName}}\n'
            'Matric No : {{candidateMatric}}\n'
            'Name of the Programme : {{programme}}\n'
            'Title of Thesis : {{researchTitle}}\n\n'
            'As an appointed assessor for the attached research proposal, you are kindly requested to:\n'
            '1. Prepare the assessment report based on the research proposal; and\n'
            '2. Attend the Proposal Defence session.\n\n'
            'For your reference, please find the following documents attached:\n'
            '• Research Proposal\n'
            '• Acceptance Form (Appendix A)\n'
            '• PGR11-1: Proposal Assessment Report and Guide for Proposal Assessment (Appendix B)\n\n'
            'We would appreciate it if you could submit the completed assessment report by {{reportDueAt}} to facilitate further action.\n\n'
            'The Proposal Defence is scheduled for {{sessionDate}}, {{sessionTime}} via Google Meet ({{meetingUrl}}). You will only be notified if there are any changes; otherwise, the session will proceed as scheduled.\n\n'
            'If you are agreeable to the terms and conditions outlined above, kindly complete and confirm your acceptance digitally via the ORBIT Academic Portal. If you are unable to accept the appointment, kindly inform us and formally decline the appointment within seven (7) days from the date of this letter.',
        termsOfReference: const [
          '1. Report Due Date: 30 calendar days from publication (Strict deadline: {{reportDueAt}}).',
          '2. Confirmed Defence Session: {{sessionDate}}, {{sessionTime}} ({{meetingUrl}}).',
          '3. Institutional Academic Service: Internal academic duty rendered within postgraduate faculty portfolio duties.',
          '4. Confidentiality & Non-Disclosure: Research proposal materials are strictly confidential. Any conflict of interest must be formally declared to OUMGC.',
          '5. Attendance: You are requested to attend the virtual proposal defence session and participate in panel deliberations.',
        ],
        signatoryName: 'Assoc. Prof. Ts. Dr. Shishi Kumar A/L Piaralal',
        signatoryTitle: 'Director',
        signatoryInstitution: 'OUM Graduate Centre (OUMGC), Open University Malaysia',
        auditInformation:
            'Source Template: OUMGC-TPL-INT-ASSESSOR-DOCX-2026 (v2026.3-INT-DOCX · Grounded in uploaded DOCX without honorarium · System Hash: SHA256:F90E12B8)',
        auditHistory: const [
          '2026-10-01 08:45: Internal Assessor variant cloned from external DOCX with honorarium removed.',
          '2026-10-02 10:15: Approved by Senate Governance & OUMGC Director Assoc. Prof. Ts. Dr. Shishi Kumar.',
          '2026-10-10 09:00: Activated as authoritative source template for Internal Assessors.',
        ],
      ),

      // 3. Backward-compatible / Legacy External Template
      AdminLetterTemplate(
        templateId: 'OUMGC-TPL-ASSESSOR-2026-V2',
        templateName: 'Official OUMGC Proposal Defence External Assessor Appointment Letter (v2 Legacy)',
        documentType: 'Appointment Letter',
        roleType: 'External Assessor',
        programmeFacultyApplicability: 'Doctor of Business Administration (DBA) / Faculty of Business and Management (FAC-FBM)',
        versionNumber: '2026.2',
        effectiveDate: DateTime(2026, 1, 1),
        isActive: false,
        letterheadTitle: 'OPEN UNIVERSITY MALAYSIA',
        centreIdentity: 'OUM GRADUATE CENTRE (OUMGC)',
        salutationFormat: 'Dear {{name}},',
        bodyContentTemplate:
            'We have the honour to inform you that the Postgraduate Committee (PGC) of Open University Malaysia '
            'has formally appointed you as the External Assessor for the Proposal Defence evaluation of candidate '
            '{{candidateName}} (Matric ID: {{candidateMatric}}), registered for the {{candidateProgramme}} '
            'under the {{candidateFaculty}}.\n\n'
            'We would appreciate it if you could submit the completed assessment report by {{reportDueAt}} to facilitate further action.\n\n'
            'The Proposal Defence is scheduled for {{sessionDate}}, {{sessionTime}} via Google Meet ({{meetingUrl}}).\n\n'
            'An honorarium of RM 300.00 will be paid upon completion of the assessment.',
        termsOfReference: const [
          '1. Report Due Date: {{reportDueAt}}.',
          '2. Honorarium: RM 300.00 upon completion.',
        ],
        signatoryName: 'Assoc. Prof. Ts. Dr. Shishi Kumar A/L Piaralal',
        signatoryTitle: 'Director',
        signatoryInstitution: 'OUM Graduate Centre (OUMGC), Open University Malaysia',
        auditInformation: 'Source Template: OUMGC-TPL-ASSESSOR-2026-V2',
      ),

      // 4. Backward-compatible / Legacy Internal Template
      AdminLetterTemplate(
        templateId: 'OUMGC-TPL-ASSESSOR-INTERNAL-2026',
        templateName: 'Official OUMGC Proposal Defence Internal Assessor Appointment Letter (v1 Legacy)',
        documentType: 'Appointment Letter',
        roleType: 'Internal Assessor',
        programmeFacultyApplicability: 'Doctor of Business Administration (DBA) / Faculty of Business and Management (FAC-FBM)',
        versionNumber: '2026.1-INT',
        effectiveDate: DateTime(2026, 1, 1),
        isActive: false,
        letterheadTitle: 'OPEN UNIVERSITY MALAYSIA',
        centreIdentity: 'OUM GRADUATE CENTRE (OUMGC)',
        salutationFormat: 'Dear {{name}},',
        bodyContentTemplate:
            'We have the honour to inform you that the Postgraduate Committee (PGC) of Open University Malaysia '
            'has formally appointed you as the Internal Assessor for the Proposal Defence evaluation of candidate '
            '{{candidateName}} (Matric ID: {{candidateMatric}}), registered for the {{candidateProgramme}} '
            'under the {{candidateFaculty}}.\n\n'
            'We would appreciate it if you could submit the completed assessment report by {{reportDueAt}} to facilitate further action.\n\n'
            'The Proposal Defence is scheduled for {{sessionDate}}, {{sessionTime}} via Google Meet ({{meetingUrl}}).',
        termsOfReference: const [
          '1. Report Due Date: {{reportDueAt}}.',
          '2. Internal academic portfolio duty.',
        ],
        signatoryName: 'Assoc. Prof. Ts. Dr. Shishi Kumar A/L Piaralal',
        signatoryTitle: 'Director',
        signatoryInstitution: 'OUM Graduate Centre (OUMGC), Open University Malaysia',
        auditInformation: 'Source Template: OUMGC-TPL-ASSESSOR-INTERNAL-2026',
      ),

      // 5. External Examiner Template
      AdminLetterTemplate(
        templateId: 'OUMGC-TPL-EXAMINER-2026-V1',
        templateName: 'Official OUMGC Viva Voce External Examiner Appointment Letter',
        documentType: 'Appointment Letter',
        roleType: 'External Examiner',
        programmeFacultyApplicability: 'All Doctoral Programmes (PhD / DBA / EdD)',
        versionNumber: '2026.1',
        effectiveDate: DateTime(2026, 1, 1),
        isActive: true,
        letterheadTitle: 'OPEN UNIVERSITY MALAYSIA',
        centreIdentity: 'OUM GRADUATE CENTRE (OUMGC)',
        salutationFormat: 'Dear {{name}},',
        bodyContentTemplate:
            'We have the honour to inform you that the Senate of Open University Malaysia has appointed you '
            'as External Examiner for candidate {{candidateName}} ({{candidateMatric}}).',
        termsOfReference: const [
          '1. Examination Period: 6 weeks from thesis receipt.',
          '2. Honorarium: Disbursed as per OUM Senate Policy.',
          '3. Form PGR09 and PGR09-1 submission required.',
        ],
        signatoryName: 'Assoc. Prof. Ts. Dr. Shishi Kumar A/L Piaralal',
        signatoryTitle: 'Director',
        signatoryInstitution: 'OUM Graduate Centre (OUMGC), Open University Malaysia',
        auditInformation: 'Source Template: OUMGC-TPL-EXAMINER-2026-V1 (v2026.1 · Approved by Senate Secretariat)',
      ),
    ];
  }

  /// All registered templates in the repository
  static List<AdminLetterTemplate> getAllTemplates() {
    _ensureInitialized();
    return List.unmodifiable(_templates);
  }

  /// Retrieve template by unique templateId
  static AdminLetterTemplate? getById(String templateId) {
    _ensureInitialized();
    final match = _templates.cast<AdminLetterTemplate?>().firstWhere(
          (t) => t?.templateId == templateId,
          orElse: () => null,
        );
    if (match != null) return match;
    if (templateId == 'OUMGC-TPL-ASSESSOR-2026-V2') {
      return getActiveTemplate(roleType: 'External Assessor', documentType: 'Appointment Letter');
    }
    if (templateId == 'OUMGC-TPL-ASSESSOR-INTERNAL-2026') {
      return getActiveTemplate(roleType: 'Internal Assessor', documentType: 'Appointment Letter');
    }
    return null;
  }

  /// Retrieve the active template selected by OUMGC for a given role and document type.
  static AdminLetterTemplate? getActiveTemplate({
    required String roleType,
    required String documentType,
    String? programmeFaculty,
  }) {
    _ensureInitialized();
    final cleanRole = roleType.toLowerCase().trim();
    final cleanDoc = documentType.toLowerCase().trim();

    return _templates.cast<AdminLetterTemplate?>().firstWhere(
      (t) {
        if (t == null || !t.isActive) return false;
        final matchDoc = t.documentType.toLowerCase().trim() == cleanDoc;
        final matchRole = t.roleType.toLowerCase().trim() == cleanRole;
        if (!matchDoc || !matchRole) return false;
        if (programmeFaculty != null && programmeFaculty.isNotEmpty) {
          // If specific programme faculty given, prefer matching
          return t.programmeFacultyApplicability.toLowerCase().contains(programmeFaculty.toLowerCase());
        }
        return true;
      },
      orElse: () {
        // Fallback without faculty filter
        return _templates.cast<AdminLetterTemplate?>().firstWhere(
              (t) =>
                  t != null &&
                  t.isActive &&
                  t.roleType.toLowerCase().trim() == cleanRole &&
                  t.documentType.toLowerCase().trim() == cleanDoc,
              orElse: () => null,
            );
      },
    );
  }

  /// Retrieve a template by its unique ID
  static AdminLetterTemplate? getTemplateById(String templateId) {
    _ensureInitialized();
    try {
      return _templates.firstWhere((t) => t.templateId == templateId);
    } catch (_) {
      return null;
    }
  }

  /// Register or upload a source template
  static void registerTemplate(AdminLetterTemplate template, {String? uploadedBy}) {
    _ensureInitialized();
    final actor = uploadedBy ?? 'OUMGC Administrator';
    final timestamp = DateTime.now().toIso8601String().substring(0, 16);
    final historyEntry = '$timestamp: Registered / uploaded by $actor.';

    final updatedHistory = List<String>.from(template.auditHistory)..add(historyEntry);
    final updatedTemplate = template.copyWith(auditHistory: updatedHistory);

    final idx = _templates.indexWhere((t) => t.templateId == template.templateId);
    if (idx >= 0) {
      _templates[idx] = updatedTemplate;
    } else {
      _templates.add(updatedTemplate);
    }
  }

  /// Upload a new source template into the repository with administrative validation.
  static AdminLetterTemplate uploadSourceTemplate({
    required String templateName,
    required String documentType,
    required String roleApplicability,
    required String programmeFacultyApplicability,
    required String versionNumber,
    required DateTime effectiveDate,
    required String bodyContentTemplate,
    required List<String> termsOfReference,
    required String signatoryName,
    required String signatoryTitle,
    String letterheadTitle = 'OPEN UNIVERSITY MALAYSIA',
    String centreIdentity = 'CENTRE FOR GRADUATE STUDIES (CGS)',
    String signatoryInstitution = 'Open University Malaysia',
    bool makeActive = true,
    String? uploadedBy,
  }) {
    _ensureInitialized();
    final actor = uploadedBy ?? 'OUMGC Administrator';
    final timestamp = DateTime.now().toIso8601String().substring(0, 16);
    final id = 'OUMGC-TPL-UPLOAD-${DateTime.now().millisecondsSinceEpoch}';

    // If making active, deactivate existing active templates for this role
    if (makeActive) {
      for (int i = 0; i < _templates.length; i++) {
        if (_templates[i].roleType.toLowerCase().trim() == roleApplicability.toLowerCase().trim() &&
            _templates[i].documentType.toLowerCase().trim() == documentType.toLowerCase().trim()) {
          _templates[i] = _templates[i].copyWith(isActive: false);
        }
      }
    }

    final newTemplate = AdminLetterTemplate(
      templateId: id,
      templateName: templateName,
      documentType: documentType,
      roleType: roleApplicability,
      programmeFacultyApplicability: programmeFacultyApplicability,
      versionNumber: versionNumber,
      effectiveDate: effectiveDate,
      isActive: makeActive,
      letterheadTitle: letterheadTitle,
      centreIdentity: centreIdentity,
      salutationFormat: 'Dear {{name}},',
      bodyContentTemplate: bodyContentTemplate,
      termsOfReference: termsOfReference,
      signatoryName: signatoryName,
      signatoryTitle: signatoryTitle,
      signatoryInstitution: signatoryInstitution,
      auditInformation: 'Source Template: $id (v$versionNumber · Uploaded by $actor)',
      auditHistory: [
        '$timestamp: Source template created and uploaded by $actor.',
        if (makeActive) '$timestamp: Formally designated as ACTIVE template for $roleApplicability.',
      ],
    );

    _templates.add(newTemplate);
    return newTemplate;
  }

  /// Toggle active / inactive status of a template
  static void toggleActiveStatus(String templateId, bool isActive, {String? auditedBy}) {
    _ensureInitialized();
    final actor = auditedBy ?? 'OUMGC Administrator';
    final timestamp = DateTime.now().toIso8601String().substring(0, 16);

    final idx = _templates.indexWhere((t) => t.templateId == templateId);
    if (idx >= 0) {
      final old = _templates[idx];
      // If activating, deactivate others of same role & type
      if (isActive) {
        for (int i = 0; i < _templates.length; i++) {
          if (i != idx &&
              _templates[i].roleType.toLowerCase().trim() == old.roleType.toLowerCase().trim() &&
              _templates[i].documentType.toLowerCase().trim() == old.documentType.toLowerCase().trim()) {
            _templates[i] = _templates[i].copyWith(isActive: false);
          }
        }
      }

      final history = List<String>.from(old.auditHistory)
        ..add('$timestamp: Status toggled to ${isActive ? "ACTIVE" : "INACTIVE"} by $actor.');

      _templates[idx] = old.copyWith(
        isActive: isActive,
        auditHistory: history,
      );
    }
  }

  /// Select the active source template for a role
  static void setActiveTemplateForRole({
    required String roleType,
    required String documentType,
    required String templateId,
    String? modifiedBy,
  }) {
    _ensureInitialized();
    toggleActiveStatus(templateId, true, auditedBy: modifiedBy);
  }

  /// Fallback generator when no approved active source template exists.
  /// Shows "Prototype Demonstration Sample" and prevents presentation as an issued institutional letter.
  static GeneratedLetter createPrototypeDemonstrationSample({
    required String candidateName,
    required String candidateId,
    required String candidateProgramme,
    required String candidateFaculty,
    required String assessorName,
    required String assessorRole,
    required String referenceNumber,
    required DateTime appointmentDate,
    required String acceptanceStatus,
    required bool isAccepted,
    String? acceptedDateText,
    String? acceptanceAuditTrail,
  }) {
    final dateStr = '${appointmentDate.year}-${appointmentDate.month.toString().padLeft(2, '0')}-${appointmentDate.day.toString().padLeft(2, '0')}';
    return GeneratedLetter(
      templateId: 'PROTOTYPE-SAMPLE-NO-ACTIVE-TPL',
      templateName: 'Prototype Demonstration Sample (Unapproved)',
      letterheadTitle: 'DEMONSTRATION ONLY — NOT AN OFFICIAL APPOINTMENT LETTER',
      centreIdentity: 'No approved appointment template is available. OUMGC administrator action required.',
      referenceNumber: 'SAMPLE-DRAFT-$referenceNumber',
      appointmentDate: dateStr,
      assessorName: assessorName,
      assessorRole: assessorRole,
      candidateName: candidateName,
      candidateId: candidateId,
      candidateProgramme: candidateProgramme,
      candidateFaculty: candidateFaculty,
      subject: 'PROTOTYPE DEMONSTRATION SAMPLE: APPOINTMENT FOR PROPOSAL DEFENCE',
      salutation: 'Dear $assessorName,',
      mergedBody:
          'IMPORTANT NOTICE: This is a Prototype Demonstration Sample. No approved active source template '
          'is currently registered or active in the OUMGC Appointment Template Repository for $assessorRole.\n\n'
          'This placeholder demonstrates the structural layout for candidate $candidateName ($candidateId), '
          'registered for $candidateProgramme under $candidateFaculty.\n\n'
          'DO NOT present or circulate this document as an officially issued institutional appointment letter.',
      termsOfReference: const [
        '[DEMO] 1. Prototype sample only — not legally binding.',
        '[DEMO] 2. OUMGC template administrator must upload and activate an authoritative source template.',
      ],
      acceptanceStatusText: acceptanceStatus,
      isAccepted: isAccepted,
      acceptedDateText: acceptedDateText,
      acceptanceAuditTrail: acceptanceAuditTrail,
      signatoryName: 'PENDING SOURCE TEMPLATE APPROVAL',
      signatoryTitle: 'CGS Senate Secretariat',
      signatoryInstitution: 'Open University Malaysia',
      auditInformation: 'UNAPPROVED DRAFT — NO ACTIVE OUMGC TEMPLATE FOUND (System Check: Inactive)',
      templateVersion: 'DRAFT-SAMPLE',
      isPrototypeSample: true,
    );
  }

  /// Deactivates all templates for testing the Prototype Demonstration Sample fallback.
  @visibleForTesting
  static void deactivateAllForTesting() {
    _ensureInitialized();
    for (int i = 0; i < _templates.length; i++) {
      _templates[i] = _templates[i].copyWith(isActive: false);
    }
  }

  /// Reset repository to initial defaults
  @visibleForTesting
  static void resetDefaults() {
    _templates.clear();
    _templates.addAll(_buildInitialTemplates());
    _isInitialized = true;
  }
}
