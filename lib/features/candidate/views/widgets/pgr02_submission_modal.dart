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

/// Modal for Candidate submitting PGR02 - Supervisor Change / Addition.
class Pgr02SubmissionModal extends StatefulWidget {
  const Pgr02SubmissionModal({
    super.key,
    required this.viewModel,
    required this.candidateId,
    required this.candidateName,
    required this.candidateEmail,
    required this.programme,
    required this.faculty,
    required this.currentTitle,
    required this.currentSupervisors,
  });

  final ApplicationsViewModel viewModel;
  final String candidateId;
  final String candidateName;
  final String candidateEmail;
  final String programme;
  final String faculty;
  final String currentTitle;
  final List<AcademicSupervisor> currentSupervisors;

  static Future<void> show(
    BuildContext context, {
    required ApplicationsViewModel viewModel,
    required String candidateId,
    required String candidateName,
    required String candidateEmail,
    required String programme,
    required String faculty,
    required String currentTitle,
    required List<AcademicSupervisor> currentSupervisors,
  }) {
    return showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => Pgr02SubmissionModal(
        viewModel: viewModel,
        candidateId: candidateId,
        candidateName: candidateName,
        candidateEmail: candidateEmail,
        programme: programme,
        faculty: faculty,
        currentTitle: currentTitle,
        currentSupervisors: currentSupervisors,
      ),
    );
  }

  @override
  State<Pgr02SubmissionModal> createState() => _Pgr02SubmissionModalState();
}

class _Pgr02SubmissionModalState extends State<Pgr02SubmissionModal> {
  late final TextEditingController _reasonController;
  late final TextEditingController _newSupervisorNameController;
  late final TextEditingController _newSupervisorEmailController;
  late final TextEditingController _newSupervisorInstitutionController;
  late final TextEditingController _newSupervisorQualController;
  late final TextEditingController _newSupervisorExpertiseController;

