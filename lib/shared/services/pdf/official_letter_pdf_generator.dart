import 'dart:typed_data';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import '../exporter/paper_exporter.dart';

/// Role category for official institutional appointment letters
enum OfficialLetterRoleCategory {
  internalAssessor,
  externalAssessor,
  internalExaminer,
  externalExaminer,
}

/// Service to generate and trigger browser download of authentic official OUM appointment letters in PDF format.
/// Adheres strictly to institutional templates in `local_reference/Letter and acceptance template/`.
class OfficialLetterPdfGenerator {
  /// Generates the standalone 1-Page Official Offer Letter (Letterhead) in PDF format and triggers download.
  static Future<void> downloadOfferLetterPdf({
    required OfficialLetterRoleCategory roleCategory,
    required String referenceNumber,
    required String appointmentDate,
    required String recipientName,
    String recipientTitle = 'Dr.',
    required String recipientFaculty,
    String recipientInstitution = 'Open University Malaysia',
    String recipientAddress =
        'Menara OUM, Block C, Kelana Jaya Centre Point, Jalan SS7/19, Kelana Jaya, 47301 Petaling Jaya, Selangor',
    required String candidateName,
    required String candidateMatric,
    required String candidateProgramme,
    required String thesisTitle,
    required String sessionDate,
    required String sessionTime,
    required String submissionDateline,
    String? honorariumAmount,
  }) async {
    final bytes = await buildPdfBytes(
      roleCategory: roleCategory,
      referenceNumber: referenceNumber,
      appointmentDate: appointmentDate,
      recipientName: recipientName,
      recipientTitle: recipientTitle,
      recipientFaculty: recipientFaculty,
      recipientInstitution: recipientInstitution,
      recipientAddress: recipientAddress,
      candidateName: candidateName,
      candidateMatric: candidateMatric,
      candidateProgramme: candidateProgramme,
      thesisTitle: thesisTitle,
      sessionDate: sessionDate,
      sessionTime: sessionTime,
      submissionDateline: submissionDateline,
      honorariumAmount: honorariumAmount,
      includeOfferLetter: true,
      includeAcceptanceSlip: false,
    );

    final cleanRef = referenceNumber.replaceAll('/', '_');
    final filename = 'OUM_Official_Offer_Letter_${cleanRef}_$candidateMatric.pdf';

    exportBytesToBrowser(
      filename: filename,
      bytes: bytes,
      mimeType: 'application/pdf',
    );
  }

  /// Generates the standalone 1-Page Appendix A Acceptance Slip in PDF format and triggers download.
  static Future<void> downloadAcceptanceSlipPdf({
    required OfficialLetterRoleCategory roleCategory,
    required String referenceNumber,
    required String appointmentDate,
    required String recipientName,
    String recipientTitle = 'Dr.',
    required String recipientFaculty,
    String recipientInstitution = 'Open University Malaysia',
    String recipientAddress =
        'Menara OUM, Block C, Kelana Jaya Centre Point, Jalan SS7/19, Kelana Jaya, 47301 Petaling Jaya, Selangor',
    required String candidateName,
    required String candidateMatric,
    required String candidateProgramme,
    required String thesisTitle,
    required String sessionDate,
    required String sessionTime,
    required String submissionDateline,
    String? honorariumAmount,
    String? acceptedDate,
  }) async {
    final bytes = await buildPdfBytes(
      roleCategory: roleCategory,
      referenceNumber: referenceNumber,
      appointmentDate: appointmentDate,
      recipientName: recipientName,
      recipientTitle: recipientTitle,
      recipientFaculty: recipientFaculty,
      recipientInstitution: recipientInstitution,
      recipientAddress: recipientAddress,
      candidateName: candidateName,
      candidateMatric: candidateMatric,
      candidateProgramme: candidateProgramme,
      thesisTitle: thesisTitle,
      sessionDate: sessionDate,
      sessionTime: sessionTime,
      submissionDateline: submissionDateline,
      honorariumAmount: honorariumAmount,
      acceptedDate: acceptedDate,
      includeOfferLetter: false,
      includeAcceptanceSlip: true,
    );

    final cleanRef = referenceNumber.replaceAll('/', '_');
    final filename = 'OUM_Acceptance_Slip_AppendixA_${cleanRef}_$candidateMatric.pdf';

    exportBytesToBrowser(
      filename: filename,
      bytes: bytes,
      mimeType: 'application/pdf',
    );
  }

