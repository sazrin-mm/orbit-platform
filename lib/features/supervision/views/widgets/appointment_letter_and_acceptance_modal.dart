// ignore_for_file: deprecated_member_use

import 'package:flutter/material.dart';
import '../../../../design_system/orbit_colors.dart';
import '../../../../design_system/orbit_spacing.dart';
import '../../../../shared/widgets/orbit_badge.dart';
import '../../../../shared/services/pdf/official_letter_pdf_generator.dart';

enum OumAppointmentRoleType {
  internalAssessor,
  externalAssessor,
  internalExaminer,
  externalExaminer,
}

/// Official Institutional Appointment Letter & Acceptance Slip (Appendix A) Dialog.
/// Formatted strictly according to OUM templates in:
/// `local_reference/Letter and acceptance template`:
/// - LETTER MERGE_Appoinment Letter-Assessor_INTERNAL_New Template.docx
/// - LETTER MERGE_Appoinment Letter-Assessor_EXTERNAL_New Template.docx
/// - LETTER MERGE_Appoinment Letter-Examiner_INTERNAL_NEW TEMPLATE - Copy.docx
/// - LETTER MERGE_Appoinment Letter-Examiner_EXTERNAL_NEW TEMPLATE - Copy.docx
class AppointmentLetterAndAcceptanceModal extends StatefulWidget {
  final OumAppointmentRoleType roleType;
  final String referenceNumber;
  final String appointmentDate;
  final String recipientName;
  final String recipientTitle;
  final String recipientFaculty;
  final String recipientInstitution;
  final String recipientAddress;
  final String recipientEmail;
  final String recipientPhone;
  final String candidateName;
  final String candidateMatric;
  final String candidateProgramme;
  final String thesisTitle;
  final String sessionDate;
  final String sessionTime;
  final String submissionDateline;
  final bool isAccepted;
  final String? acceptedDate;
  final VoidCallback? onAcceptAppointment;

  const AppointmentLetterAndAcceptanceModal({
    super.key,
    required this.roleType,
    required this.referenceNumber,
    required this.appointmentDate,
    required this.recipientName,
    this.recipientTitle = 'Dr.',
    required this.recipientFaculty,
    this.recipientInstitution = 'Open University Malaysia',
    this.recipientAddress = 'Menara OUM, Block C, Kelana Jaya Centre Point, Jalan SS7/19, Kelana Jaya, 47301 Petaling Jaya, Selangor',
    this.recipientEmail = 'dr_nusrah@oum.edu.my',
    this.recipientPhone = '03-7801 1234',
    required this.candidateName,
    required this.candidateMatric,
    required this.candidateProgramme,
    required this.thesisTitle,
    required this.sessionDate,
    required this.sessionTime,
    required this.submissionDateline,
    this.isAccepted = false,
    this.acceptedDate,
    this.onAcceptAppointment,
  });

  static Future<void> show(
    BuildContext context, {
    required OumAppointmentRoleType roleType,
    required String referenceNumber,
    required String appointmentDate,
    required String recipientName,
    String recipientTitle = 'Dr.',
    required String recipientFaculty,
    String recipientInstitution = 'Open University Malaysia',
    String recipientAddress = 'Menara OUM, Block C, Kelana Jaya Centre Point, Jalan SS7/19, Kelana Jaya, 47301 Petaling Jaya, Selangor',
    String recipientEmail = 'dr_nusrah@oum.edu.my',
    String recipientPhone = '03-7801 1234',
    required String candidateName,
    required String candidateMatric,
    required String candidateProgramme,
    required String thesisTitle,
    required String sessionDate,
    required String sessionTime,
    required String submissionDateline,
    bool isAccepted = false,
    String? acceptedDate,
    VoidCallback? onAcceptAppointment,
    int initialTab = 0,
  }) {
    return showDialog(
      context: context,
      barrierDismissible: true,
      builder: (ctx) => Dialog(
        insetPadding: const EdgeInsets.symmetric(horizontal: 32, vertical: 24),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        child: SizedBox(
          width: 980,
          height: 840,
          child: AppointmentLetterAndAcceptanceModal(
            roleType: roleType,
            referenceNumber: referenceNumber,
            appointmentDate: appointmentDate,
            recipientName: recipientName,
            recipientTitle: recipientTitle,
            recipientFaculty: recipientFaculty,
            recipientInstitution: recipientInstitution,
            recipientAddress: recipientAddress,
            recipientEmail: recipientEmail,
            recipientPhone: recipientPhone,
            candidateName: candidateName,
            candidateMatric: candidateMatric,
            candidateProgramme: candidateProgramme,
            thesisTitle: thesisTitle,
            sessionDate: sessionDate,
            sessionTime: sessionTime,
            submissionDateline: submissionDateline,
            isAccepted: isAccepted,
            acceptedDate: acceptedDate,
            onAcceptAppointment: onAcceptAppointment,
          ),
        ),
      ),
    );
  }