  String _changeType = 'Replacement of Main Supervisor';
  bool _candidateDeclared = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _reasonController = TextEditingController(
      text: 'Specialized expertise alignment with revised empirical methodology and field study scope.',
    );
    _newSupervisorNameController = TextEditingController(text: 'Prof. Dr. Hamzah Ibrahim');
    _newSupervisorEmailController = TextEditingController(text: 'hamzah.ibrahim@oum.edu.my');
    _newSupervisorInstitutionController = TextEditingController(text: 'Open University Malaysia');
    _newSupervisorQualController = TextEditingController(text: 'PhD in Educational Leadership (UM)');
    _newSupervisorExpertiseController =
        TextEditingController(text: 'Educational Leadership, Digital Pedagogy');
  }

  @override
  void dispose() {
    _reasonController.dispose();
    _newSupervisorNameController.dispose();
    _newSupervisorEmailController.dispose();
    _newSupervisorInstitutionController.dispose();
    _newSupervisorQualController.dispose();
    _newSupervisorExpertiseController.dispose();
    super.dispose();
  }

  void _openSupervisorDiscovery() {
    SupervisorDiscoveryModal.show(
      context,
      targetRole: 'Replacement Supervisor',
      onSupervisorSelected: (AcademicStaffProfile profile, String _) {
        setState(() {
          _newSupervisorNameController.text = profile.name;
          _newSupervisorEmailController.text = profile.email;
          _newSupervisorInstitutionController.text = 'Open University Malaysia (${profile.faculty})';
          _newSupervisorQualController.text = profile.qualification;
          _newSupervisorExpertiseController.text = profile.expertise.join(', ');
        });
      },
    );
  }

  void _submit() {
    if (_reasonController.text.trim().isEmpty) {
      setState(() => _errorMessage = 'Detailed reason for supervisor change is required.');
      return;
    }
    if (_newSupervisorNameController.text.trim().isEmpty) {
      setState(() => _errorMessage = 'Proposed replacement supervisor name is required.');
      return;
    }
    if (!_candidateDeclared) {
      setState(() => _errorMessage = 'Please complete the declaration before submitting.');
      return;
    }

    final newSup = AcademicSupervisor(
      name: _newSupervisorNameController.text.trim(),
      role: _changeType.contains('Co-Supervisor') ? 'Co-Supervisor' : 'Main Supervisor',
      affiliation: 'Internal OUM',
      institutionName: _newSupervisorInstitutionController.text.trim(),
      email: _newSupervisorEmailController.text.trim(),
      qualification: _newSupervisorQualController.text.trim(),
      expertiseKeywords: _newSupervisorExpertiseController.text
          .split(',')
          .map((s) => s.trim())
          .where((s) => s.isNotEmpty)
          .toList(),
      mainSupervisionCount: 3,
      coSupervisionCount: 1,
      hasFullCv: true,
      cvDocumentUrl: 'CV_${_newSupervisorNameController.text.replaceAll(' ', '_')}.pdf',
      coiStatus: 'COI Declaration Complete',
      coiDeclarationCleared: true,
      isExternalEligible: true,
      replacementJustification: _reasonController.text.trim(),
    );

    // Supervision Capacity Gate (Section 9)
    final newCap = SupervisionCapacityPolicy.evaluate(
      rankOrName: newSup.name,
      activeCount: newSup.totalLoad,
    );
    if (!newCap.isNominationAllowed) {
      setState(() => _errorMessage =
          'Proposed supervisor is currently unavailable for a new appointment due to supervision capacity (${newSup.name} has reached maximum active capacity).');
      return;
    }

    widget.viewModel.submitPgr02Change(
      candidateId: widget.candidateId,
      candidateName: widget.candidateName,
      candidateEmail: widget.candidateEmail,
      faculty: widget.faculty,
      programme: widget.programme,
      currentTitle: widget.currentTitle,
      currentSupervisors: widget.currentSupervisors,
      proposedSupervisors: [newSup],
      changeReason: '${_changeType.toUpperCase()}: ${_reasonController.text.trim()}',
    );

    Navigator.of(context).pop();
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('PGR02 Supervisor Change Request successfully submitted to Programme Director.'),
        backgroundColor: OrbitColors.success,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return OrbitWindowModal(
      title: 'PGR02 — Change of Supervisor',
      subtitle: '${widget.candidateName} (${widget.candidateId}) · ${widget.programme}',
      titleIcon: Icons.published_with_changes_outlined,
      versionBadge: 'Doctoral V1',
      statusBadge: 'PGR02 Request',
      statusBadgeVariant: OrbitBadgeVariant.secondary,
      normalMaxWidth: 820,
      normalMaxHeight: 840,
      body: ListView(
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
                      style: const TextStyle(color: OrbitColors.critical, fontSize: 12.5),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: OrbitSpacing.md),
          ],

          // 1. Current Supervisory Arrangement
          OrbitCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('1. CURRENT SUPERVISORY ARRANGEMENT',
                    style: OrbitTypography.subsectionTitle()),
                const SizedBox(height: OrbitSpacing.sm),
                if (widget.currentSupervisors.isEmpty)
                  const Text('No supervisor currently recorded.',
                      style: TextStyle(color: OrbitColors.textMuted))
                else
                  ...widget.currentSupervisors.map((s) => Padding(
                        padding: const EdgeInsets.symmetric(vertical: 4),
                        child: Wrap(
                          crossAxisAlignment: WrapCrossAlignment.center,
                          spacing: 8,
                          runSpacing: 4,
                          children: [
                            OrbitBadge(
                              label: s.role,
                              variant: s.role.contains('Main')
                                  ? OrbitBadgeVariant.primary
                                  : OrbitBadgeVariant.secondary,
                            ),
                            Text(s.name, style: const TextStyle(fontWeight: FontWeight.w700)),
                            Text('(${s.displayInstitutionName})',
                                style: const TextStyle(color: OrbitColors.textMuted, fontSize: 12)),
                          ],
                        ),
                      )),
              ],
            ),
          ),

          const SizedBox(height: OrbitSpacing.md),

          // 2. Change Type & Justification
          OrbitCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('2. NATURE OF CHANGE & JUSTIFICATION',
                    style: OrbitTypography.subsectionTitle()),
                const SizedBox(height: OrbitSpacing.sm),
                DropdownButtonFormField<String>(
                  initialValue: _changeType,
                  decoration: const InputDecoration(
                    labelText: 'Change Type',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                  items: const [
                    DropdownMenuItem(
                      value: 'Replacement of Main Supervisor',
                      child: Text('Replacement of Main Supervisor'),
                    ),
                    DropdownMenuItem(
                      value: 'Addition of Co-Supervisor',
                      child: Text('Addition of Co-Supervisor'),
                    ),
                    DropdownMenuItem(
                      value: 'Replacement of Co-Supervisor',
                      child: Text('Replacement of Co-Supervisor'),
                    ),
                  ],
                  onChanged: (v) => setState(() => _changeType = v ?? _changeType),
                ),
                const SizedBox(height: OrbitSpacing.sm),
                TextField(
                  controller: _reasonController,
                  maxLines: 3,
                  decoration: const InputDecoration(
                    labelText: 'Academic Justification & Reason for Change',
                    hintText: 'Describe rationale (e.g. alignment with domain expertise)',
                    border: OutlineInputBorder(),
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: OrbitSpacing.md),

          // 3. Proposed Replacement / Addition Supervisor Details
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
                    Text('3. PROPOSED REPLACEMENT / ADDITIONAL SUPERVISOR',
                        style: OrbitTypography.subsectionTitle()),
                    OutlinedButton.icon(
                      key: const Key('pgr02_browse_directory_button'),
                      onPressed: _openSupervisorDiscovery,
                      icon: const Icon(Icons.person_search_outlined, size: 16),
                      label: const Text('Browse Academic Directory'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: OrbitColors.blueHorizon,
                        side: const BorderSide(color: OrbitColors.blueHorizon),
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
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
                        controller: _newSupervisorNameController,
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
                        controller: _newSupervisorEmailController,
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
                        controller: _newSupervisorInstitutionController,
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
                        controller: _newSupervisorQualController,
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
                  controller: _newSupervisorExpertiseController,
                  decoration: const InputDecoration(
                    labelText: 'Areas of Expertise',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: OrbitSpacing.md),

          // Declaration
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
                  value: _candidateDeclared,
                  onChanged: (v) => setState(() => _candidateDeclared = v ?? false),
                ),
                const SizedBox(width: 8),
                const Expanded(
                  child: Text(
                    'I declare that the reason for change and replacement details are submitted for Programme Director endorsement and OUMGC verification.',
                    style: TextStyle(fontSize: 12, height: 1.3),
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
            label: const Text('Submit PGR02 Change Request'),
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
