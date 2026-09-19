import 'package:flutter/material.dart';
import '../../../../design_system/orbit_colors.dart';
import '../../../../design_system/orbit_spacing.dart';
import '../../../../design_system/orbit_typography.dart';
import '../../../../shared/widgets/orbit_badge.dart';
import '../../../../shared/widgets/orbit_card.dart';
import '../../../../shared/widgets/orbit_window_modal.dart';
import '../../../applications/models/application_models.dart';
import '../../../applications/view_models/applications_view_model.dart';
import '../../../supervision/models/supervision_capacity_policy.dart';
import '../../data/academic_directory_repository.dart';
import 'supervisor_discovery_modal.dart';

/// Modal for Candidate submitting PGR01 - Supervisor Nomination.
class Pgr01SubmissionModal extends StatefulWidget {
  const Pgr01SubmissionModal({
    super.key,
    required this.viewModel,
    required this.candidateId,
    required this.candidateName,
    required this.candidateEmail,
    required this.programme,
    required this.faculty,
    this.initialTitle = '',
  });

  final ApplicationsViewModel viewModel;
  final String candidateId;
  final String candidateName;
  final String candidateEmail;
  final String programme;
  final String faculty;
  final String initialTitle;

  static Future<void> show(
    BuildContext context, {
    required ApplicationsViewModel viewModel,
    required String candidateId,
    required String candidateName,
    required String candidateEmail,
    required String programme,
    required String faculty,
    String initialTitle = '',
  }) {
    return showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => Pgr01SubmissionModal(
        viewModel: viewModel,
        candidateId: candidateId,
        candidateName: candidateName,
        candidateEmail: candidateEmail,
        programme: programme,
        faculty: faculty,
        initialTitle: initialTitle,
      ),
    );
  }

  @override
  State<Pgr01SubmissionModal> createState() => _Pgr01SubmissionModalState();
}

class _Pgr01SubmissionModalState extends State<Pgr01SubmissionModal> {
  late final TextEditingController _titleController;
  late final TextEditingController _fieldController;
  late final TextEditingController _supervisorNameController;
  late final TextEditingController _supervisorEmailController;
  late final TextEditingController _supervisorInstitutionController;
  late final TextEditingController _supervisorQualController;
  late final TextEditingController _supervisorExpertiseController;

  late final TextEditingController _coSupervisorNameController;
  late final TextEditingController _coSupervisorEmailController;
  late final TextEditingController _coSupervisorInstitutionController;
  late final TextEditingController _coSupervisorQualController;
  late final TextEditingController _coSupervisorExpertiseController;

  late final TextEditingController _coSupervisor2NameController;
  late final TextEditingController _coSupervisor2EmailController;
  late final TextEditingController _coSupervisor2InstitutionController;
  late final TextEditingController _coSupervisor2QualController;
  late final TextEditingController _coSupervisor2ExpertiseController;
  late final ScrollController _scrollController;

  bool _includeCoSupervisor = false;
  bool _includeCoSupervisor2 = false;
  bool _isMainExternal = false;
  bool _isCoExternal = false;
  bool _isCo2External = false;
  bool _hasCvAttached = true;
  bool _candidateDeclared = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    final isPreResearch = widget.candidateId == 'CGS-2024-9102' ||
        widget.candidateName.toLowerCase().contains('siti') ||
        widget.candidateName.toLowerCase().contains('aisyah');

    _titleController = TextEditingController(
      text: widget.initialTitle.isNotEmpty
          ? widget.initialTitle
          : (isPreResearch
              ? 'An Investigation into Self-Directed Learning Frameworks in Malaysian Online Distance Education'
              : 'Transformational Leadership and Teacher Competency in Malaysian Digital Classrooms'),
    );
    _fieldController = TextEditingController(
      text: isPreResearch
          ? 'Online Distance Education & Educational Technology'
          : 'Educational Leadership & Technology',
    );

