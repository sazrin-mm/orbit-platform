import '../../../shared/services/master_paper_exporter.dart';
import 'package:flutter/material.dart';
import '../../../config/institution_config.dart';
import '../../../design_system/orbit_colors.dart';
import '../../../design_system/orbit_spacing.dart';
import '../../../design_system/orbit_typography.dart';
import '../../../shared/widgets/orbit_badge.dart';
import '../../../shared/widgets/orbit_card.dart';
import '../models/governance_models.dart';
import '../models/master_committee_paper.dart';
import '../view_models/governance_view_model.dart';
import 'presentation/orbit_presentation_view.dart';
import 'widgets/circular_resolution_vote_modal.dart';
import 'widgets/master_paper_preview_modal.dart';
import 'widgets/master_paper_table_templates.dart';

/// Pre-meeting review view for PGC members (Deans, Programme Directors, Committee Members).
///
/// Features:
/// 1. Strict faculty scoping: PGC members view only the master paper and programmes of their designated faculty.
/// 2. Displays the complete official Master Committee Paper (Header, Objective, Content, Attendance, Lampiran 1 table, Penutup).
/// 3. Enables pre-meeting feedback and remarks for URUS SETIA prior to deliberation.
/// 4. For Circular Resolution faculties (FTAS & FCA), provides digital support voting ("Disokong").
class PgcMemberPaperReviewView extends StatefulWidget {
  const PgcMemberPaperReviewView({
    super.key,
    required this.viewModel,
    this.faculty,
    this.initialFaculty,
    this.onNavigateBack,
  });

  final GovernanceViewModel viewModel;
  final String? faculty;
  final String? initialFaculty;
  final VoidCallback? onNavigateBack;

  @override
  State<PgcMemberPaperReviewView> createState() => _PgcMemberPaperReviewViewState();
}

class _PgcMemberPaperReviewViewState extends State<PgcMemberPaperReviewView> {
  late String _selectedFaculty;
  bool _isScopedToSingleFaculty = false;
  final Map<String, TextEditingController> _remarksControllers = {};
  final Map<String, CircularVoteOption?> _selectedVoteOptions = {};
  final Set<String> _endorsedCases = {};
  final Map<String, List<String>> _recordedFeedback = {};
  bool _isLandscape = true;
  bool _showFeedbackPanel = false;
  final TextEditingController _generalFeedbackController = TextEditingController();
  final List<String> _generalFeedbackList = [];

  final List<String> _allFaculties = [
    'Faculty of Education (FoE)',
    'Faculty of Business and Management (FBM)',
    'Faculty of Social Sciences & Humanities (FSSH)',
    'Faculty of Technology and Applied Sciences (FTAS)',
    'Faculty of Computing and Analytics (FCA)',
  ];

  @override
  void initState() {
    super.initState();
    widget.viewModel.reconcileWithApplicationsViewModel();

    final activeUser = InstitutionConfig.activeProfile;
    final nameUpper = activeUser.displayName.toUpperCase();
    final idUpper = activeUser.id.toUpperCase();

    // Determine authoritative faculty assignment for the active PGC member
    if (idUpper.contains('NUSRAH') || idUpper.contains('MUTALIB') || nameUpper.contains('NUSRAH') || nameUpper.contains('MUTALIB') || nameUpper.contains('ZAHIR') || idUpper.contains('FBM')) {
      _selectedFaculty = 'Faculty of Business and Management (FBM)';
      _isScopedToSingleFaculty = true;
    } else if (nameUpper.contains('HARVINDER') || nameUpper.contains('MAHANI') || idUpper.contains('FOE') || idUpper.contains('HARVINDER')) {
      _selectedFaculty = 'Faculty of Education (FoE)';
      _isScopedToSingleFaculty = true;
    } else if (nameUpper.contains('RAZIANA') || idUpper.contains('FTAS') || nameUpper.contains('AZMI')) {
      _selectedFaculty = 'Faculty of Technology and Applied Sciences (FTAS)';
      _isScopedToSingleFaculty = true;
    } else if (nameUpper.contains('NANTHA') || idUpper.contains('FCA') || nameUpper.contains('JASPAL') || nameUpper.contains('HAZALINA')) {
      _selectedFaculty = 'Faculty of Computing and Analytics (FCA)';
      _isScopedToSingleFaculty = true;
    } else if (nameUpper.contains('HAMIDAH') || idUpper.contains('FSSH') || nameUpper.contains('AZLI')) {
      _selectedFaculty = 'Faculty of Social Sciences & Humanities (FSSH)';
      _isScopedToSingleFaculty = true;
    } else {
      // Institutional Manager / Secretariat can inspect all faculties
      _selectedFaculty = 'Faculty of Business and Management (FBM)';
      _isScopedToSingleFaculty = false;
    }
  }