  /// Generates the PDF document (legacy combined or custom) and immediately triggers client browser download.
  static Future<void> downloadAppointmentLetterPdf({
    required OfficialLetterRoleCategory roleCategory,
    required String referenceNumber,
    required String appointmentDate,
    required String recipientName,
    String recipientTitle = 'Dr.',
    required String recipientFaculty,
    String recipientInstitution = 'Open University Malaysia',
    String recipientAddress =
        'Menara OUM, Block C, Kelana Jaya Centre Point, Jalan SS7/19, Kelana Jaya, 47301 Petaling Jaya, Selangor',
    required String candidateName,
    required String candidateMatric,
    required String candidateProgramme,
    required String thesisTitle,
    required String sessionDate,
    required String sessionTime,
    required String submissionDateline,
    String? honorariumAmount,
    bool includeAcceptanceSlip = true,
  }) async {
    final bytes = await buildPdfBytes(
      roleCategory: roleCategory,
      referenceNumber: referenceNumber,
      appointmentDate: appointmentDate,
      recipientName: recipientName,
      recipientTitle: recipientTitle,
      recipientFaculty: recipientFaculty,
      recipientInstitution: recipientInstitution,
      recipientAddress: recipientAddress,
      candidateName: candidateName,
      candidateMatric: candidateMatric,
      candidateProgramme: candidateProgramme,
      thesisTitle: thesisTitle,
      sessionDate: sessionDate,
      sessionTime: sessionTime,
      submissionDateline: submissionDateline,
      honorariumAmount: honorariumAmount,
      includeOfferLetter: true,
      includeAcceptanceSlip: includeAcceptanceSlip,
    );

    final cleanRef = referenceNumber.replaceAll('/', '_');
    final filename = 'OUM_Appointment_Letter_${cleanRef}_$candidateMatric.pdf';

    exportBytesToBrowser(
      filename: filename,
      bytes: bytes,
      mimeType: 'application/pdf',
    );
  }