    _supervisorNameController = TextEditingController(
      text: isPreResearch ? '' : 'Prof. Dr. Hamzah Ibrahim',
    );
    _supervisorEmailController = TextEditingController(
      text: isPreResearch ? '' : 'hamzah.ibrahim@oum.edu.my',
    );
    _supervisorInstitutionController = TextEditingController(
      text: isPreResearch ? '' : 'Open University Malaysia',
    );
    _supervisorQualController = TextEditingController(
      text: isPreResearch ? '' : 'PhD in Educational Leadership (UM)',
    );
    _supervisorExpertiseController = TextEditingController(
      text: isPreResearch ? '' : 'Educational Leadership, Digital Pedagogy',
    );

    _coSupervisorNameController = TextEditingController();
    _coSupervisorEmailController = TextEditingController();
    _coSupervisorInstitutionController = TextEditingController();
    _coSupervisorQualController = TextEditingController();
    _coSupervisorExpertiseController = TextEditingController();

    _coSupervisor2NameController = TextEditingController();
    _coSupervisor2EmailController = TextEditingController();
    _coSupervisor2InstitutionController = TextEditingController();
    _coSupervisor2QualController = TextEditingController();
    _coSupervisor2ExpertiseController = TextEditingController();
    _scrollController = ScrollController();
  }

  @override
  void dispose() {
    _titleController.dispose();
    _fieldController.dispose();
    _supervisorNameController.dispose();
    _supervisorEmailController.dispose();
    _supervisorInstitutionController.dispose();
    _supervisorQualController.dispose();
    _supervisorExpertiseController.dispose();
    _coSupervisorNameController.dispose();
    _coSupervisorEmailController.dispose();
    _coSupervisorInstitutionController.dispose();
    _coSupervisorQualController.dispose();
    _coSupervisorExpertiseController.dispose();
    _coSupervisor2NameController.dispose();
    _coSupervisor2EmailController.dispose();
    _coSupervisor2InstitutionController.dispose();
    _coSupervisor2QualController.dispose();
    _coSupervisor2ExpertiseController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  int get _titleWordCount {
    final t = _titleController.text.trim();
    if (t.isEmpty) return 0;
    return t.split(RegExp(r'\s+')).length;
  }

  void _openMainSupervisorDiscovery() {
    SupervisorDiscoveryModal.show(
      context,
      targetRole: 'Main Supervisor',
      onSupervisorSelected: (AcademicStaffProfile profile, String _) {
        setState(() {
          _supervisorNameController.text = profile.name;
          _supervisorEmailController.text = profile.email;
          _supervisorInstitutionController.text = 'Open University Malaysia (${profile.faculty})';
          _supervisorQualController.text = profile.qualification;
          _supervisorExpertiseController.text = profile.expertise.join(', ');
          _isMainExternal = false;
        });
      },
    );
  }

  void _openCoSupervisorDiscovery() {
    SupervisorDiscoveryModal.show(
      context,
      targetRole: 'Co-Supervisor 1',
      onSupervisorSelected: (AcademicStaffProfile profile, String _) {
        setState(() {
          _coSupervisorNameController.text = profile.name;
          _coSupervisorEmailController.text = profile.email;
          _coSupervisorInstitutionController.text = 'Open University Malaysia (${profile.faculty})';
          _coSupervisorQualController.text = profile.qualification;
          _coSupervisorExpertiseController.text = profile.expertise.join(', ');
          _isCoExternal = false;
        });
      },
    );
  }

  void _openCoSupervisor2Discovery() {
    SupervisorDiscoveryModal.show(
      context,
      targetRole: 'Co-Supervisor 2',
      onSupervisorSelected: (AcademicStaffProfile profile, String _) {
        setState(() {
          _coSupervisor2NameController.text = profile.name;
          _coSupervisor2EmailController.text = profile.email;
          _coSupervisor2InstitutionController.text = 'Open University Malaysia (${profile.faculty})';
          _coSupervisor2QualController.text = profile.qualification;
          _coSupervisor2ExpertiseController.text = profile.expertise.join(', ');
          _isCo2External = false;
        });
      },
    );
  }

  void _showValidationError(String message) {
    setState(() => _errorMessage = message);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          0.0,
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOut,
        );
      }
    });
  }

  void _submit() {
    if (_titleController.text.trim().isEmpty) {
      _showValidationError('Proposed research title is required.');
      return;
    }
    if (_supervisorNameController.text.trim().isEmpty) {
      _showValidationError('Proposed Main Supervisor name is required.');
      return;
    }
    if (!_candidateDeclared) {
      _showValidationError('Please check the candidate declaration before submitting.');
      return;
    }

    // Duplicate Supervisor Validation
    final mainName = _supervisorNameController.text.trim().toLowerCase();
    final co1Name = _includeCoSupervisor && _coSupervisorNameController.text.trim().isNotEmpty
        ? _coSupervisorNameController.text.trim().toLowerCase()
        : null;
    final co2Name = _includeCoSupervisor2 && _coSupervisor2NameController.text.trim().isNotEmpty
        ? _coSupervisor2NameController.text.trim().toLowerCase()
        : null;

    if (co1Name != null && co1Name == mainName) {
      _showValidationError(
          'Duplicate supervisor nomination detected: Main Supervisor and Co-Supervisor 1 cannot be the same academic ($mainName).');
      return;
    }
    if (co2Name != null && co2Name == mainName) {
      _showValidationError(
          'Duplicate supervisor nomination detected: Main Supervisor and Co-Supervisor 2 cannot be the same academic ($mainName).');
      return;
    }
    if (co1Name != null && co2Name != null && co1Name == co2Name) {
      _showValidationError(
          'Duplicate supervisor nomination detected: Co-Supervisor 1 and Co-Supervisor 2 cannot be the same academic ($co1Name).');
      return;
    }

    final mainEmail = _supervisorEmailController.text.trim().toLowerCase();
    final co1Email = _includeCoSupervisor && _coSupervisorEmailController.text.trim().isNotEmpty
        ? _coSupervisorEmailController.text.trim().toLowerCase()
        : null;
    final co2Email = _includeCoSupervisor2 && _coSupervisor2EmailController.text.trim().isNotEmpty
        ? _coSupervisor2EmailController.text.trim().toLowerCase()
        : null;

    if (mainEmail.isNotEmpty && co1Email != null && co1Email == mainEmail) {
      _showValidationError(
          'Duplicate supervisor nomination detected: Main Supervisor and Co-Supervisor 1 cannot share the same email address.');
      return;
    }
    if (mainEmail.isNotEmpty && co2Email != null && co2Email == mainEmail) {
      _showValidationError(
          'Duplicate supervisor nomination detected: Main Supervisor and Co-Supervisor 2 cannot share the same email address.');
      return;
    }
    if (co1Email != null && co1Email.isNotEmpty && co2Email != null && co1Email == co2Email) {
      _showValidationError(
          'Duplicate supervisor nomination detected: Co-Supervisor 1 and Co-Supervisor 2 cannot share the same email address.');
      return;
    }

    final mainSup = AcademicSupervisor(
      name: _supervisorNameController.text.trim(),
      role: 'Main Supervisor',
      affiliation: _isMainExternal ? 'External' : 'Internal OUM',
      institutionName: _supervisorInstitutionController.text.trim(),
      email: _supervisorEmailController.text.trim(),
      qualification: _supervisorQualController.text.trim(),
      expertiseKeywords: _supervisorExpertiseController.text
          .split(',')
          .map((s) => s.trim())
          .where((s) => s.isNotEmpty)
          .toList(),
      mainSupervisionCount: 3,
      coSupervisionCount: 1,
      hasFullCv: _hasCvAttached,
      cvDocumentUrl: 'CV_${_supervisorNameController.text.replaceAll(' ', '_')}.pdf',
      coiStatus: 'COI Declaration Complete',
      coiDeclarationCleared: true,
      isExternalEligible: true,
    );

    // Supervision Capacity Gate (Section 9)
    final mainCap = SupervisionCapacityPolicy.evaluate(
      rankOrName: mainSup.name,
      activeCount: mainSup.totalLoad,
    );
    if (!mainCap.isNominationAllowed) {
      setState(() => _errorMessage =
          'Proposed supervisor is currently unavailable for a new appointment due to supervision capacity (${mainSup.name} has reached maximum active capacity).');
      return;
    }

    final supervisors = [mainSup];

    if (_includeCoSupervisor && _coSupervisorNameController.text.trim().isNotEmpty) {
      supervisors.add(
        AcademicSupervisor(
          name: _coSupervisorNameController.text.trim(),
          role: 'Co-Supervisor',
          affiliation: _isCoExternal ? 'External' : 'Internal OUM',
          institutionName: _coSupervisorInstitutionController.text.trim(),
          email: _coSupervisorEmailController.text.trim(),
          qualification: _coSupervisorQualController.text.trim(),
          expertiseKeywords: _coSupervisorExpertiseController.text
              .split(',')
              .map((s) => s.trim())
              .where((s) => s.isNotEmpty)
              .toList(),
          mainSupervisionCount: 2,
          coSupervisionCount: 2,
          hasFullCv: true,
          cvDocumentUrl: 'CV_${_coSupervisorNameController.text.replaceAll(' ', '_')}.pdf',
          coiStatus: 'COI Declaration Complete',
          coiDeclarationCleared: true,
          isExternalEligible: true,
        ),
      );
    }

    if (_includeCoSupervisor2 && _coSupervisor2NameController.text.trim().isNotEmpty) {
      supervisors.add(
        AcademicSupervisor(
          name: _coSupervisor2NameController.text.trim(),
          role: 'Co-Supervisor',
          affiliation: _isCo2External ? 'External' : 'Internal OUM',
          institutionName: _coSupervisor2InstitutionController.text.trim(),
          email: _coSupervisor2EmailController.text.trim(),
          qualification: _coSupervisor2QualController.text.trim(),
          expertiseKeywords: _coSupervisor2ExpertiseController.text
              .split(',')
              .map((s) => s.trim())
              .where((s) => s.isNotEmpty)
              .toList(),
          mainSupervisionCount: 1,
          coSupervisionCount: 1,
          hasFullCv: true,
          cvDocumentUrl: 'CV_${_coSupervisor2NameController.text.replaceAll(' ', '_')}.pdf',
          coiStatus: 'COI Declaration Complete',
          coiDeclarationCleared: true,
          isExternalEligible: true,
        ),
      );
    }

    widget.viewModel.submitPgr01Nomination(
      candidateId: widget.candidateId,
      candidateName: widget.candidateName,
      candidateEmail: widget.candidateEmail,
      faculty: widget.faculty,
      programme: widget.programme,
      proposedTitle: _titleController.text.trim(),
      supervisors: supervisors,
    );

    Navigator.of(context).pop();
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('PGR01 Supervisor Nomination successfully submitted to Programme Director.'),
        backgroundColor: OrbitColors.success,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return OrbitWindowModal(
      title: 'PGR01 — Supervisor Nomination',
      subtitle: '${widget.candidateName} (${widget.candidateId}) · ${widget.programme}',
      titleIcon: Icons.person_add_alt_1_outlined,
      versionBadge: 'Doctoral V1',
      statusBadge: 'PGR01 Nomination',
      statusBadgeVariant: OrbitBadgeVariant.primary,
      normalMaxWidth: 840,
      normalMaxHeight: 860,
      body: ListView(
        controller: _scrollController,
        padding: const EdgeInsets.all(OrbitSpacing.lg),
        children: [
          if (_errorMessage != null) ...[
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: OrbitColors.critical.withValues(alpha: 0.1),
                borderRadius: OrbitSpacing.borderRadiusMd,
                border: Border.all(color: OrbitColors.critical.withValues(alpha: 0.4)),
              ),
              child: Row(
                children: [
                  const Icon(Icons.error_outline_rounded, color: OrbitColors.critical, size: 20),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      _errorMessage!,
                      style: const TextStyle(color: OrbitColors.critical, fontSize: 12.5, fontWeight: FontWeight.w600),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: OrbitSpacing.md),
          ],

          // 1. Proposed Research Title & Field
          OrbitCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('1. PROPOSED RESEARCH TOPIC', style: OrbitTypography.subsectionTitle()),
                const SizedBox(height: OrbitSpacing.sm),
                TextField(
                  controller: _titleController,
                  maxLines: 3,
                  onChanged: (_) => setState(() {}),
                  decoration: InputDecoration(
                    labelText: 'Proposed Research Title *',
                    helperText: 'Word count: $_titleWordCount words (Recommended: 12–25 words)',
                    border: const OutlineInputBorder(),
                    isDense: true,
                  ),
                ),
                const SizedBox(height: OrbitSpacing.md),
                TextField(
                  controller: _fieldController,
                  decoration: const InputDecoration(
                    labelText: 'Academic Field of Specialisation',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: OrbitSpacing.md),

          // 2. Proposed Main Supervisor
          OrbitCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    Text('2. PROPOSED MAIN SUPERVISOR (REQUIRED)', style: OrbitTypography.subsectionTitle()),
                    OutlinedButton.icon(
                      key: const Key('pgr01_browse_main_supervisor_button'),
                      onPressed: _openMainSupervisorDiscovery,
                      icon: const Icon(Icons.person_search_outlined, size: 16),
                      label: const Text('Browse Academic Directory'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: OrbitColors.blueHorizon,
                        side: const BorderSide(color: OrbitColors.blueHorizon),
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: OrbitSpacing.sm),
                Row(
                  children: [
                    Expanded(
                      flex: 3,
                      child: TextField(
                        controller: _supervisorNameController,
                        decoration: const InputDecoration(
                          labelText: 'Full Name (with Title) *',
                          border: OutlineInputBorder(),
                          isDense: true,
                        ),
                      ),
                    ),
                    const SizedBox(width: OrbitSpacing.sm),
                    Expanded(
                      flex: 2,
                      child: TextField(
                        controller: _supervisorEmailController,
                        decoration: const InputDecoration(
                          labelText: 'Official Email *',
                          border: OutlineInputBorder(),
                          isDense: true,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: OrbitSpacing.sm),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _supervisorInstitutionController,
                        decoration: const InputDecoration(
                          labelText: 'Institution / Affiliation',
                          border: OutlineInputBorder(),
                          isDense: true,
                        ),
                      ),
                    ),
                    const SizedBox(width: OrbitSpacing.sm),
                    Expanded(
                      child: TextField(
                        controller: _supervisorQualController,
                        decoration: const InputDecoration(
                          labelText: 'Doctoral Qualification (PhD / EdD)',
                          border: OutlineInputBorder(),
                          isDense: true,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: OrbitSpacing.sm),
                TextField(
                  controller: _supervisorExpertiseController,
                  decoration: const InputDecoration(
                    labelText: 'Areas of Expertise (Comma-separated)',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                ),
                const SizedBox(height: OrbitSpacing.sm),
                Row(
                  children: [
                    Checkbox(
                      value: _hasCvAttached,
                      onChanged: (v) => setState(() => _hasCvAttached = v ?? true),
                    ),
                    const Expanded(
                      child: Text('Academic CV attached (Mandatory for External nominees)', style: TextStyle(fontSize: 12)),
                    ),
                  ],
                ),
              ],
            ),
          ),

          const SizedBox(height: OrbitSpacing.md),

          // 3. Optional Co-Supervisor 1
          OrbitCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    Text('3. PROPOSED CO-SUPERVISOR 1 (OPTIONAL)', style: OrbitTypography.subsectionTitle()),
                    Wrap(
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: 8,
                      runSpacing: 4,
                      children: [
                        if (_includeCoSupervisor) ...[
                          OutlinedButton.icon(
                            key: const Key('pgr01_browse_co_supervisor_button'),
                            onPressed: _openCoSupervisorDiscovery,
                            icon: const Icon(Icons.person_search_outlined, size: 16),
                            label: const Text('Browse Academic Directory'),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: OrbitColors.blueHorizon,
                              side: const BorderSide(color: OrbitColors.blueHorizon),
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                            ),
                          ),
                        ],
                        Checkbox(
                          key: const Key('pgr01_include_co_supervisor_checkbox'),
                          value: _includeCoSupervisor,
                          onChanged: (v) => setState(() {
                            _includeCoSupervisor = v ?? false;
                            if (!_includeCoSupervisor) {
                              _includeCoSupervisor2 = false;
                            }
                          }),
                        ),
                        InkWell(
                          onTap: () => setState(() {
                            _includeCoSupervisor = !_includeCoSupervisor;
                            if (!_includeCoSupervisor) {
                              _includeCoSupervisor2 = false;
                            }
                          }),
                          child: const Text('Include Co-Supervisor 1', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                        ),
                      ],
                    ),
                  ],
                ),
                if (_includeCoSupervisor) ...[
                  const SizedBox(height: OrbitSpacing.sm),
                  Row(
                    children: [
                      Expanded(
                        flex: 3,
                        child: TextField(
                          controller: _coSupervisorNameController,
                          decoration: const InputDecoration(
                            labelText: 'Full Name (with Title)',
                            border: OutlineInputBorder(),
                            isDense: true,
                          ),
                        ),
                      ),
                      const SizedBox(width: OrbitSpacing.sm),
                      Expanded(
                        flex: 2,
                        child: TextField(
                          controller: _coSupervisorEmailController,
                          decoration: const InputDecoration(
                            labelText: 'Official Email',
                            border: OutlineInputBorder(),
                            isDense: true,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: OrbitSpacing.sm),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _coSupervisorInstitutionController,
                          decoration: const InputDecoration(
                            labelText: 'Institution / Affiliation',
                            border: OutlineInputBorder(),
                            isDense: true,
                          ),
                        ),
                      ),
                      const SizedBox(width: OrbitSpacing.sm),
                      Expanded(
                        child: TextField(
                          controller: _coSupervisorQualController,
                          decoration: const InputDecoration(
                            labelText: 'Doctoral Qualification',
                            border: OutlineInputBorder(),
                            isDense: true,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: OrbitSpacing.sm),
                  TextField(
                    controller: _coSupervisorExpertiseController,
                    decoration: const InputDecoration(
                      labelText: 'Areas of Expertise',
                      border: OutlineInputBorder(),
                      isDense: true,
                    ),
                  ),
                  if (!_includeCoSupervisor2) ...[
                    const SizedBox(height: OrbitSpacing.md),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: OutlinedButton.icon(
                        key: const Key('pgr01_add_co_supervisor_2_button'),
                        onPressed: () => setState(() => _includeCoSupervisor2 = true),
                        icon: const Icon(Icons.person_add_alt_1_outlined, size: 16),
                        label: const Text('+ Add Another Co-Supervisor (Co-Supervisor 2)'),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: OrbitColors.blueHorizon,
                          side: const BorderSide(color: OrbitColors.blueHorizon),
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                        ),
                      ),
                    ),
                  ],
                ],
              ],
            ),
          ),

          // 4. Optional Co-Supervisor 2
          if (_includeCoSupervisor2) ...[
            const SizedBox(height: OrbitSpacing.md),
            OrbitCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      Text('4. PROPOSED CO-SUPERVISOR 2 (OPTIONAL)', style: OrbitTypography.subsectionTitle()),
                      Wrap(
                        crossAxisAlignment: WrapCrossAlignment.center,
                        spacing: 8,
                        runSpacing: 4,
                        children: [
                          OutlinedButton.icon(
                            key: const Key('pgr01_browse_co_supervisor_2_button'),
                            onPressed: _openCoSupervisor2Discovery,
                            icon: const Icon(Icons.person_search_outlined, size: 16),
                            label: const Text('Browse Academic Directory'),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: OrbitColors.blueHorizon,
                              side: const BorderSide(color: OrbitColors.blueHorizon),
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                            ),
                          ),
                          TextButton.icon(
                            key: const Key('pgr01_remove_co_supervisor_2_button'),
                            onPressed: () => setState(() {
                              _includeCoSupervisor2 = false;
                              _coSupervisor2NameController.clear();
                              _coSupervisor2EmailController.clear();
                              _coSupervisor2InstitutionController.clear();
                              _coSupervisor2QualController.clear();
                              _coSupervisor2ExpertiseController.clear();
                            }),
                            icon: const Icon(Icons.delete_outline_rounded, size: 16, color: OrbitColors.critical),
                            label: const Text('Remove Slot', style: TextStyle(color: OrbitColors.critical, fontSize: 12)),
                          ),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: OrbitSpacing.sm),
                  Row(
                    children: [
                      Expanded(
                        flex: 3,
                        child: TextField(
                          controller: _coSupervisor2NameController,
                          decoration: const InputDecoration(
                            labelText: 'Full Name (with Title)',
                            border: OutlineInputBorder(),
                            isDense: true,
                          ),
                        ),
                      ),
                      const SizedBox(width: OrbitSpacing.sm),
                      Expanded(
                        flex: 2,
                        child: TextField(
                          controller: _coSupervisor2EmailController,
                          decoration: const InputDecoration(
                            labelText: 'Official Email',
                            border: OutlineInputBorder(),
                            isDense: true,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: OrbitSpacing.sm),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _coSupervisor2InstitutionController,
                          decoration: const InputDecoration(
                            labelText: 'Institution / Affiliation',
                            border: OutlineInputBorder(),
                            isDense: true,
                          ),
                        ),
                      ),
                      const SizedBox(width: OrbitSpacing.sm),
                      Expanded(
                        child: TextField(
                          controller: _coSupervisor2QualController,
                          decoration: const InputDecoration(
                            labelText: 'Doctoral Qualification',
                            border: OutlineInputBorder(),
                            isDense: true,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: OrbitSpacing.sm),
                  TextField(
                    controller: _coSupervisor2ExpertiseController,
                    decoration: const InputDecoration(
                      labelText: 'Areas of Expertise',
                      border: OutlineInputBorder(),
                      isDense: true,
                    ),
                  ),
                ],
              ),
            ),
          ],

          const SizedBox(height: OrbitSpacing.md),

          // Candidate Declaration
          Container(
            padding: const EdgeInsets.all(OrbitSpacing.md),
            decoration: BoxDecoration(
              color: OrbitColors.surfaceSubdued,
              borderRadius: OrbitSpacing.borderRadiusMd,
              border: Border.all(color: OrbitColors.border),
            ),
            child: Row(
              children: [
                Checkbox(
                  key: const Key('pgr01_declaration_checkbox'),
                  value: _candidateDeclared,
                  onChanged: (v) => setState(() => _candidateDeclared = v ?? false),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: InkWell(
                    onTap: () => setState(() => _candidateDeclared = !_candidateDeclared),
                    child: const Text(
                      'I declare that the proposed supervisor information is accurate and submitted for Programme Director endorsement and OUMGC verification.',
                      style: TextStyle(fontSize: 12, height: 1.3),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
      footer: Row(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          const SizedBox(width: OrbitSpacing.md),
          ElevatedButton.icon(
            onPressed: _submit,
            icon: const Icon(Icons.send_rounded, size: 16),
            label: const Text('Submit PGR01 Nomination'),
            style: ElevatedButton.styleFrom(
              backgroundColor: OrbitColors.blueHorizon,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
            ),
          ),
        ],
      ),
    );
  }
}