  @override
  void dispose() {
    for (final ctrl in _remarksControllers.values) {
      ctrl.dispose();
    }
    _generalFeedbackController.dispose();
    super.dispose();
  }

  TextEditingController _getController(String caseId) {
    return _remarksControllers.putIfAbsent(caseId, () => TextEditingController());
  }

  void _recordSupport(String caseId, String candidateName) {
    final activeMember = InstitutionConfig.activeProfile.displayName;
    widget.viewModel.recordPgcMemberSupport(caseId, activeMember);
    setState(() {
      _endorsedCases.add(caseId);
      final list = _recordedFeedback.putIfAbsent(caseId, () => []);
      list.add('Endorsed by $activeMember at ${DateTime.now().hour.toString().padLeft(2, '0')}:${DateTime.now().minute.toString().padLeft(2, '0')} (Circular Resolution)');
    });

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Your official endorsement for application $candidateName ($caseId) has been recorded.'),
        backgroundColor: OrbitColors.success,
      ),
    );
  }

  void _recordFullPaperSupport(MasterCommitteePaper paper) {
    final activeUser = InstitutionConfig.activeProfile;
    final activeMember = activeUser.displayName;
    final memberId = activeUser.academicId ?? activeUser.id;
    final allCases = paper.sections.expand((s) => s.cases).toList();
    final allCaseIds = allCases.map((c) => c.id).toList();
    widget.viewModel.recordPgcPaperFullSupport(_selectedFaculty, paper.cycleCode, activeMember, allCaseIds);

    int votedCount = 0;
    for (final c in allCases) {
      if (c.circularResolution != null && !c.circularResolution!.isClosed) {
        final comment = _getController(c.id).text.trim();
        widget.viewModel.submitCircularVote(
          caseId: c.id,
          memberId: memberId,
          memberName: activeMember,
          memberRole: activeUser.roleTitle.isNotEmpty ? activeUser.roleTitle : 'PGC Member',
          voteOption: CircularVoteOption.agree,
          comment: comment.isNotEmpty ? comment : 'Endorsed via PGC Paper Circular Resolution.',
        );
        votedCount++;
      }
    }

    setState(() {
      for (final sec in paper.sections) {
        for (final c in sec.cases) {
          _endorsedCases.add(c.id);
          final list = _recordedFeedback.putIfAbsent(c.id, () => []);
          list.add('Full Paper Endorsed (Agree) by $activeMember (Circular Resolution)');
        }
      }
      _generalFeedbackList.add('PAPER ENDORSEMENT: Master Paper and $votedCount circulated application(s) in Appendix 1 ENDORSED by $activeMember.');
    });

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Official Circular Resolution votes ($votedCount case(s)) recorded for $activeMember and sent to OUMGC Admin.'),
        backgroundColor: OrbitColors.success,
      ),
    );
  }

  void _submitCaseVote(GovernanceCase c) {
    final activeUser = InstitutionConfig.activeProfile;
    final memberId = activeUser.academicId ?? activeUser.id;
    final option = _selectedVoteOptions[c.id] ?? CircularVoteOption.agree;
    final comment = _getController(c.id).text.trim();

    if (option.requiresComment && comment.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Please enter your comment/justification when selecting "${option.label}".'),
          backgroundColor: OrbitColors.warning,
        ),
      );
      return;
    }

    widget.viewModel.submitCircularVote(
      caseId: c.id,
      memberId: memberId,
      memberName: activeUser.displayName,
      memberRole: activeUser.roleTitle.isNotEmpty ? activeUser.roleTitle : 'PGC Member',
      voteOption: option,
      comment: comment.isNotEmpty ? comment : null,
    );
    if (comment.isNotEmpty) {
      widget.viewModel.submitPgcMemberCaseFeedback(c.id, activeUser.displayName, comment);
    }

    setState(() {
      _endorsedCases.add(c.id);
      final list = _recordedFeedback.putIfAbsent(c.id, () => []);
      list.add('${activeUser.displayName}: ${option.label}${comment.isNotEmpty ? " — \"$comment\"" : ""}');
    });

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Vote "${option.label}" for ${c.candidateName} recorded and sent to OUMGC Admin.'),
        backgroundColor: OrbitColors.success,
      ),
    );
  }

  void _submitCaseRemarks(GovernanceCase c) {
    final ctrl = _getController(c.id);
    final text = ctrl.text.trim();
    if (text.isEmpty) return;

    final activeMember = InstitutionConfig.activeProfile.displayName;
    widget.viewModel.submitPgcMemberCaseFeedback(c.id, activeMember, text);

    setState(() {
      final list = _recordedFeedback.putIfAbsent(c.id, () => []);
      list.add('$activeMember: "$text"');
      ctrl.clear();
    });

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Feedback for application ${c.candidateName} has been submitted to PGC Secretariat.'),
        backgroundColor: OrbitColors.blueHorizon,
      ),
    );
  }

  void _submitGeneralFeedback() {
    final text = _generalFeedbackController.text.trim();
    if (text.isEmpty) return;

    final activeMember = InstitutionConfig.activeProfile.displayName;
    widget.viewModel.submitPgcPaperFeedback(_selectedFaculty, 'PGC Cycle 09/2026', activeMember, text);

    setState(() {
      _generalFeedbackList.add('$activeMember: "$text"');
      _generalFeedbackController.clear();
    });

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Pre-meeting remarks for this committee paper have been recorded for PGC Secretariat.'),
        backgroundColor: OrbitColors.blueHorizon,
      ),
    );
  }

  List<GovernanceCase> _getEligibleCasesForFaculty(String faculty) {
    return widget.viewModel.cases.where((c) {
      final facMatch = OrbitFaculty.matches(c.faculty, faculty) ||
          OrbitFaculty.matches(c.facultyShort, faculty);
      if (!facMatch) return false;
      if (!c.isGrandfatheredLegacyCase &&
          (!c.isOumgcVerified || !c.isReadyForPgcStaging)) {
        return false;
      }
      // Uncirculated / unstaged Ready-for-PGC applications must NEVER appear on the PGC Paper prematurely.
      if (c.stage == GovernanceStage.readyForPgc) {
        return false;
      }
      if (c.isCircularResolution) {
        return c.isGrandfatheredLegacyCase ||
            c.paper.publicationState == 'Circular Resolution Open' ||
            c.paper.publicationState == 'Circulated' ||
            c.circularResolution != null ||
            FacultyWorkspaceStageHelper.hasPgcDecisionRecorded(c);
      }
      return c.isGrandfatheredLegacyCase ||
          c.paper.isPreReadPublished ||
          c.stage == GovernanceStage.pgcScheduled ||
          c.stage == GovernanceStage.pgcDecisionPending ||
          FacultyWorkspaceStageHelper.hasPgcDecisionRecorded(c);
    }).toList();
  }

  bool get isCircular =>
      OrbitFaculty.matches(_selectedFaculty, 'FTAS') ||
      OrbitFaculty.matches(_selectedFaculty, 'FCA');

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.viewModel,
      builder: (context, _) {
        final activeUser = InstitutionConfig.activeProfile;
        final facultyCases = _getEligibleCasesForFaculty(_selectedFaculty);
        final members = widget.viewModel.getFacultyPgcMembers(_selectedFaculty);
        final paper = MasterCommitteePaper.compile(
          committee: CommitteeType.pgc,
          cycleCode: 'PGC Cycle 09/2026',
          facultyName: _selectedFaculty,
          sourceCases: facultyCases,
          presentMembers: members.where((m) => m.isPresent && !m.isSecretariat).toList(),
          absentMembers: members.where((m) => !m.isPresent && !m.isSecretariat).toList(),
          secretariatMembers: members.where((m) => m.isSecretariat).toList(),
        );

    return Scaffold(
      backgroundColor: const Color(0xFFF1F5F9),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Header Bar
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
            decoration: const BoxDecoration(
              color: Colors.white,
              border: Border(bottom: BorderSide(color: Color(0xFFCBD5E1))),
            ),
            child: Row(
              children: [
                if (widget.onNavigateBack != null) ...[
                  IconButton(
                    icon: const Icon(Icons.arrow_back),
                    onPressed: widget.onNavigateBack,
                  ),
                  const SizedBox(width: 8),
                ],
                const Icon(Icons.menu_book_rounded, size: 28, color: OrbitColors.blueHorizon),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Text(
                            'PGC Committee Paper (Pre-Meeting Review)',
                            style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold, color: Color(0xFF0F2A4A)),
                          ),
                          const SizedBox(width: 10),
                          const OrbitBadge(
                            label: 'PGC CYCLE 09/2026',
                            variant: OrbitBadgeVariant.secondary,
                          ),
                          const SizedBox(width: 6),
                          OrbitBadge(
                            label: activeUser.roleTitle.isNotEmpty ? activeUser.roleTitle : 'PGC Member',
                            variant: OrbitBadgeVariant.info,
                          ),
                          const SizedBox(width: 6),
                          OrbitBadge(
                            label: isCircular ? 'CIRCULAR RESOLUTION' : 'PHYSICAL / ONLINE MEETING',
                            variant: isCircular ? OrbitBadgeVariant.violet : OrbitBadgeVariant.success,
                          ),
                        ],
                      ),
                      const SizedBox(height: 3),
                      Text(
                        'Review the official committee paper for your designated faculty, submit pre-meeting feedback, and record endorsement votes.',
                        style: OrbitTypography.bodySmall(color: OrbitColors.textMuted),
                      ),
                    ],
                  ),
                ),
                Wrap(
                  spacing: 8,
                  children: [
                    OutlinedButton.icon(
                      onPressed: () => setState(() => _isLandscape = !_isLandscape),
                      icon: Icon(_isLandscape ? Icons.stay_current_landscape : Icons.stay_current_portrait, size: 16),
                      label: Text(_isLandscape ? 'Orientation: Landscape' : 'Orientation: Portrait'),
                    ),
                    OutlinedButton.icon(
                      onPressed: () => setState(() => _showFeedbackPanel = !_showFeedbackPanel),
                      icon: const Icon(Icons.rate_review_outlined, size: 16),
                      label: Text(_showFeedbackPanel ? 'Close Feedback Panel' : 'Pre-Meeting Feedback & Voting'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: _showFeedbackPanel ? OrbitColors.blueHorizon : null,
                      ),
                    ),
                    OutlinedButton.icon(
                      onPressed: () => MasterPaperExporter.exportPdf(context, paper),
                      icon: const Icon(Icons.picture_as_pdf_outlined, size: 16),
                      label: const Text('Download PDF'),
                    ),
                    OutlinedButton.icon(
                      onPressed: () {
                        MasterPaperPreviewModal.show(
                          context,
                          paper: paper,
                          viewModel: widget.viewModel,
                        );
                      },
                      icon: const Icon(Icons.fullscreen, size: 16),
                      label: const Text('Full Window Modal'),
                    ),
                    ElevatedButton.icon(
                      onPressed: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => OrbitPresentationView(
                              viewModel: widget.viewModel,
                              documentType: 'master_agenda',
                              isAdmin: false,
                              cycleCode: 'PGC Cycle 09/2026',
                              onClose: () => Navigator.pop(context),
                            ),
                          ),
                        );
                      },
                      icon: const Icon(Icons.slideshow_rounded, size: 16),
                      label: const Text('Presentation Mode'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: OrbitColors.blueHorizon,
                        foregroundColor: Colors.white,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          // Faculty Selector or Scoped Badge Bar
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
            color: const Color(0xFFE2E8F0),
            child: Row(
              children: [
                const Icon(Icons.apartment_rounded, size: 18, color: Color(0xFF334155)),
                const SizedBox(width: 8),
                const Text(
                  'Reviewed Faculty: ',
                  style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.bold, color: Color(0xFF334155)),
                ),
                if (_isScopedToSingleFaculty) ...[
                  OrbitBadge(
                    label: _selectedFaculty,
                    variant: OrbitBadgeVariant.primary,
                  ),
                  const SizedBox(width: 8),
                  const Text(
                    '(Access scoped to your committee appointment)',
                    style: TextStyle(fontSize: 11.5, fontStyle: FontStyle.italic, color: Color(0xFF64748B)),
                  ),
                ] else ...[
                  Expanded(
                    child: SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: _allFaculties.map((f) {
                          final isSelected = _selectedFaculty == f;
                          return Padding(
                            padding: const EdgeInsets.only(right: 6),
                            child: ChoiceChip(
                              label: Text(OrbitFaculty.shortName(f)),
                              selected: isSelected,
                              selectedColor: OrbitColors.blueHorizon,
                              labelStyle: TextStyle(
                                color: isSelected ? Colors.white : const Color(0xFF334155),
                                fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                                fontSize: 12,
                              ),
                              onSelected: (val) {
                                if (val) setState(() => _selectedFaculty = f);
                              },
                            ),
                          );
                        }).toList(),
                      ),
                    ),
                  ),
                ],
                const Spacer(),
                Text(
                  '${facultyCases.length} Agendad Applications',
                  style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: Color(0xFF0F2A4A)),
                ),
              ],
            ),
          ),

          // Main View: Generous Full-Width Landscape Document Canvas
          Expanded(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Full Master Committee Paper Document in Landscape orientation
                Expanded(
                  child: Container(
                    color: const Color(0xFFF1F5F9),
                    child: LayoutBuilder(
                      builder: (context, constraints) {
                        final availableW = constraints.maxWidth;
                        final canvasWidth = _isLandscape
                            ? (availableW * 0.96).clamp(1150.0, 2400.0)
                            : 880.0;

                        return SingleChildScrollView(
                          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
                          child: Center(
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 200),
                              width: canvasWidth,
                              padding: const EdgeInsets.all(36),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(6),
                                border: Border.all(color: const Color(0xFFCBD5E1)),
                                boxShadow: const [
                                  BoxShadow(
                                    color: Color(0x14000000),
                                    blurRadius: 16,
                                    offset: Offset(0, 4),
                                  ),
                                ],
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  _buildInstitutionalHeader(paper),
                                  const SizedBox(height: 20),
                                  _buildPaperTitle(paper),
                                  const SizedBox(height: 24),
                                  _buildSection1Objective(paper),
                                  const SizedBox(height: 20),
                                  _buildSection2Content(paper),
                                  const SizedBox(height: 20),
                                  _buildAttendanceSection(paper),
                                  const SizedBox(height: 24),
                                  _buildLampiran1Section(paper),
                                  const SizedBox(height: 24),
                                  _buildSection3Closing(paper),
                                  const SizedBox(height: 24),
                                  _buildFooter(paper),
                                ],
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ),

                // Collapsible Pre-Meeting Review, Feedback & Voting Drawer
                if (_showFeedbackPanel || isCircular)
                  Container(
                    width: isCircular ? 400 : 360,
                  decoration: const BoxDecoration(
                    color: Colors.white,
                    border: Border(left: BorderSide(color: Color(0xFFCBD5E1))),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                        color: const Color(0xFFF8FAFC),
                        child: Row(
                          children: [
                            const Icon(Icons.rate_review_outlined, size: 18, color: OrbitColors.blueHorizon),
                            const SizedBox(width: 8),
                            const Expanded(
                              child: Text(
                                'PRE-MEETING FEEDBACK & ENDORSEMENT',
                                style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.bold, color: Color(0xFF0F2A4A)),
                              ),
                            ),
                            if (isCircular)
                              const OrbitBadge(label: 'CIRCULATION', variant: OrbitBadgeVariant.violet),
                          ],
                        ),
                      ),
                      const Divider(height: 1),

                      // If circular, show primary support action button & per-case voting cards
                      if (isCircular) ...[
                        Container(
                          padding: const EdgeInsets.all(14),
                          color: const Color(0xFFF5F3FF),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  const Icon(Icons.how_to_vote_rounded, size: 18, color: Color(0xFF6D28D9)),
                                  const SizedBox(width: 6),
                                  Expanded(
                                    child: Text(
                                      'Voting As: ${activeUser.displayName}',
                                      style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Color(0xFF5B21B6)),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 4),
                              Text(
                                facultyCases.isEmpty
                                    ? 'No applications have been formally sent for Circular Resolution yet. Applications will appear once OUMGC Secretariat circulates them from Ready for Staging.'
                                    : '${facultyCases.length} circulated application(s) open for your vote & remarks. Votes are immediately visible to OUMGC Admin.',
                                style: const TextStyle(fontSize: 11.5, color: Color(0xFF4C1D95)),
                              ),
                              if (facultyCases.isNotEmpty) ...[
                                const SizedBox(height: 10),
                                SizedBox(
                                  width: double.infinity,
                                  child: ElevatedButton.icon(
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: const Color(0xFF6D28D9),
                                      foregroundColor: Colors.white,
                                      padding: const EdgeInsets.symmetric(vertical: 10),
                                    ),
                                    onPressed: () => _recordFullPaperSupport(paper),
                                    icon: const Icon(Icons.check_circle_outline, size: 16),
                                    label: const Text('Endorse All Circulated Cases (Agree)', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                        const Divider(height: 1),
                      ],

                      // Feedback input for whole paper
                      Padding(
                        padding: const EdgeInsets.all(14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Submit Pre-Meeting Feedback / Remarks:',
                              style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Color(0xFF334155)),
                            ),
                            const SizedBox(height: 6),
                            TextField(
                              controller: _generalFeedbackController,
                              maxLines: 3,
                              decoration: InputDecoration(
                                hintText: 'Type feedback, suggestions or questions for the Secretariat...',
                                hintStyle: const TextStyle(fontSize: 11.5, color: Color(0xFF94A3B8)),
                                border: OutlineInputBorder(borderRadius: BorderRadius.circular(6)),
                                contentPadding: const EdgeInsets.all(10),
                              ),
                              style: const TextStyle(fontSize: 12),
                            ),
                            const SizedBox(height: 8),
                            Align(
                              alignment: Alignment.centerRight,
                              child: ElevatedButton.icon(
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: const Color(0xFF0F2A4A),
                                  foregroundColor: Colors.white,
                                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                                ),
                                onPressed: _submitGeneralFeedback,
                                icon: const Icon(Icons.send_rounded, size: 14),
                                label: const Text('Submit Feedback', style: TextStyle(fontSize: 11.5)),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const Divider(height: 1),

                      // Recorded Feedback & Per-Application Circular Voting List
                      Expanded(
                        child: ListView(
                          padding: const EdgeInsets.all(14),
                          children: [
                            if (isCircular && facultyCases.isNotEmpty) ...[
                              const Text(
                                'Per-Application Circular Voting & Comments:',
                                style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.bold, color: Color(0xFF475569)),
                              ),
                              const SizedBox(height: 8),
                              ...facultyCases.map((c) {
                                final cr = c.circularResolution;
                                final memberLower = activeUser.displayName.trim().toLowerCase();
                                final myVote = cr?.votes.where((v) {
                                  final vn = v.memberName.trim().toLowerCase();
                                  return v.memberId == (activeUser.academicId ?? activeUser.id) ||
                                      vn == memberLower ||
                                      (vn.contains('hazalina') && memberLower.contains('hazalina'));
                                }).firstOrNull;
                                final isRecused = myVote?.isRecused ?? false;
                                final currentOption = _selectedVoteOptions[c.id] ?? myVote?.voteOption ?? CircularVoteOption.agree;
                                final ctrl = _getController(c.id);

                                return Container(
                                  margin: const EdgeInsets.only(bottom: 10),
                                  padding: const EdgeInsets.all(10),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFF8FAFC),
                                    borderRadius: BorderRadius.circular(8),
                                    border: Border.all(
                                      color: (myVote?.hasVoted ?? false)
                                          ? OrbitColors.successBorder
                                          : const Color(0xFFCBD5E1),
                                    ),
                                  ),
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        children: [
                                          Expanded(
                                            child: Text(
                                              '${c.candidateName} (${c.candidateId})',
                                              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Color(0xFF0F2A4A)),
                                            ),
                                          ),
                                          OrbitBadge(
                                            label: isRecused
                                                ? 'Recused (COI)'
                                                : ((myVote?.hasVoted ?? false)
                                                    ? 'Voted: ${myVote!.voteOption!.label}'
                                                    : 'Pending Vote'),
                                            variant: isRecused
                                                ? OrbitBadgeVariant.warning
                                                : ((myVote?.hasVoted ?? false)
                                                    ? OrbitBadgeVariant.success
                                                    : OrbitBadgeVariant.violet),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        '${c.applicationType} · ${c.orbitCaseRef}',
                                        style: const TextStyle(fontSize: 10.5, color: Color(0xFF64748B)),
                                      ),
                                      const SizedBox(height: 8),
                                      if (isRecused)
                                        Text(
                                          myVote?.recusalReason ?? 'Recused due to Conflict of Interest.',
                                          style: const TextStyle(fontSize: 11, fontStyle: FontStyle.italic, color: OrbitColors.warning),
                                        )
                                      else ...[
                                        Wrap(
                                          spacing: 4,
                                          runSpacing: 4,
                                          children: CircularVoteOption.values.map((opt) {
                                            final isSel = currentOption == opt;
                                            return ChoiceChip(
                                              label: Text(opt.label, style: const TextStyle(fontSize: 10.5)),
                                              selected: isSel,
                                              visualDensity: VisualDensity.compact,
                                              selectedColor: OrbitColors.violet.withValues(alpha: 0.16),
                                              onSelected: (_) {
                                                setState(() {
                                                  _selectedVoteOptions[c.id] = opt;
                                                });
                                              },
                                            );
                                          }).toList(),
                                        ),
                                        const SizedBox(height: 6),
                                        TextField(
                                          controller: ctrl,
                                          maxLines: 2,
                                          style: const TextStyle(fontSize: 11.5),
                                          decoration: InputDecoration(
                                            hintText: currentOption.requiresComment
                                                ? 'Required comment / amendment for "${currentOption.label}"...'
                                                : 'Optional remarks / conditions for OUMGC Admin...',
                                            hintStyle: const TextStyle(fontSize: 10.5, color: Color(0xFF94A3B8)),
                                            isDense: true,
                                            contentPadding: const EdgeInsets.all(8),
                                            border: OutlineInputBorder(borderRadius: BorderRadius.circular(6)),
                                          ),
                                        ),
                                        const SizedBox(height: 6),
                                        Row(
                                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                          children: [
                                            TextButton(
                                              onPressed: cr == null
                                                  ? null
                                                  : () => CircularResolutionVoteModal.show(
                                                        context,
                                                        governanceCase: c,
                                                        viewModel: widget.viewModel,
                                                        initialMemberId: activeUser.academicId ?? activeUser.id,
                                                      ),
                                              style: TextButton.styleFrom(
                                                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                                minimumSize: Size.zero,
                                                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                                              ),
                                              child: const Text('View Full Dossier', style: TextStyle(fontSize: 11)),
                                            ),
                                            ElevatedButton.icon(
                                              onPressed: () {
                                                setState(() {
                                                  _selectedVoteOptions.putIfAbsent(c.id, () => currentOption);
                                                });
                                                _submitCaseVote(c);
                                              },
                                              style: ElevatedButton.styleFrom(
                                                backgroundColor: OrbitColors.violet,
                                                foregroundColor: Colors.white,
                                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                                                minimumSize: const Size(0, 28),
                                              ),
                                              icon: const Icon(Icons.how_to_vote_rounded, size: 13),
                                              label: const Text('Submit Vote & Comment', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700)),
                                            ),
                                          ],
                                        ),
                                      ],
                                    ],
                                  ),
                                );
                              }),
                              const Divider(height: 16),
                            ],
                            const Text(
                              'Endorsement & Feedback Audit Log:',
                              style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.bold, color: Color(0xFF475569)),
                            ),
                            const SizedBox(height: 8),
                            if (_generalFeedbackList.isEmpty && _recordedFeedback.isEmpty)
                              Container(
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFF8FAFC),
                                  borderRadius: BorderRadius.circular(6),
                                  border: Border.all(color: const Color(0xFFE2E8F0)),
                                ),
                                child: const Text(
                                  'No feedback or endorsements recorded yet.',
                                  style: TextStyle(fontSize: 11.5, fontStyle: FontStyle.italic, color: Color(0xFF94A3B8)),
                                ),
                              ),
                            ..._generalFeedbackList.map((fb) => Container(
                                  margin: const EdgeInsets.only(bottom: 6),
                                  padding: const EdgeInsets.all(8),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFEFF6FF),
                                    borderRadius: BorderRadius.circular(4),
                                    border: Border.all(color: const Color(0xFFBFDBFE)),
                                  ),
                                  child: Row(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      const Icon(Icons.comment_rounded, size: 14, color: Color(0xFF2563EB)),
                                      const SizedBox(width: 6),
                                      Expanded(
                                        child: Text(
                                          fb,
                                          style: const TextStyle(fontSize: 11.5, color: Color(0xFF1E3A8A)),
                                        ),
                                      ),
                                    ],
                                  ),
                                )),
                            ..._recordedFeedback.entries.expand((entry) => entry.value.map((fb) => Container(
                                  margin: const EdgeInsets.only(bottom: 6),
                                  padding: const EdgeInsets.all(8),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFF0FDF4),
                                    borderRadius: BorderRadius.circular(4),
                                    border: Border.all(color: const Color(0xFFBBF7D0)),
                                  ),
                                  child: Row(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      const Icon(Icons.check_circle_rounded, size: 14, color: Color(0xFF16A34A)),
                                      const SizedBox(width: 6),
                                      Expanded(
                                        child: Text(
                                          fb,
                                          style: const TextStyle(fontSize: 11.5, color: Color(0xFF14532D)),
                                        ),
                                      ),
                                    ],
                                  ),
                                ))),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
      },
    );
  }

  // -------------------------------------------------------------------------
  // Official Document Builders matching Master Committee Paper Format
  // -------------------------------------------------------------------------

  Widget _buildInstitutionalHeader(MasterCommitteePaper paper) {
    return Container(
      decoration: BoxDecoration(
        border: Border.all(color: Colors.black, width: 1.5),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          // Logo Box
          Container(
            width: 130,
            padding: const EdgeInsets.all(12),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              color: const Color(0xFF0F2A4A),
              child: const Center(
                child: Text(
                  'OUM',
                  style: TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 20, letterSpacing: 1.5),
                ),
              ),
            ),
          ),
          // Title Box
          Expanded(
            child: Container(
              padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
              decoration: const BoxDecoration(
                border: Border(left: BorderSide(color: Colors.black, width: 1.5)),
              ),
              child: Column(
                children: [
                  Text(
                    isCircular
                        ? 'KERTAS RESOLUSI EDARAN JAWATANKUASA AKADEMIK PASCASISWAZAH (PGC) — BIL. 09/2026'
                        : 'MESYUARAT JAWATANKUASA AKADEMIK PASCASISWAZAH (PGC) — BIL. 09/2026',
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 13, color: Colors.black, letterSpacing: 0.3),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    _selectedFaculty.toUpperCase(),
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 12, color: Colors.black),
                  ),
                ],
              ),
            ),
          ),
          // Category Box
          Container(
            width: 140,
            padding: const EdgeInsets.all(10),
            decoration: const BoxDecoration(
              border: Border(left: BorderSide(color: Colors.black, width: 1.5)),
            ),
            child: const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('KATEGORI:', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 10)),
                Text('Makluman [  ]', style: TextStyle(fontSize: 9.5)),
                Text('Keputusan [ X ]', style: TextStyle(fontSize: 9.5, fontWeight: FontWeight.bold)),
                Text('Perbincangan [  ]', style: TextStyle(fontSize: 9.5)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPaperTitle(MasterCommitteePaper paper) {
    return Column(
      children: [
        Text(
          paper.paperReference,
          style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: Color(0xFF475569)),
        ),
        const SizedBox(height: 12),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
            border: Border.all(color: Colors.black, width: 1.5),
          ),
          child: Text(
            paper.paperTitle,
            textAlign: TextAlign.center,
            style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 13, height: 1.4, color: Colors.black),
          ),
        ),
      ],
    );
  }

  Widget _buildSection1Objective(MasterCommitteePaper paper) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('1.0 OBJEKTIF', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 12.5, color: Colors.black)),
        const SizedBox(height: 6),
        Text(
          paper.objective,
          style: const TextStyle(fontSize: 12, height: 1.5, color: Colors.black87),
        ),
      ],
    );
  }

  Widget _buildSection2Content(MasterCommitteePaper paper) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('2.0 KANDUNGAN', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 12.5, color: Colors.black)),
        const SizedBox(height: 6),
        Text(
          paper.background,
          style: const TextStyle(fontSize: 12, height: 1.5, color: Colors.black87),
        ),
      ],
    );
  }

  Widget _buildAttendanceSection(MasterCommitteePaper paper) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: const Color(0xFFCBD5E1)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Kehadiran Ahli Jawatankuasa Akademik Pascasiswazah ${_selectedFaculty} adalah seperti berikut:',
            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.black),
          ),
          const SizedBox(height: 8),
          ...paper.presentMembers.map((m) => "${m.name} (${m.role})").toList().asMap().entries.map((e) => Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Text(
                  '${e.key + 1}. ${e.value}',
                  style: const TextStyle(fontSize: 11.5, color: Colors.black87),
                ),
              )),
          if (paper.secretariatMembers.map((m) => "${m.name} (${m.role})").toList().isNotEmpty) ...[
            const SizedBox(height: 8),
            const Text('Sekretariat:', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.bold, color: Colors.black)),
            const SizedBox(height: 4),
            ...paper.secretariatMembers.map((m) => "${m.name} (${m.role})").toList().map((s) => Text('• $s', style: const TextStyle(fontSize: 11.5, color: Colors.black87))),
          ],
        ],
      ),
    );
  }

  Widget _buildLampiran1Section(MasterCommitteePaper paper) {
    if (paper.sections.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: const Color(0xFFF8FAFC),
          border: Border.all(color: const Color(0xFFCBD5E1)),
        ),
        child: const Center(
          child: Text(
            'TIADA PERMOHONAN AGENDA BAGI SESI INI',
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: Color(0xFF64748B)),
          ),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'LAMPIRAN 1: BUTIRAN PERMOHONAN DAN CADANGAN PELANTIKAN',
          style: TextStyle(fontWeight: FontWeight.w900, fontSize: 13, color: Colors.black),
        ),
        const SizedBox(height: 12),
        ...paper.sections.map((sec) => Container(
              margin: const EdgeInsets.only(bottom: 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    color: const Color(0xFF0F2A4A),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          sec.title.toUpperCase(),
                          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 11.5),
                        ),
                        Text(
                          '${sec.caseCount} Permohonan',
                          style: const TextStyle(color: Colors.white70, fontSize: 11),
                        ),
                      ],
                    ),
                  ),
                  MasterPaperTableTemplates(
                    section: sec,
                    isPrintMode: false,
                    isAdmin: false,
                    onOpenCasePresentation: (c) {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => OrbitPresentationView(
                            viewModel: widget.viewModel,
                            documentType: 'paper',
                            documentId: c.id,
                            isAdmin: false,
                            cycleCode: 'PGC Cycle 09/2026',
                            onClose: () => Navigator.pop(context),
                          ),
                        ),
                      );
                    },
                  ),
                  if (isCircular) ...[
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF0FDF4),
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(color: const Color(0xFF86EFAC)),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Row(
                            children: [
                              const Icon(Icons.verified_rounded, size: 16, color: Color(0xFF16A34A)),
                              const SizedBox(width: 8),
                              Text(
                                'Perakuan Resolusi Edaran (${OrbitFaculty.shortName(_selectedFaculty)}): Sokong Lampiran ini untuk PGC.',
                                style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Color(0xFF166534)),
                              ),
                            ],
                          ),
                          ElevatedButton.icon(
                            onPressed: () => _recordFullPaperSupport(paper),
                            icon: const Icon(Icons.thumb_up_alt_outlined, size: 14),
                            label: const Text('Disokong (Seluruh Kertas)', style: TextStyle(fontSize: 11.5)),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: OrbitColors.success,
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            )),
      ],
    );
  }

  Widget _buildTableHeader(String text) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
      child: Text(
        text,
        textAlign: TextAlign.center,
        style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 10.5, color: Colors.black),
      ),
    );
  }

  Widget _buildSection3Closing(MasterCommitteePaper paper) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('3.0 PENUTUP', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 12.5, color: Colors.black)),
        const SizedBox(height: 6),
        Text(
          paper.conclusion,
          style: const TextStyle(fontSize: 12, height: 1.5, color: Colors.black87),
        ),
      ],
    );
  }

  Widget _buildFooter(MasterCommitteePaper paper) {
    return Container(
      padding: const EdgeInsets.only(top: 16),
      decoration: const BoxDecoration(
        border: Border(top: BorderSide(color: Color(0xFFCBD5E1))),
      ),
      child: const Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text('Jawatankuasa Akademik Pascasiswazah (PGC) Bil. 09/2026', style: TextStyle(fontSize: 10, color: Color(0xFF64748B))),
          Text('Tarikh Deliberasi: 28 September 2026', style: TextStyle(fontSize: 10, color: Color(0xFF64748B))),
        ],
      ),
    );
  }
}