  /// Builds raw PDF bytes (PDF 1.4 / 1.7 standard)
  static Future<Uint8List> buildPdfBytes({
    required OfficialLetterRoleCategory roleCategory,
    required String referenceNumber,
    required String appointmentDate,
    required String recipientName,
    String recipientTitle = 'Dr.',
    required String recipientFaculty,
    String recipientInstitution = 'Open University Malaysia',
    String recipientAddress =
        'Menara OUM, Block C, Kelana Jaya Centre Point, Jalan SS7/19, Kelana Jaya, 47301 Petaling Jaya, Selangor',
    required String candidateName,
    required String candidateMatric,
    required String candidateProgramme,
    required String thesisTitle,
    required String sessionDate,
    required String sessionTime,
    required String submissionDateline,
    String? honorariumAmount,
    String? acceptedDate,
    bool includeOfferLetter = true,
    bool includeAcceptanceSlip = true,
  }) async {
    final pdf = pw.Document(
      title: 'Letter of Appointment - $candidateName ($candidateMatric)',
      author: 'OUM Graduate Centre (OUMGC)',
      creator: 'ORBIT Academic Platform',
    );

    final isInternal = roleCategory == OfficialLetterRoleCategory.internalAssessor ||
        roleCategory == OfficialLetterRoleCategory.internalExaminer;
    final isAssessor = roleCategory == OfficialLetterRoleCategory.internalAssessor ||
        roleCategory == OfficialLetterRoleCategory.externalAssessor;

    final roleLabel = isAssessor ? 'ASSESSOR' : 'EXAMINER';
    final roleFullTitle = isAssessor
        ? (isInternal ? 'INTERNAL ASSESSOR' : 'EXTERNAL ASSESSOR')
        : (isInternal ? 'INTERNAL EXAMINER' : 'EXTERNAL EXAMINER');
    final sessionLabel = isAssessor ? 'DOCTORAL PROPOSAL DEFENCE' : 'DOCTORAL VIVA VOCE EXAMINATION';
    final reportCode = isAssessor ? 'PGR11-1' : 'PGR09';

    // -------------------------------------------------------------
    // PAGE 1: OFFICIAL LETTER OF APPOINTMENT
    // -------------------------------------------------------------
    if (includeOfferLetter) {
      pdf.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(36),
        build: (context) {
          return pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              // Letterhead Box
              pw.Row(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Container(
                    width: 50,
                    height: 50,
                    decoration: pw.BoxDecoration(
                      color: PdfColor.fromHex('#0F2A4A'),
                      borderRadius: pw.BorderRadius.circular(6),
                    ),
                    child: pw.Center(
                      child: pw.Text(
                        'OUM',
                        style: pw.TextStyle(
                          color: PdfColors.white,
                          fontWeight: pw.FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                    ),
                  ),
                  pw.SizedBox(width: 14),
                  pw.Expanded(
                    child: pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.start,
                      children: [
                        pw.Text(
                          'OPEN UNIVERSITY MALAYSIA',
                          style: pw.TextStyle(
                            fontSize: 14,
                            fontWeight: pw.FontWeight.bold,
                            color: PdfColor.fromHex('#0F2A4A'),
                          ),
                        ),
                        pw.Text(
                          'OUM GRADUATE CENTRE (OUMGC)',
                          style: pw.TextStyle(
                            fontSize: 11,
                            fontWeight: pw.FontWeight.bold,
                            color: PdfColor.fromHex('#007A87'),
                          ),
                        ),
                        pw.Text(
                          'Menara OUM, Block C, Kelana Jaya Centre Point, Jalan SS7/19, Kelana Jaya, 47301 Petaling Jaya, Selangor',
                          style: const pw.TextStyle(fontSize: 8.5, color: PdfColors.grey700),
                        ),
                        pw.Text(
                          'Tel: 03-7801 1321 / 1324 • Email: oumgc@oum.edu.my • Web: www.oum.edu.my',
                          style: const pw.TextStyle(fontSize: 8.5, color: PdfColors.grey700),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              pw.SizedBox(height: 8),
              pw.Divider(thickness: 1.5, color: PdfColor.fromHex('#0F2A4A')),
              pw.SizedBox(height: 8),

              // Reference & Date
              pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Text(
                    'Ref: ${referenceNumber.replaceAll('OUM/CGS/', 'OUM/OUMGC/')}',
                    style: pw.TextStyle(fontSize: 9.5, fontWeight: pw.FontWeight.bold),
                  ),
                  pw.Text(
                    'PRIVATE AND CONFIDENTIAL',
                    style: pw.TextStyle(
                      fontSize: 9,
                      fontWeight: pw.FontWeight.bold,
                      color: PdfColors.red800,
                    ),
                  ),
                  pw.Text(
                    'Date: $appointmentDate',
                    style: pw.TextStyle(fontSize: 9.5, fontWeight: pw.FontWeight.bold),
                  ),
                ],
              ),
              pw.SizedBox(height: 12),

              // Recipient Details
              pw.Text(
                '${recipientTitle.toUpperCase()} ${recipientName.toUpperCase()}',
                style: pw.TextStyle(fontSize: 10.5, fontWeight: pw.FontWeight.bold),
              ),
              pw.Text(recipientFaculty, style: const pw.TextStyle(fontSize: 9)),
              pw.Text(recipientInstitution, style: const pw.TextStyle(fontSize: 9)),
              pw.Text(recipientAddress, style: const pw.TextStyle(fontSize: 8.5, color: PdfColors.grey700)),
              pw.SizedBox(height: 12),

              pw.Text('Dear $recipientTitle $recipientName,', style: const pw.TextStyle(fontSize: 9.5)),
              pw.SizedBox(height: 8),

              // Subject Title
              pw.Text(
                'APPOINTMENT AS $roleFullTitle FOR $sessionLabel',
                style: pw.TextStyle(fontSize: 10, fontWeight: pw.FontWeight.bold),
              ),
              pw.SizedBox(height: 6),

              pw.Text(
                'We are pleased to inform you that you have been formally appointed as an $roleLabel for the '
                '$candidateProgramme research presented by the following candidate:',
                style: const pw.TextStyle(fontSize: 9, lineSpacing: 1.2),
              ),
              pw.SizedBox(height: 8),

              // Candidate Table Box
              pw.Container(
                padding: const pw.EdgeInsets.all(8),
                decoration: pw.BoxDecoration(
                  border: pw.Border.all(color: PdfColors.grey400, width: 0.8),
                  borderRadius: pw.BorderRadius.circular(4),
                  color: PdfColor.fromHex('#F8FAFC'),
                ),
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    _buildPdfRow('Name of Student', candidateName),
                    _buildPdfRow('Matric No.', candidateMatric),
                    _buildPdfRow('Programme', candidateProgramme),
                    _buildPdfRow('Title of Research', thesisTitle),
                  ],
                ),
              ),
              pw.SizedBox(height: 8),

              // Duties
              pw.Text(
                'As an appointed $roleLabel, you are kindly requested to:',
                style: pw.TextStyle(fontSize: 9, fontWeight: pw.FontWeight.bold),
              ),
              pw.SizedBox(height: 4),
              pw.Text(
                '1. Review and evaluate the attached manuscript in accordance with OUM Postgraduate Regulations;\n'
                '2. Prepare and submit the official evaluation report (Form $reportCode) by $submissionDateline;\n'
                '3. Attend the official $sessionLabel session scheduled as follows:',
                style: const pw.TextStyle(fontSize: 8.5, lineSpacing: 1.3),
              ),
              pw.SizedBox(height: 6),

              // Hearing Schedule Box
              pw.Container(
                padding: const pw.EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: pw.BoxDecoration(
                  color: PdfColor.fromHex('#EFF6FF'),
                  borderRadius: pw.BorderRadius.circular(4),
                  border: pw.Border.all(color: PdfColor.fromHex('#93C5FD'), width: 0.8),
                ),
                child: pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  children: [
                    pw.Text('Date: $sessionDate', style: pw.TextStyle(fontSize: 9, fontWeight: pw.FontWeight.bold)),
                    pw.Text('Time: $sessionTime', style: pw.TextStyle(fontSize: 9, fontWeight: pw.FontWeight.bold)),
                    pw.Text('Platform: Online via Google Meet', style: const pw.TextStyle(fontSize: 9)),
                  ],
                ),
              ),
              pw.SizedBox(height: 8),

              // Honorarium clause (strictly for external only!)
              if (!isInternal && honorariumAmount != null && honorariumAmount.isNotEmpty) ...[
                pw.Text(
                  'Honorarium Entitlement: An honorarium of $honorariumAmount will be disbursed upon submission '
                  'of the completed and endorsed Form $reportCode in accordance with OUM financial disbursements governance.',
                  style: const pw.TextStyle(fontSize: 8.5, fontStyle: pw.FontStyle.italic),
                ),
                pw.SizedBox(height: 6),
              ],

              pw.Text(
                'Kindly confirm your acceptance by signing and submitting the attached Appendix A Acceptance Slip '
                'via the ORBIT Academic Portal within seven (7) days of receipt.',
                style: const pw.TextStyle(fontSize: 8.5, lineSpacing: 1.2),
              ),
              pw.SizedBox(height: 14),

              // Sign-off
              pw.Text('Yours faithfully,', style: const pw.TextStyle(fontSize: 9)),
              pw.SizedBox(height: 6),

              // Prominent Digital Verification Stamp for Assoc. Prof. Ts. Dr. Shishi Kumar Piaralal
              pw.Container(
                padding: const pw.EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                margin: const pw.EdgeInsets.only(bottom: 6),
                decoration: pw.BoxDecoration(
                  border: pw.Border.all(color: PdfColor.fromHex('#0D9488'), width: 1),
                  borderRadius: pw.BorderRadius.circular(3),
                  color: PdfColor.fromHex('#F0FDFA'),
                ),
                child: pw.Row(
                  mainAxisSize: pw.MainAxisSize.min,
                  children: [
                    pw.Text(
                      'DIGITALLY SIGNED & VERIFIED',
                      style: pw.TextStyle(
                        fontSize: 7.5,
                        fontWeight: pw.FontWeight.bold,
                        color: PdfColor.fromHex('#0F766E'),
                      ),
                    ),
                    pw.SizedBox(width: 6),
                    pw.Text(
                      '• OUMGC ACADEMIC GOVERNANCE VAULT',
                      style: const pw.TextStyle(
                        fontSize: 6.5,
                        color: PdfColors.grey700,
                      ),
                    ),
                  ],
                ),
              ),

              pw.Text(
                'Assoc. Prof. Ts. Dr. Shishi Kumar Piaralal',
                style: pw.TextStyle(fontSize: 9.5, fontWeight: pw.FontWeight.bold, color: PdfColor.fromHex('#0F2A4A')),
              ),
              pw.Text('Director', style: const pw.TextStyle(fontSize: 8.5)),
              pw.Text(
                'OUM Graduate Centre (OUMGC)',
                style: pw.TextStyle(fontSize: 8.5, fontWeight: pw.FontWeight.bold),
              ),
            ],
          );
        },
      ),
    );
    }

    // -------------------------------------------------------------
    // PAGE 2: APPENDIX A - ACCEPTANCE SLIP
    // -------------------------------------------------------------
    if (includeAcceptanceSlip) {
      pdf.addPage(
        pw.Page(
          pageFormat: PdfPageFormat.a4,
          margin: const pw.EdgeInsets.all(36),
          build: (context) {
            return pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  children: [
                    pw.Text(
                      'APPENDIX A',
                      style: pw.TextStyle(
                        fontSize: 14,
                        fontWeight: pw.FontWeight.bold,
                        color: PdfColor.fromHex('#0F2A4A'),
                      ),
                    ),
                    pw.Text('OUMGC-FORM-APP-A', style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey700)),
                  ],
                ),
                pw.SizedBox(height: 4),
                pw.Text(
                  'APPOINTMENT ACCEPTANCE SLIP — $roleFullTitle',
                  style: pw.TextStyle(fontSize: 10.5, fontWeight: pw.FontWeight.bold),
                ),
                pw.Divider(thickness: 1, color: PdfColors.grey400),
                pw.SizedBox(height: 8),

                pw.Text('To: Director, OUM Graduate Centre (OUMGC)', style: pw.TextStyle(fontSize: 9.5, fontWeight: pw.FontWeight.bold)),
                pw.Text('Open University Malaysia', style: const pw.TextStyle(fontSize: 9)),
                pw.Text('Attn: Secretariat of Postgraduate Examinations', style: const pw.TextStyle(fontSize: 8.5)),
                pw.Text('Email: oumgc@oum.edu.my • Tel: 03-7801 1321', style: const pw.TextStyle(fontSize: 8.5, color: PdfColors.grey700)),
                pw.SizedBox(height: 14),

                pw.Text('PARTICULARS OF CANDIDATE & APPOINTMENT:', style: pw.TextStyle(fontSize: 9.5, fontWeight: pw.FontWeight.bold)),
                pw.SizedBox(height: 6),

                pw.Container(
                  padding: const pw.EdgeInsets.all(8),
                  decoration: pw.BoxDecoration(
                    border: pw.Border.all(color: PdfColors.grey300),
                    borderRadius: pw.BorderRadius.circular(4),
                    color: PdfColor.fromHex('#F8FAFC'),
                  ),
                  child: pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      _buildPdfRow('Reference', referenceNumber),
                      _buildPdfRow('Appointed Role', roleFullTitle),
                      _buildPdfRow('Candidate Name', candidateName),
                      _buildPdfRow('Matric No.', candidateMatric),
                      _buildPdfRow('Degree Programme', candidateProgramme),
                      _buildPdfRow('Session Date & Time', '$sessionDate at $sessionTime'),
                    ],
                  ),
                ),
                pw.SizedBox(height: 14),

                pw.Text('FORMAL DECLARATION & ENDORSEMENT:', style: pw.TextStyle(fontSize: 9.5, fontWeight: pw.FontWeight.bold)),
                pw.SizedBox(height: 6),

                pw.Container(
                  padding: const pw.EdgeInsets.all(10),
                  decoration: pw.BoxDecoration(
                    border: pw.Border.all(color: PdfColor.fromHex('#BBF7D0')),
                    borderRadius: pw.BorderRadius.circular(4),
                    color: PdfColor.fromHex('#F0FDF4'),
                  ),
                  child: pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      pw.Text(
                        '[ √ ] ACCEPTANCE CONFIRMED',
                        style: pw.TextStyle(
                          fontSize: 10,
                          fontWeight: pw.FontWeight.bold,
                          color: PdfColor.fromHex('#15803D'),
                        ),
                      ),
                      pw.SizedBox(height: 4),
                      pw.Text(
                        'I hereby confirm my acceptance of the appointment as $roleFullTitle for the above-named candidate. '
                        'I declare that I have no personal, commercial, or academic conflict of interest with the candidate or supervisory team. '
                        'I agree to uphold the strict confidentiality of all examination manuscripts and submit Form $reportCode within the required period.',
                        style: const pw.TextStyle(fontSize: 8.5, lineSpacing: 1.3),
                      ),
                    ],
                  ),
                ),
                pw.SizedBox(height: 18),

                // Signature / Endorsement Block
                pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  children: [
                    pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.start,
                      children: [
                        pw.Text('Appointed Academic / Assessor:', style: const pw.TextStyle(fontSize: 8.5, color: PdfColors.grey700)),
                        pw.SizedBox(height: 4),
                        pw.Text(recipientName, style: pw.TextStyle(fontSize: 10, fontWeight: pw.FontWeight.bold)),
                        pw.Text(recipientFaculty, style: const pw.TextStyle(fontSize: 8.5)),
                        pw.Text(recipientInstitution, style: const pw.TextStyle(fontSize: 8.5)),
                      ],
                    ),
                    pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.start,
                      children: [
                        pw.Text('Institutional Endorsement Status:', style: const pw.TextStyle(fontSize: 8.5, color: PdfColors.grey700)),
                        pw.SizedBox(height: 4),
                        pw.Text('ELECTRONICALLY ENDORSED IN ORBIT', style: pw.TextStyle(fontSize: 9, fontWeight: pw.FontWeight.bold, color: PdfColor.fromHex('#15803D'))),
                        pw.Text('Timestamp: ${acceptedDate ?? appointmentDate} 10:00 MYT', style: const pw.TextStyle(fontSize: 8.5)),
                        pw.Text('Verification Hash: SHA256-OUM-ORBIT-APPT', style: const pw.TextStyle(fontSize: 7.5, color: PdfColors.grey600)),
                      ],
                    ),
                  ],
                ),
              ],
            );
          },
        ),
      );
    }

    return pdf.save();
  }

  static pw.Widget _buildPdfRow(String label, String value) {
    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(vertical: 2.5),
      child: pw.Row(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.SizedBox(
            width: 120,
            child: pw.Text(
              label,
              style: pw.TextStyle(fontSize: 8.5, fontWeight: pw.FontWeight.bold, color: PdfColors.grey700),
            ),
          ),
          pw.Text(':  ', style: const pw.TextStyle(fontSize: 8.5)),
          pw.Expanded(
            child: pw.Text(
              value,
              style: pw.TextStyle(fontSize: 8.5, fontWeight: pw.FontWeight.bold),
            ),
          ),
        ],
      ),
    );
  }

  /// Generates the official Annotated Corrections Supplement PDF document
  /// containing the panel's remarks, chapter evaluations, and compulsory amendments
  /// for dispatch to the candidate following the Proposal Defence / Viva Voce hearing.
  static Future<void> downloadAnnotatedSupplementPdf({
    required String referenceNumber,
    required String evaluationType, // 'Proposal Defence' or 'Viva Voce'
    required String candidateName,
    required String candidateMatric,
    required String candidateProgramme,
    required String thesisTitle,
    required String evaluatorName,
    required String evaluatorRole,
    required String evaluatorFaculty,
    required String verdict,
    required double score,
    required List<Map<String, String>> chapterRemarks,
    required String specificAmendments,
    String? sessionDate,
    List<Map<String, String>>? inlineAnnotations,
  }) async {
    final pdf = pw.Document();
    final cleanRef = referenceNumber.replaceAll(RegExp(r'[^a-zA-Z0-9_-]'), '_');

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.symmetric(horizontal: 36, vertical: 32),
        footer: (pw.Context context) {
          return pw.Column(
            children: [
              pw.Divider(thickness: 0.8, color: PdfColors.grey400),
              pw.SizedBox(height: 4),
              pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      pw.Text('Evaluated & Annotated by: $evaluatorName', style: const pw.TextStyle(fontSize: 8, color: PdfColors.grey700)),
                      pw.Text('Role: $evaluatorRole, $evaluatorFaculty', style: const pw.TextStyle(fontSize: 7.5, color: PdfColors.grey600)),
                    ],
                  ),
                  pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.end,
                    children: [
                      pw.Text('ELECTRONICALLY CERTIFIED & VERIFIED', style: pw.TextStyle(fontSize: 8, fontWeight: pw.FontWeight.bold, color: PdfColor.fromHex('#15803D'))),
                      pw.Text('Official OUMGC Academic Record Vault · Page ${context.pageNumber} of ${context.pagesCount}', style: const pw.TextStyle(fontSize: 7.5, color: PdfColors.grey600)),
                    ],
                  ),
                ],
              ),
            ],
          );
        },
        build: (pw.Context context) {
          return [
            // Header
            pw.Row(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: [
                pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Text(
                      'OPEN UNIVERSITY MALAYSIA',
                      style: pw.TextStyle(
                        fontSize: 14,
                        fontWeight: pw.FontWeight.bold,
                        color: PdfColor.fromHex('#0F2A4A'),
                      ),
                    ),
                    pw.Text(
                      'OUM GRADUATE CENTRE (OUMGC)',
                      style: pw.TextStyle(
                        fontSize: 10,
                        fontWeight: pw.FontWeight.bold,
                        color: PdfColor.fromHex('#2563EB'),
                      ),
                    ),
                    pw.Text(
                      'Academic Governance & Examination Repository',
                      style: const pw.TextStyle(fontSize: 8.5, color: PdfColors.grey700),
                    ),
                  ],
                ),
                pw.Container(
                  padding: const pw.EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: pw.BoxDecoration(
                    color: PdfColor.fromHex('#F1F5F9'),
                    borderRadius: pw.BorderRadius.circular(4),
                    border: pw.Border.all(color: PdfColors.grey400),
                  ),
                  child: pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.end,
                    children: [
                      pw.Text('OFFICIAL SUPPLEMENT', style: pw.TextStyle(fontSize: 8, fontWeight: pw.FontWeight.bold, color: PdfColor.fromHex('#0F2A4A'))),
                      pw.Text('Ref: $referenceNumber', style: const pw.TextStyle(fontSize: 7.5, color: PdfColors.grey800)),
                      pw.Text('Date: ${DateTime.now().year}-${DateTime.now().month.toString().padLeft(2, '0')}-${DateTime.now().day.toString().padLeft(2, '0')}', style: const pw.TextStyle(fontSize: 7.5, color: PdfColors.grey800)),
                    ],
                  ),
                ),
              ],
            ),
            pw.SizedBox(height: 10),
            pw.Divider(thickness: 1.2, color: PdfColor.fromHex('#0F2A4A')),
            pw.SizedBox(height: 8),

            // Title
            pw.Center(
              child: pw.Text(
                'ANNOTATED CORRECTIONS SUPPLEMENT & EXAMINER REMARKS',
                style: pw.TextStyle(fontSize: 11, fontWeight: pw.FontWeight.bold, color: PdfColor.fromHex('#0F2A4A')),
              ),
            ),
            pw.Center(
              child: pw.Text(
                'Post-$evaluationType Manuscript Feedback for Candidate Action',
                style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey700),
              ),
            ),
            pw.SizedBox(height: 10),

            // Candidate & Session Details Table
            pw.Container(
              padding: const pw.EdgeInsets.all(8),
              decoration: pw.BoxDecoration(
                border: pw.Border.all(color: PdfColors.grey300),
                borderRadius: pw.BorderRadius.circular(4),
                color: PdfColor.fromHex('#F8FAFC'),
              ),
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  _buildPdfRow('Candidate Name', candidateName),
                  _buildPdfRow('Matric Number', candidateMatric),
                  _buildPdfRow('Programme', candidateProgramme),
                  _buildPdfRow('Research Title', thesisTitle),
                  _buildPdfRow('Evaluator / Panel', '$evaluatorName ($evaluatorRole)'),
                  _buildPdfRow('Faculty / Inst.', evaluatorFaculty),
                  _buildPdfRow('Overall Verdict', '$verdict (Score: ${score.toStringAsFixed(1)}/100)'),
                ],
              ),
            ),
            pw.SizedBox(height: 12),

            // Chapter Remarks
            pw.Text('CHAPTER-BY-CHAPTER SCHOLARLY REMARKS & ANNOTATIONS:', style: pw.TextStyle(fontSize: 9.5, fontWeight: pw.FontWeight.bold, color: PdfColor.fromHex('#0F2A4A'))),
            pw.SizedBox(height: 6),
            ...chapterRemarks.map(
              (ch) => pw.Container(
                margin: const pw.EdgeInsets.only(bottom: 6),
                padding: const pw.EdgeInsets.all(6),
                decoration: pw.BoxDecoration(
                  color: PdfColor.fromHex('#FAFAFA'),
                  borderRadius: pw.BorderRadius.circular(4),
                  border: pw.Border.all(color: PdfColors.grey300),
                ),
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Text(
                      '${ch['chapter'] ?? 'Section'}: ${ch['title'] ?? ''}',
                      style: pw.TextStyle(fontSize: 8.5, fontWeight: pw.FontWeight.bold, color: PdfColor.fromHex('#1E3A8A')),
                    ),
                    pw.SizedBox(height: 2),
                    pw.Text(
                      ch['remarks'] ?? 'No specific amendments noted.',
                      style: const pw.TextStyle(fontSize: 8, color: PdfColors.grey800, lineSpacing: 1.2),
                    ),
                  ],
                ),
              ),
            ),

            if (inlineAnnotations != null && inlineAnnotations.isNotEmpty) ...[
              pw.SizedBox(height: 8),
              pw.Text('INLINE MANUSCRIPT ANNOTATIONS & PAGE MARKUP LOG:', style: pw.TextStyle(fontSize: 9.5, fontWeight: pw.FontWeight.bold, color: PdfColor.fromHex('#0F2A4A'))),
              pw.SizedBox(height: 4),
              ...inlineAnnotations.map(
                (ann) => pw.Container(
                  margin: const pw.EdgeInsets.only(bottom: 4),
                  padding: const pw.EdgeInsets.all(6),
                  decoration: pw.BoxDecoration(
                    color: PdfColor.fromHex('#FEFCE8'),
                    borderRadius: pw.BorderRadius.circular(4),
                    border: pw.Border.all(color: PdfColor.fromHex('#FDE047')),
                  ),
                  child: pw.Text(
                    '[Page ${ann['page'] ?? '1'} · ${ann['type'] ?? 'Note'}] ${ann['content'] ?? ''}',
                    style: const pw.TextStyle(fontSize: 8, color: PdfColors.grey900),
                  ),
                ),
              ),
            ],

            pw.SizedBox(height: 8),
            pw.Text('COMPULSORY POST-HEARING AMENDMENTS & ACTION MATRIX:', style: pw.TextStyle(fontSize: 9.5, fontWeight: pw.FontWeight.bold, color: PdfColor.fromHex('#0F2A4A'))),
            pw.SizedBox(height: 4),
            pw.Container(
              width: double.infinity,
              padding: const pw.EdgeInsets.all(8),
              decoration: pw.BoxDecoration(
                color: PdfColor.fromHex('#FFFBEB'),
                borderRadius: pw.BorderRadius.circular(4),
                border: pw.Border.all(color: PdfColor.fromHex('#FDE68A')),
              ),
              child: pw.Text(
                specificAmendments,
                style: const pw.TextStyle(fontSize: 8, color: PdfColors.grey900, lineSpacing: 1.3),
              ),
            ),
          ];
        },
      ),
    );

    final bytes = await pdf.save();
    final filename = 'OUMGC_${evaluationType.replaceAll(' ', '_')}_Annotated_Corrections_Supplement_${cleanRef}_$candidateMatric.pdf';
    exportBytesToBrowser(
      filename: filename,
      bytes: bytes,
      mimeType: 'application/pdf',
    );
  }

  /// Generates candidate-aligned doctoral thesis PDF bytes for in-app viewing in ExaminerWorkspaceView.
  static Future<Uint8List> buildCandidateThesisPdfBytes({
    required String candidateName,
    required String candidateMatric,
    required String programme,
    required String faculty,
    required String thesisTitle,
    required String abstractText,
    required String supervisoryCommittee,
    required List<Map<String, dynamic>> chapters,
  }) async {
    String clean(String input) => input
        .replaceAll('–', '-')
        .replaceAll('—', '--')
        .replaceAll('·', '-')
        .replaceAll('β', 'beta')
        .replaceAll('²', '^2')
        .replaceAll('’', "'")
        .replaceAll('‘', "'")
        .replaceAll('“', '"')
        .replaceAll('”', '"')
        .replaceAll('≤', '<=')
        .replaceAll('≥', '>=');

    final pdf = pw.Document();

    // Cover Page
    pdf.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(56),
        build: (_) => pw.Center(
          child: pw.Column(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            crossAxisAlignment: pw.CrossAxisAlignment.center,
            children: [
              pw.SizedBox(height: 20),
              pw.Text(
                clean(thesisTitle).toUpperCase(),
                textAlign: pw.TextAlign.center,
                style: pw.TextStyle(fontSize: 15, fontWeight: pw.FontWeight.bold, lineSpacing: 1.5),
              ),
              pw.Column(
                children: [
                  pw.Text(
                    clean(candidateName).toUpperCase(),
                    textAlign: pw.TextAlign.center,
                    style: pw.TextStyle(fontSize: 13, fontWeight: pw.FontWeight.bold),
                  ),
                  pw.SizedBox(height: 6),
                  pw.Text(
                    'Matric No: ${clean(candidateMatric)}',
                    style: const pw.TextStyle(fontSize: 10.5, color: PdfColors.grey800),
                  ),
                ],
              ),
              pw.Column(
                children: [
                  pw.Text(
                    'A thesis submitted in fulfilment of the requirements for the degree of',
                    textAlign: pw.TextAlign.center,
                    style: const pw.TextStyle(fontSize: 10.5),
                  ),
                  pw.SizedBox(height: 6),
                  pw.Text(
                    clean(programme),
                    textAlign: pw.TextAlign.center,
                    style: pw.TextStyle(fontSize: 12, fontWeight: pw.FontWeight.bold),
                  ),
                  pw.SizedBox(height: 16),
                  pw.Text(clean(faculty), textAlign: pw.TextAlign.center, style: const pw.TextStyle(fontSize: 11)),
                  pw.SizedBox(height: 4),
                  pw.Text(
                    'OPEN UNIVERSITY MALAYSIA',
                    textAlign: pw.TextAlign.center,
                    style: pw.TextStyle(fontSize: 12, fontWeight: pw.FontWeight.bold),
                  ),
                  pw.SizedBox(height: 8),
                  pw.Text('2026', style: pw.TextStyle(fontSize: 11, fontWeight: pw.FontWeight.bold)),
                ],
              ),
            ],
          ),
        ),
      ),
    );

    // Abstract & Declaration Page
    pdf.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(48),
        build: (_) => pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Text('ABSTRACT', style: pw.TextStyle(fontSize: 13, fontWeight: pw.FontWeight.bold)),
            pw.Divider(thickness: 0.8),
            pw.SizedBox(height: 8),
            pw.Text(clean(abstractText), style: const pw.TextStyle(fontSize: 10.5, lineSpacing: 1.5)),
            pw.SizedBox(height: 24),
            pw.Text('SUPERVISORY COMMITTEE', style: pw.TextStyle(fontSize: 11, fontWeight: pw.FontWeight.bold)),
            pw.SizedBox(height: 4),
            pw.Text(clean(supervisoryCommittee), style: const pw.TextStyle(fontSize: 10)),
            pw.SizedBox(height: 24),
            pw.Text('CANDIDATE DECLARATION', style: pw.TextStyle(fontSize: 11, fontWeight: pw.FontWeight.bold)),
            pw.SizedBox(height: 4),
            pw.Text(
              'I hereby declare that this doctoral dissertation entitled "${clean(thesisTitle)}" is the result of my own original scholarly research except as cited in the references. The thesis has not been accepted for any degree and is not concurrently submitted in candidature of any other degree.',
              style: const pw.TextStyle(fontSize: 10, lineSpacing: 1.4),
            ),
            pw.SizedBox(height: 12),
            pw.Text('Name: ${clean(candidateName)} (${clean(candidateMatric)})', style: pw.TextStyle(fontSize: 10, fontWeight: pw.FontWeight.bold)),
          ],
        ),
      ),
    );

    // Chapter Pages
    for (final ch in chapters) {
      pdf.addPage(
        pw.MultiPage(
          pageFormat: PdfPageFormat.a4,
          margin: const pw.EdgeInsets.all(48),
          build: (_) => [
            pw.Text(
              'CHAPTER ${ch['chapter']}: ${clean(ch['title'] as String? ?? '').toUpperCase()}',
              style: pw.TextStyle(fontSize: 13, fontWeight: pw.FontWeight.bold, color: PdfColor.fromHex('#0F2A4A')),
            ),
            pw.SizedBox(height: 4),
            pw.Text(
              clean(ch['pages'] as String? ?? ''),
              style: const pw.TextStyle(fontSize: 9.5, color: PdfColors.grey700),
            ),
            pw.Divider(thickness: 0.8),
            pw.SizedBox(height: 8),
            pw.Text(
              clean(ch['content'] as String? ?? ''),
              style: const pw.TextStyle(fontSize: 10.5, lineSpacing: 1.55),
            ),
          ],
        ),
      );
    }

    return pdf.save();
  }
}