  @override
  State<AppointmentLetterAndAcceptanceModal> createState() => _AppointmentLetterAndAcceptanceModalState();
}

class _AppointmentLetterAndAcceptanceModalState extends State<AppointmentLetterAndAcceptanceModal> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  late bool _acceptedState;

  bool get _isAssessor =>
      widget.roleType == OumAppointmentRoleType.internalAssessor ||
      widget.roleType == OumAppointmentRoleType.externalAssessor;

  bool get _isInternal =>
      widget.roleType == OumAppointmentRoleType.internalAssessor ||
      widget.roleType == OumAppointmentRoleType.internalExaminer;

  @override
  void initState() {
    super.initState();
    _acceptedState = widget.isAccepted;
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  void _triggerAcceptance() {
    setState(() {
      _acceptedState = true;
    });
    widget.onAcceptAppointment?.call();
    _tabController.animateTo(1);
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        backgroundColor: OrbitColors.success,
        content: Text('Appointment formally accepted! Acceptance Slip (Appendix A) generated and recorded.'),
        duration: Duration(seconds: 4),
      ),
    );
  }

  OfficialLetterRoleCategory get _roleCategory {
    switch (widget.roleType) {
      case OumAppointmentRoleType.internalAssessor:
        return OfficialLetterRoleCategory.internalAssessor;
      case OumAppointmentRoleType.externalAssessor:
        return OfficialLetterRoleCategory.externalAssessor;
      case OumAppointmentRoleType.internalExaminer:
        return OfficialLetterRoleCategory.internalExaminer;
      case OumAppointmentRoleType.externalExaminer:
        return OfficialLetterRoleCategory.externalExaminer;
    }
  }

  Future<void> _downloadOfferLetterPdf() async {
    try {
      await OfficialLetterPdfGenerator.downloadOfferLetterPdf(
        roleCategory: _roleCategory,
        referenceNumber: widget.referenceNumber,
        appointmentDate: widget.appointmentDate,
        recipientName: widget.recipientName,
        recipientTitle: widget.recipientTitle,
        recipientFaculty: widget.recipientFaculty,
        recipientInstitution: widget.recipientInstitution,
        recipientAddress: widget.recipientAddress,
        candidateName: widget.candidateName,
        candidateMatric: widget.candidateMatric,
        candidateProgramme: widget.candidateProgramme,
        thesisTitle: widget.thesisTitle,
        sessionDate: widget.sessionDate,
        sessionTime: widget.sessionTime,
        submissionDateline: widget.submissionDateline,
        honorariumAmount: _isInternal ? null : (_isAssessor ? 'RM 300.00' : 'RM 500.00'),
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            backgroundColor: OrbitColors.success,
            content: Row(
              children: [
                Icon(Icons.download_done_rounded, color: Colors.white, size: 20),
                SizedBox(width: 10),
                Expanded(child: Text('Official OUM Offer Letter (PDF) downloaded successfully.')),
              ],
            ),
            duration: Duration(seconds: 3),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: OrbitColors.critical,
            content: Text('Failed to download PDF: $e'),
          ),
        );
      }
    }
  }

  Future<void> _downloadAcceptanceSlipPdf() async {
    try {
      await OfficialLetterPdfGenerator.downloadAcceptanceSlipPdf(
        roleCategory: _roleCategory,
        referenceNumber: widget.referenceNumber,
        appointmentDate: widget.appointmentDate,
        recipientName: widget.recipientName,
        recipientTitle: widget.recipientTitle,
        recipientFaculty: widget.recipientFaculty,
        recipientInstitution: widget.recipientInstitution,
        recipientAddress: widget.recipientAddress,
        candidateName: widget.candidateName,
        candidateMatric: widget.candidateMatric,
        candidateProgramme: widget.candidateProgramme,
        thesisTitle: widget.thesisTitle,
        sessionDate: widget.sessionDate,
        sessionTime: widget.sessionTime,
        submissionDateline: widget.submissionDateline,
        honorariumAmount: _isInternal ? null : (_isAssessor ? 'RM 300.00' : 'RM 500.00'),
        acceptedDate: widget.acceptedDate ?? widget.appointmentDate,
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            backgroundColor: OrbitColors.success,
            content: Row(
              children: [
                Icon(Icons.download_done_rounded, color: Colors.white, size: 20),
                SizedBox(width: 10),
                Expanded(child: Text('Appendix A Acceptance Slip (PDF) downloaded successfully.')),
              ],
            ),
            duration: Duration(seconds: 3),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: OrbitColors.critical,
            content: Text('Failed to download PDF: $e'),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final roleTitle = _isAssessor
        ? (_isInternal ? 'Internal Assessor' : 'External Assessor')
        : (_isInternal ? 'Internal Examiner' : 'External Examiner');

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        backgroundColor: const Color(0xFF0F2A4A),
        foregroundColor: Colors.white,
        elevation: 1,
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: const Color(0xFF1E3A8A),
                borderRadius: BorderRadius.circular(4),
              ),
              child: const Text('OUMGC', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 12)),
            ),
            const SizedBox(width: 10),
            Text(
              'Official Appointment Dossier: $roleTitle',
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
            ),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.close),
            onPressed: () => Navigator.of(context).pop(),
          ),
        ],
        bottom: TabBar(
          controller: _tabController,
          labelColor: Colors.white,
          unselectedLabelColor: const Color(0xFF94A3B8),
          indicatorColor: OrbitColors.tealIlluminate,
          indicatorWeight: 3,
          tabs: [
            Tab(
              icon: const Icon(Icons.description_outlined, size: 18),
              text: '1. Official Letter of Appointment (${_isInternal ? "Internal" : "External"})',
            ),
            Tab(
              icon: const Icon(Icons.assignment_turned_in_outlined, size: 18),
              text: '2. Acceptance Slip (Appendix A) ${_acceptedState ? "• Endorsed" : "• Pending"}',
            ),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _buildLetterTab(),
          _buildAcceptanceSlipTab(),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // TAB 1: OFFICIAL LETTERHEAD APPOINTMENT LETTER
  // ---------------------------------------------------------------------------
  Widget _buildLetterTab() {
    final isAssessor = _isAssessor;
    final isInternal = _isInternal;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Center(
        child: Container(
          constraints: const BoxConstraints(maxWidth: 820),
          padding: const EdgeInsets.all(36),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(8),
            boxShadow: const [
              BoxShadow(color: Color(0x14000000), blurRadius: 16, offset: Offset(0, 4)),
            ],
            border: Border.all(color: const Color(0xFFE2E8F0)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Top Action Bar
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  OrbitBadge(
                    label: _acceptedState ? 'APPOINTMENT ACCEPTED & ACTIVE' : 'OFFER PENDING ACCEPTANCE',
                    variant: _acceptedState ? OrbitBadgeVariant.success : OrbitBadgeVariant.warning,
                  ),
                  Row(
                    children: [
                      OutlinedButton.icon(
                        onPressed: _downloadOfferLetterPdf,
                        icon: const Icon(Icons.download_rounded, size: 16),
                        label: const Text('Download Letterhead PDF'),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: const Color(0xFF0F2A4A),
                          side: const BorderSide(color: Color(0xFF0F2A4A)),
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                        ),
                      ),
                      if (!_acceptedState) ...[
                        const SizedBox(width: 10),
                        ElevatedButton.icon(
                          onPressed: _triggerAcceptance,
                          icon: const Icon(Icons.check_circle_rounded, size: 16),
                          label: const Text('Accept Appointment'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF16A34A),
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                          ),
                        ),
                      ],
                    ],
                  ),
                ],
              ),
              const Divider(height: 28),

              // OUM Official Letterhead
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 60,
                    height: 60,
                    decoration: BoxDecoration(
                      color: const Color(0xFF0F2A4A),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Center(
                      child: Text(
                        'OUM',
                        style: TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 16, letterSpacing: 1),
                      ),
                    ),
                  ),
                  const SizedBox(width: 16),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'OPEN UNIVERSITY MALAYSIA',
                          style: TextStyle(fontWeight: FontWeight.w900, fontSize: 16, color: Color(0xFF0F2A4A), letterSpacing: 0.8),
                        ),
                        SizedBox(height: 2),
                        Text(
                          'OUM GRADUATE CENTRE (OUMGC)',
                          style: TextStyle(fontWeight: FontWeight.w800, fontSize: 13, color: Color(0xFF007A87)),
                        ),
                        SizedBox(height: 2),
                        Text(
                          'Menara OUM, Block C, Kelana Jaya Centre Point, Jalan SS7/19, Kelana Jaya, 47301 Petaling Jaya, Selangor',
                          style: TextStyle(fontSize: 10.5, color: Color(0xFF64748B)),
                        ),
                        Text(
                          'Tel: 03-7801 1321 / 1324 • Email: oumgc@oum.edu.my • Web: www.oum.edu.my',
                          style: TextStyle(fontSize: 10.5, color: Color(0xFF64748B)),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              const Divider(thickness: 1.5, color: Color(0xFF0F2A4A)),
              const SizedBox(height: 12),

              // Ref, Confidential & Date
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('Ref: ${widget.referenceNumber.replaceAll('OUM/CGS/', 'OUM/OUMGC/')}', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: Color(0xFF334155))),
                  const Text('PRIVATE AND CONFIDENTIAL', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 11, color: Color(0xFFDC2626), letterSpacing: 0.5)),
                  Text('Date: ${widget.appointmentDate}', style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 12, color: Color(0xFF334155))),
                ],
              ),
              const SizedBox(height: 16),

              // Recipient Details
              Text(
                '${widget.recipientTitle.toUpperCase()} ${widget.recipientName.toUpperCase()}',
                style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13, color: Color(0xFF0F172A)),
              ),
              Text(widget.recipientFaculty, style: const TextStyle(fontSize: 12, color: Color(0xFF334155))),
              Text(widget.recipientInstitution, style: const TextStyle(fontSize: 12, color: Color(0xFF334155))),
              Text(widget.recipientAddress, style: const TextStyle(fontSize: 11.5, color: Color(0xFF475569))),
              const SizedBox(height: 14),

              Text('Dear ${widget.recipientTitle} ${widget.recipientName},', style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12.5)),
              const SizedBox(height: 10),

              // Subject
              Text(
                isAssessor
                    ? 'APPOINTMENT AS ${isInternal ? "INTERNAL" : "EXTERNAL"} ASSESSOR FOR ${widget.candidateProgramme.toUpperCase()} RESEARCH PROPOSAL, OPEN UNIVERSITY MALAYSIA'
                    : 'APPOINTMENT AS ${isInternal ? "INTERNAL" : "EXTERNAL"} EXAMINER FOR ${widget.candidateProgramme.toUpperCase()} THESIS, OPEN UNIVERSITY MALAYSIA',
                style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 13, color: Color(0xFF0F2A4A)),
              ),
              const SizedBox(height: 12),

              // Opening
              Text(
                isAssessor
                    ? 'We are pleased to inform you that you have been appointed as an assessor for the ${widget.candidateProgramme} proposal of the following student:'
                    : 'With reference to the above matter, we are pleased to inform you that OUM has agreed to appoint you as an ${isInternal ? "Internal" : "External"} Examiner for the ${widget.candidateProgramme} thesis of the following student:',
                style: const TextStyle(fontSize: 12.5, height: 1.5, color: Color(0xFF1E293B)),
              ),
              const SizedBox(height: 12),

              // Student Data Table Box
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: const Color(0xFFF1F5F9),
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(color: const Color(0xFFCBD5E1)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildMetaRow('Name of Student', widget.candidateName),
                    const SizedBox(height: 6),
                    _buildMetaRow('Matric No', widget.candidateMatric),
                    const SizedBox(height: 6),
                    _buildMetaRow('Programme', widget.candidateProgramme),
                    const SizedBox(height: 6),
                    _buildMetaRow('Title of ${isAssessor ? "Proposal" : "Thesis"}', widget.thesisTitle),
                  ],
                ),
              ),
              const SizedBox(height: 14),

              // Duties & Attachments
              Text(
                isAssessor
                    ? 'As an appointed assessor for the attached research proposal, you are kindly requested to:\n'
                      '1. Prepare a written assessment report based on the research proposal; and\n'
                      '2. Attend the Proposal Defence session.\n\n'
                      'For your reference, please find the following documents attached:\n'
                      '• Research Proposal Manuscript (Chapters 1–3)\n'
                      '• Acceptance Form (Appendix A)\n'
                      '• PGR11-1: Proposal Assessment Report and Guide for Proposal Assessment (Appendix B)'
                    : 'Terms and conditions are as follows:\n'
                      'Examination Duration & Submission of Thesis Report:\n'
                      'You are kindly requested to submit your Examiner\'s Report (Form PGR09) within ONE (1) month from the date of this letter. In exceptional cases, a maximum of TWO (2) months may be allowed.\n'
                      'Please submit your report on or before ${widget.submissionDateline}.\n'
                      'As part of the examination process, your attendance at the Viva Voce is also required.',
                style: const TextStyle(fontSize: 12.5, height: 1.55, color: Color(0xFF1E293B)),
              ),
              const SizedBox(height: 12),

              // Scheduling & Session
              Text(
                isAssessor
                    ? 'We would appreciate it if you could submit the completed assessment report by ${widget.submissionDateline} to facilitate further action.\n\n'
                      'The Proposal Defence is tentatively scheduled for ${widget.sessionDate}, at ${widget.sessionTime} via Google Meet. You will only be notified if there are any changes; otherwise, the session will proceed as scheduled.'
                    : 'The Viva Voce is tentatively scheduled for ${widget.sessionDate}, at ${widget.sessionTime} via Google Meet. You will only be notified if there are any changes; otherwise, the session will proceed as scheduled.',
                style: const TextStyle(fontSize: 12.5, height: 1.5, color: Color(0xFF1E293B)),
              ),
              const SizedBox(height: 12),

              // Honorarium Clause: Strictly applicable to External academics only (Internal academics perform duties without honorarium statement per official OUM template)
              if (!isInternal) ...[
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: const Color(0xFFEFF6FF),
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(color: const Color(0xFF93C5FD)),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.payments_outlined, color: Color(0xFF1D4ED8), size: 20),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          isAssessor
                              ? 'Fees (Honorarium): An honorarium of RM 300.00 will be paid upon completion of the assessment and submission of Form PGR11-1.'
                              : 'Fees (Honorarium): You will be paid an honorarium of RM 700.00 for one (1) thesis, subject to receipt of a complete thesis report by OUM.',
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: Color(0xFF1E40AF),
                            height: 1.4,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
              ],

              // Acceptance notice
              const Text(
                'If you are agreeable to the terms and conditions outlined above, kindly complete and sign the Acceptance of Appointment Form (Appendix A) and submit it to:\n'
                'Sazrin Bin Mohd Mohtar / Nor Munira Binti Mahmood\n'
                'Email: sazrin@oum.edu.my / normunira@oum.edu.my\n\n'
                'Please note that, in accordance with MQA requirements, you are required to submit the completed Acceptance Form to formally confirm your acceptance of the appointment. If you are unable to accept the appointment, kindly inform us and formally decline the appointment within seven (7) days from the date of this letter.',
                style: TextStyle(fontSize: 12, height: 1.5, color: Color(0xFF334155)),
              ),
              const SizedBox(height: 20),

              // Sign-off
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Yours faithfully,', style: TextStyle(fontSize: 12.5)),
                  const SizedBox(height: 10),
                  // Digital Verification Stamp for Assoc. Prof. Ts. Dr. Shishi Kumar Piaralal
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    margin: const EdgeInsets.only(bottom: 8),
                    decoration: BoxDecoration(
                      border: Border.all(color: const Color(0xFF0D9488), width: 1.2),
                      borderRadius: BorderRadius.circular(4),
                      color: const Color(0xFFF0FDFA),
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.verified_rounded, size: 14, color: Color(0xFF0F766E)),
                        SizedBox(width: 6),
                        Text(
                          'DIGITALLY SIGNED & VERIFIED',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w900,
                            color: Color(0xFF0F766E),
                            letterSpacing: 0.5,
                          ),
                        ),
                        SizedBox(width: 8),
                        Text(
                          '• OUMGC ACADEMIC GOVERNANCE VAULT',
                          style: TextStyle(fontSize: 10, color: Color(0xFF475569), fontWeight: FontWeight.w600),
                        ),
                      ],
                    ),
                  ),
                  const Text('Assoc. Prof. Ts. Dr. Shishi Kumar Piaralal', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 13, color: Color(0xFF0F2A4A))),
                  const Text('Director', style: TextStyle(fontSize: 12, color: Color(0xFF475569))),
                  const Text('OUM Graduate Centre (OUMGC)', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Color(0xFF0F2A4A))),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // TAB 2: ACCEPTANCE SLIP (APPENDIX A)
  // ---------------------------------------------------------------------------
  Widget _buildAcceptanceSlipTab() {
    final isAssessor = _isAssessor;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Center(
        child: Container(
          constraints: const BoxConstraints(maxWidth: 820),
          padding: const EdgeInsets.all(36),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(8),
            boxShadow: const [
              BoxShadow(color: Color(0x14000000), blurRadius: 16, offset: Offset(0, 4)),
            ],
            border: Border.all(color: const Color(0xFFE2E8F0)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header Controls
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  OrbitBadge(
                    label: _acceptedState ? 'APPENDIX A: FORMALLY ENDORSED & SUBMITTED' : 'APPENDIX A: ACTION REQUIRED',
                    variant: _acceptedState ? OrbitBadgeVariant.success : OrbitBadgeVariant.critical,
                  ),
                  Row(
                    children: [
                      OutlinedButton.icon(
                        onPressed: _downloadAcceptanceSlipPdf,
                        icon: const Icon(Icons.download_rounded, size: 16),
                        label: const Text('Download Appendix A (PDF)'),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: const Color(0xFF0F2A4A),
                          side: const BorderSide(color: Color(0xFF0F2A4A)),
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                        ),
                      ),
                      if (!_acceptedState) ...[
                        const SizedBox(width: 10),
                        ElevatedButton.icon(
                          onPressed: _triggerAcceptance,
                          icon: const Icon(Icons.check_circle_rounded, size: 16),
                          label: const Text('Confirm & Accept Appointment'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF16A34A),
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                          ),
                        ),
                      ],
                    ],
                  ),
                ],
              ),
              const Divider(height: 28),

              // Appendix A Top Label
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Appendix A',
                    style: TextStyle(fontWeight: FontWeight.w900, fontSize: 16, color: Color(0xFF0F2A4A)),
                  ),
                  Text('Date: ${widget.acceptedDate ?? widget.appointmentDate}', style: const TextStyle(fontSize: 12, color: Color(0xFF64748B), fontWeight: FontWeight.w600)),
                ],
              ),
              const SizedBox(height: 12),

              const Text('OUM Graduate Centre (OUMGC)', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Color(0xFF0F2A4A))),
              const Text('Open University Malaysia', style: TextStyle(fontSize: 12, color: Color(0xFF334155))),
              const Text('Tingkat 7, Blok C, Kompleks Kelana Centre Point, Jalan SS7/19, Kelana Jaya, 47301 Petaling Jaya, Selangor', style: TextStyle(fontSize: 11.5, color: Color(0xFF64748B))),
              const SizedBox(height: 8),
              const Text('Attn: Sazrin Bin Mohd Mohtar / Nor Munira Binti Mahmood', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
              const Text('Email: sazrin@oum.edu.my / normunira@oum.edu.my • Tel: 03-7801 1321 / 1324', style: TextStyle(fontSize: 11.5, color: Color(0xFF475569))),
              const SizedBox(height: 16),
              const Divider(),
              const SizedBox(height: 12),

              // Title of Slip
              Center(
                child: Text(
                  isAssessor
                      ? 'ACCEPTANCE OF PROPOSAL AND APPOINTMENT AS AN ASSESSOR'
                      : 'ACCEPTANCE OF THESIS AND APPOINTMENT AS AN EXAMINER',
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 14, color: Color(0xFF0F2A4A), letterSpacing: 0.5),
                ),
              ),
              const SizedBox(height: 16),

              // Acceptance Statement Box
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: _acceptedState ? const Color(0xFFECFDF5) : const Color(0xFFFFFBEB),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: _acceptedState ? const Color(0xFFA7F3D0) : const Color(0xFFFDE68A)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(
                          _acceptedState ? Icons.check_circle_rounded : Icons.pending_actions_rounded,
                          color: _acceptedState ? const Color(0xFF059669) : const Color(0xFFD97706),
                          size: 20,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          _acceptedState ? 'STATUS: FORMALLY ACCEPTED' : 'STATUS: PENDING ENDORSEMENT',
                          style: TextStyle(
                            fontWeight: FontWeight.w900,
                            fontSize: 12.5,
                            color: _acceptedState ? const Color(0xFF065F46) : const Color(0xFF92400E),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Text(
                      'I hereby accept the appointment as an ${isAssessor ? "Assessor" : "Examiner"} to:\n\n'
                      'i) Candidate: ${widget.candidateName} (${widget.candidateMatric})\n'
                      '   Programme: ${widget.candidateProgramme}\n\n'
                      'RESEARCH / THESIS TITLE:\n'
                      '${widget.thesisTitle}\n\n'
                      'I hereby acknowledge receipt of the ${isAssessor ? "proposal" : "thesis"} for examination.',
                      style: const TextStyle(fontSize: 12.5, height: 1.5, color: Color(0xFF1E293B)),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),

              // Signatory Details Block
              const Text('APPOINTED ACADEMIC DECLARATION & SIGNATURE:', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: Color(0xFF475569))),
              const SizedBox(height: 10),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: const Color(0xFFF8FAFC),
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(color: const Color(0xFFCBD5E1)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (_acceptedState) ...[
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(
                              color: const Color(0xFF16A34A),
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: const Text(
                              'DIGITALLY ENDORSED & SUBMITTED',
                              style: TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 10),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Text(
                            'Timestamp: ${widget.acceptedDate ?? DateTime.now().toLocal().toString().substring(0, 16)}',
                            style: const TextStyle(fontSize: 11, color: Color(0xFF059669), fontWeight: FontWeight.bold),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                    ],
                    _buildMetaRow('FULL NAME', '${widget.recipientTitle} ${widget.recipientName}'),
                    const SizedBox(height: 6),
                    _buildMetaRow('FACULTY / DEPARTMENT', widget.recipientFaculty),
                    const SizedBox(height: 6),
                    _buildMetaRow('INSTITUTION', widget.recipientInstitution),
                    const SizedBox(height: 6),
                    _buildMetaRow('OFFICE ADDRESS', widget.recipientAddress),
                    const SizedBox(height: 6),
                    _buildMetaRow('CONTACT NO', widget.recipientPhone),
                    const SizedBox(height: 6),
                    _buildMetaRow('EMAIL', widget.recipientEmail),
                    const SizedBox(height: 6),
                    _buildMetaRow('ORBIT AUDIT IDENTIFIER', 'ORBIT-ACC-${widget.candidateMatric}-${widget.referenceNumber.replaceAll('OUM/CGS/', 'OUM/OUMGC/').replaceAll('/', '-')}'),
                  ],
                ),
              ),
              const SizedBox(height: 20),

              // Bottom note
              const Text(
                'Note: This digital acceptance slip is stored in the ORBIT Academic Governance Repository. Both the appointed academic and the OUMGC Secretariat retain this permanent electronic record in compliance with institutional and MQA audit guidelines.',
                style: TextStyle(fontSize: 11, fontStyle: FontStyle.italic, color: Color(0xFF64748B), height: 1.4),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildMetaRow(String label, String value) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 180,
          child: Text(
            label,
            style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.bold, color: Color(0xFF64748B)),
          ),
        ),
        const Text(': ', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.bold)),
        Expanded(
          child: Text(
            value,
            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: Color(0xFF0F172A)),
          ),
        ),
      ],
    );
  }
}
