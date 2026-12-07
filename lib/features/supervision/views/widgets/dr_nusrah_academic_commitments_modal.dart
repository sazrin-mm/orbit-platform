// ignore_for_file: deprecated_member_use

import 'package:flutter/material.dart';
import '../../../../canonical/registries/organisational_assignment_resolver.dart';
import '../../../../canonical/services/assessor_appointment_service.dart';
import '../../../../canonical/services/supervision_handoff_execution_service.dart';
import '../../../../config/institution_config.dart';
import '../../../../design_system/orbit_colors.dart';
import '../../../../shared/widgets/orbit_floating_window_scaffold.dart';
import '../../../applications/view_models/applications_view_model.dart';

/// Academic commitments data item for the persona-scoped multi-role tracker.
class CalendarCommitment {
  final String id;
  final String title;
  final String roleCategory; // Chairperson, Programme Director, Supervisor, Assessor/Examiner, PGC Member
  final Color roleColor;
  final String date;
  final String time;
  final String description;
  final String actionLabel;
  final bool isCompleted;
  final String? routeTarget;

  const CalendarCommitment({
    required this.id,
    required this.title,
    required this.roleCategory,
    required this.roleColor,
    required this.date,
    required this.time,
    required this.description,
    required this.actionLabel,
    this.isCompleted = false,
    this.routeTarget,
  });
}

/// Persona-Scoped Academic Commitments & Responsibilities Hub.
///
/// Dynamically resolves commitments, role filter chips, and OUM Google Calendar identity
/// strictly for the active academic persona (e.g., Assoc. Prof. Dr. Siti Rahmah,
/// Prof. Dr. Ismail bin Zakaria, Prof. Dr. Ahmad Zaidi, Prof. Dr. Hamzah Ibrahim,
/// or Dr. Nusrah binti Samat) with zero cross-persona data leakage.
class DrNusrahAcademicCommitmentsModal extends StatefulWidget {
  final String? chairpersonName;
  final OrbitUserProfile? activeProfile;
  final ApplicationsViewModel? viewModel;
  final ValueChanged<String>? onNavigateToRoute;

  const DrNusrahAcademicCommitmentsModal({
    super.key,
    this.chairpersonName,
    this.activeProfile,
    this.viewModel,
    this.onNavigateToRoute,
  });

  static Future<void> show(
    BuildContext context, {
    OrbitUserProfile? activeProfile,
    ApplicationsViewModel? viewModel,
    ValueChanged<String>? onNavigateToRoute,
  }) {
    return showDialog(
      context: context,
      barrierColor: Colors.black.withOpacity(0.12),
      barrierDismissible: false,
      builder: (ctx) => DrNusrahAcademicCommitmentsModal(
        activeProfile: activeProfile ?? InstitutionConfig.activeProfile,
        viewModel: viewModel ?? ApplicationsViewModel.currentInstance,
        onNavigateToRoute: onNavigateToRoute,
      ),
    );
  }

  @override
  State<DrNusrahAcademicCommitmentsModal> createState() =>
      _DrNusrahAcademicCommitmentsModalState();
}

class _DrNusrahAcademicCommitmentsModalState
    extends State<DrNusrahAcademicCommitmentsModal> {
  String? _selectedRoleFilter;

  OrbitUserProfile get _profile =>
      widget.activeProfile ?? InstitutionConfig.activeProfile;

  String get _academicName =>
      widget.chairpersonName ?? _profile.displayName;

  bool get _isDrNusrah =>
      _academicName.toLowerCase().contains('nusrah') ||
      _profile.id == 'pd_nusrah';

  List<CalendarCommitment> _buildPersonaCommitments() {
    if (_isDrNusrah) {
      return _buildDrNusrahCommitments();
    }

    final list = <CalendarCommitment>[];
    final appVm = widget.viewModel ?? ApplicationsViewModel.currentInstance;
    final supervisees = appVm?.getDynamicSupervisees(_academicName) ?? const [];
    final pendingOffers = SupervisionHandoffExecutionService.instance
        .getOffersForSupervisor(_academicName)
        .where((o) => !o.isAccepted)
        .toList();
    final archivedOffers = SupervisionHandoffExecutionService.instance
        .getArchivedHandoversForPreviousSupervisor(_academicName);
    final resolvedAcademicId =
        OrganisationalAssignmentResolver.resolveAcademicId(
              academicId: _profile.academicId ?? _profile.id,
              name: _academicName,
            ) ??
            (_profile.academicId ?? _profile.id);
    final assessorAppts =
        AssessorAppointmentService.getActiveAssessorAppointmentsForAcademic(
      resolvedAcademicId,
    );

    // 1. Incoming Supervision Appointment Offers (if any)
    for (final offer in pendingOffers) {
      list.add(
        CalendarCommitment(
          id: 'SVN-OFFER-${offer.offerId}',
          title:
              'Supervisor Appointment Offer (${offer.applicationType}) — ${offer.candidateName} (${offer.candidateId})',
          roleCategory: 'Supervisor',
          roleColor: const Color(0xFF16A34A),
          date: '30 Sep 2026',
          time: '05:00 PM',
          description:
              'Review official post-MJPAU (${offer.mjpauReference}) appointment letter and sign Digital Acceptance Slip.',
          actionLabel: 'Review & Accept Offer',
          routeTarget: 'supervisor_workspace',
        ),
      );
    }

    // 2. Active Doctoral Supervisees Consultations & PGR03 Reviews
    for (int i = 0; i < supervisees.length; i++) {
      final s = supervisees[i];
      list.add(
        CalendarCommitment(
          id: 'SVN-CONSULT-${s.candidateId}',
          title:
              'Supervisor: Bi-Weekly Research Consultation — ${s.name} (${s.candidateId})',
          roleCategory: 'Supervisor',
          roleColor: const Color(0xFF16A34A),
          date: '${(18 + (i * 4)).clamp(1, 28)} Oct 2026',
          time: '10:30 AM - 11:30 AM',
          description:
              '${s.isMainSupervisor ? "Main Supervisor" : "Co-Supervisor"} consultation on "${s.researchTitle}" (${s.currentStage}).',
          actionLabel: 'Open Supervision Workspace',
          routeTarget: 'supervisor_workspace',
        ),
      );
      list.add(
        CalendarCommitment(
          id: 'SVN-PGR03-${s.candidateId}',
          title:
              'Supervisor: Semester PGR03 Progress Verification — ${s.name}',
          roleCategory: 'Supervisor',
          roleColor: const Color(0xFF16A34A),
          date: '15 Nov 2026',
          time: '05:00 PM',
          description:
              'Verify semester milestone progress (${s.latestProgressPercent.toInt()}% recorded) and Turnitin compliance.',
          actionLabel: 'Verify Progress Log',
          routeTarget: 'supervisor_workspace',
        ),
      );
    }

    // 3. Outgoing Archived Handovers (for outgoing supervisors like Prof. Dr. Ismail bin Zakaria)
    for (final eos in archivedOffers) {
      list.add(
        CalendarCommitment(
          id: 'SVN-EOS-${eos.offerId}',
          title:
              'Archived Supervision Handover Completed — ${eos.candidateName} (${eos.candidateId})',
          roleCategory: 'Supervisor',
          roleColor: const Color(0xFF16A34A),
          date: '29 Sep 2026',
          time: '10:15 AM',
          description:
              'Official Statement of End of Supervisory Service (${eos.endOfServiceNoticeRef}) archived for credentials & claims.',
          actionLabel: 'View Statement',
          isCompleted: true,
          routeTarget: 'supervisor_workspace',
        ),
      );
    }

    // 4. Active Assessor Appointments (only if actually appointed for this academic!)
    for (final appt in assessorAppts) {
      final dueStr = appt.reportDueAt != null
          ? '${appt.reportDueAt!.day.toString().padLeft(2, '0')} Nov ${appt.reportDueAt!.year}'
          : '09 Nov 2026';
      list.add(
        CalendarCommitment(
          id: 'ASSESSOR-${appt.appointmentId}',
          title:
              'Proposal Defence Assessor (${appt.role}) — ${appt.candidateName}',
          roleCategory: 'Assessor/Examiner',
          roleColor: const Color(0xFFD97706),
          date: dueStr,
          time: '05:00 PM',
          description:
              'Complete Form PGR11-1 preliminary evaluation report and rubric scoring for ${appt.programmeName}.',
          actionLabel: 'Open Assessor Workspace',
          routeTarget: 'assessor_workspace',
        ),
      );
    }

    // 5. Programme Director obligations ONLY if this academic is actually a Programme Director
    if (_profile.isProgrammeDirector) {
      list.add(
        CalendarCommitment(
          id: 'PD-CUTOFF-${_profile.id}',
          title:
              'Programme Director: Faculty Endorsement Queue (${_profile.faculty ?? "Doctoral Programmes"})',
          roleCategory: 'Programme Director',
          roleColor: const Color(0xFF2563EB),
          date: '25 Oct 2026',
          time: '05:00 PM',
          description:
              'Review and endorse pending PGR01/PGR02/PGR12-1 applications for $_academicName.',
          actionLabel: 'Open PD Action Centre',
          routeTarget: 'programme_director',
        ),
      );
    }

    // If an academic currently has zero scheduled items (e.g., before accepting first offer), show their faculty colloquium reminder
    if (list.isEmpty) {
      list.add(
        CalendarCommitment(
          id: 'FAC-COLLOQ-${_profile.id}',
          title:
              '${_profile.faculty ?? "Faculty"} Doctoral Supervision Briefing & Research Colloquium',
          roleCategory: 'Supervisor',
          roleColor: const Color(0xFF16A34A),
          date: '05 Nov 2026',
          time: '02:30 PM - 04:00 PM',
          description:
              'Scheduled faculty academic session for $_academicName. Any newly accepted supervision or assessment appointments will automatically sync here.',
          actionLabel: 'Open Supervisor Workspace',
          routeTarget: 'supervisor_workspace',
        ),
      );
    }

    return list;
  }

  List<CalendarCommitment> _buildDrNusrahCommitments() {
    return const [
      CalendarCommitment(
        id: 'EVT-01',
        title: 'Chairperson: Proposal Defence — Sazrin bin Mohd (DBA)',
        roleCategory: 'Chairperson',
        roleColor: Color(0xFF7C3AED),
        date: '28 Oct 2026',
        time: '02:30 PM - 04:00 PM',
        description:
            'Chaired session via Google Meet. Deliberation of Chapters 1-3 & Assessor Preliminary Reports (PGR11-1).',
        actionLabel: 'Launch Boardroom & PGR11-2',
        routeTarget: 'chairperson_workspace',
      ),
      CalendarCommitment(
        id: 'EVT-02',
        title: 'Chairperson: Viva Voce — Tan Wei Ming (EdD)',
        roleCategory: 'Chairperson',
        roleColor: Color(0xFF7C3AED),
        date: '04 Nov 2026',
        time: '09:30 AM - 11:30 AM',
        description:
            'Oral Defence examination via Google Meet. Full dissertation examination & Form PGR09-1 certification.',
        actionLabel: 'Launch Boardroom & PGR09-1',
        routeTarget: 'chairperson_workspace',
      ),
      CalendarCommitment(
        id: 'EVT-03',
        title: 'Chairperson: Proposal Defence — Ramesh A/L Surianarayanan',
        roleCategory: 'Chairperson',
        roleColor: Color(0xFF7C3AED),
        date: '15 Oct 2026',
        time: '10:00 AM - 11:30 AM',
        description:
            'Session completed. Report submitted with minor corrections.',
        actionLabel: 'View Completed Report',
        isCompleted: true,
        routeTarget: 'chairperson_workspace',
      ),
      CalendarCommitment(
        id: 'EVT-04',
        title:
            'Programme Director: Faculty Endorsement Cut-Off (PGR12-1 Applications)',
        roleCategory: 'Programme Director',
        roleColor: Color(0xFF2563EB),
        date: '25 Oct 2026',
        time: '05:00 PM',
        description:
            'Academic justification endorsement & Gatekeeper Checklist verification for Cycle 09/2026.',
        actionLabel: 'Open PD Action Centre',
        routeTarget: 'programme_director',
      ),
      CalendarCommitment(
        id: 'EVT-05',
        title:
            'Programme Director: Intake 184 & Faculty Supervisory Quota Harmonization',
        roleCategory: 'Programme Director',
        roleColor: Color(0xFF2563EB),
        date: '10 Nov 2026',
        time: '03:00 PM',
        description:
            'Faculty supervisory load audit across active doctoral candidates.',
        actionLabel: 'Open Monitoring Dashboard',
        routeTarget: 'programme_director',
      ),
      CalendarCommitment(
        id: 'EVT-06',
        title:
            'Supervisor: Chapters 1-3 Bi-Weekly Consultation — Farhana (PhD)',
        roleCategory: 'Supervisor',
        roleColor: Color(0xFF16A34A),
        date: '20 Oct 2026',
        time: '11:00 AM - 12:00 PM',
        description:
            'Bi-weekly research progression check & research objectives harmonization.',
        actionLabel: 'Open Supervision Log',
        isCompleted: true,
        routeTarget: 'supervisor_workspace',
      ),
      CalendarCommitment(
        id: 'EVT-08',
        title:
            'Assessor Deadline: Form PGR11-1 Preliminary Evaluation — Nurul Aini binti Kassim',
        roleCategory: 'Assessor/Examiner',
        roleColor: Color(0xFFD97706),
        date: '20 Nov 2026',
        time: '05:00 PM',
        description:
            'Submission of evaluation rubric & chapter comments for Proposal Defence to OUMGC.',
        actionLabel: 'Open Form PGR11-1',
        routeTarget: 'assessor_workspace',
      ),
      CalendarCommitment(
        id: 'EVT-10',
        title:
            'PGC Meeting Bil. 09/2026: Deliberation & Approval of Master Agenda Papers',
        roleCategory: 'PGC Member',
        roleColor: Color(0xFFDC2626),
        date: '28 Oct 2026',
        time: '10:00 AM - 01:00 PM',
        description:
            'Official Postgraduate Committee session. Endorsement of Supervisor & Assessor appointments.',
        actionLabel: 'View PGC Master Paper',
        routeTarget: 'pgc_meeting',
      ),
    ];
  }

  void _syncGoogleCalendar(int totalCount) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: OrbitColors.success,
        content: Row(
          children: [
            const Icon(Icons.sync_rounded, color: Colors.white, size: 20),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                'Successfully synchronized $totalCount academic commitment(s) with OUM Google Calendar (${_profile.email}).',
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _exportIcal() {
    final safeSlug = _academicName.replaceAll(RegExp(r'[^A-Za-z0-9]+'), '_');
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: OrbitColors.success,
        content: Text(
          'Exported academic schedule as "OUM_${safeSlug}_Commitments.ics". Ready for Outlook / Google Calendar import.',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: SupervisionHandoffExecutionService.instance,
      builder: (context, _) {
        final allCommitments = _buildPersonaCommitments();
        final chairCount = allCommitments
            .where((c) => c.roleCategory == 'Chairperson')
            .length;
        final pdCount = allCommitments
            .where((c) => c.roleCategory == 'Programme Director')
            .length;
        final supCount = allCommitments
            .where((c) => c.roleCategory == 'Supervisor')
            .length;
        final evalCount = allCommitments
            .where((c) => c.roleCategory == 'Assessor/Examiner')
            .length;
        final pgcCount = allCommitments
            .where((c) => c.roleCategory == 'PGC Member')
            .length;

        final filtered = _selectedRoleFilter == null
            ? allCommitments
            : allCommitments
                .where((c) => c.roleCategory == _selectedRoleFilter)
                .toList();

        return OrbitFloatingWindowScaffold(
          title: 'Academic Commitments & Responsibilities Hub ($_academicName)',
          subtitle:
              '${_profile.roleTitle} • ${_profile.faculty ?? "Open University Malaysia"}',
          popOutUrl: 'academic_commitments',
          initialWidth: 1080,
          initialHeight: 740,
          headerLeading: Container(
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              color: const Color(0xFF1E3A8A).withValues(alpha: 0.3),
              borderRadius: BorderRadius.circular(6),
            ),
            child: const Icon(
              Icons.view_timeline_rounded,
              color: Color(0xFF60A5FA),
              size: 16,
            ),
          ),
          bottomBar: Container(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
            decoration: const BoxDecoration(
              color: Color(0xFFF8FAFC),
              borderRadius: BorderRadius.vertical(bottom: Radius.circular(13)),
              border: Border(top: BorderSide(color: Color(0xFFE2E8F0))),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.info_outline_rounded,
                  size: 16,
                  color: Color(0xFF64748B),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Institutional Governance: Persona-scoped obligation tracker for $_academicName eliminates scheduling clashes across active appointments.',
                    style: const TextStyle(
                      fontSize: 11.5,
                      color: Color(0xFF475569),
                      fontStyle: FontStyle.italic,
                    ),
                  ),
                ),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF1E3A8A),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 10,
                    ),
                  ),
                  onPressed: () => Navigator.of(context).pop(),
                  child: const Text('Close Hub'),
                ),
              ],
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Horizontally Scrollable Role Filter Chips (only showing roles relevant or active)
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  physics: const BouncingScrollPhysics(),
                  child: Row(
                    children: [
                      _buildRoleFilterChip(
                        'All Commitments (${allCommitments.length})',
                        null,
                      ),
                      if (supCount > 0 || _profile.isSupervisor) ...[
                        const SizedBox(width: 8),
                        _buildRoleFilterChip(
                          'Supervisor ($supCount)',
                          'Supervisor',
                          color: const Color(0xFF16A34A),
                        ),
                      ],
                      if (evalCount > 0 ||
                          _profile.isAssessor ||
                          _profile.isExaminer) ...[
                        const SizedBox(width: 8),
                        _buildRoleFilterChip(
                          'Assessor / Examiner ($evalCount)',
                          'Assessor/Examiner',
                          color: const Color(0xFFD97706),
                        ),
                      ],
                      if (chairCount > 0) ...[
                        const SizedBox(width: 8),
                        _buildRoleFilterChip(
                          'Chairperson ($chairCount)',
                          'Chairperson',
                          color: const Color(0xFF7C3AED),
                        ),
                      ],
                      if (pdCount > 0 || _profile.isProgrammeDirector) ...[
                        const SizedBox(width: 8),
                        _buildRoleFilterChip(
                          'Programme Director ($pdCount)',
                          'Programme Director',
                          color: const Color(0xFF2563EB),
                        ),
                      ],
                      if (pgcCount > 0) ...[
                        const SizedBox(width: 8),
                        _buildRoleFilterChip(
                          'PGC Member ($pgcCount)',
                          'PGC Member',
                          color: const Color(0xFFDC2626),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 14),

                // Google Calendar Sync Bar (strictly bound to active persona's institutional email)
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF0FDF4),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: const Color(0xFF86EFAC)),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.cloud_done_rounded,
                        color: Color(0xFF16A34A),
                        size: 20,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Synchronized with OUM Google Calendar (${_profile.email})',
                              style: const TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w800,
                                color: Color(0xFF166534),
                              ),
                            ),
                            const Text(
                              'Automated alerts: Email & push notifications at 7 days, 3 days, and 1 hour prior to session or deadline.',
                              style: TextStyle(
                                fontSize: 11,
                                color: Color(0xFF15803D),
                              ),
                            ),
                          ],
                        ),
                      ),
                      ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF16A34A),
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 8,
                          ),
                          visualDensity: VisualDensity.compact,
                        ),
                        icon: const Icon(Icons.sync_rounded, size: 14),
                        label: const Text(
                          'Re-Sync Now',
                          style: TextStyle(fontSize: 11.5),
                        ),
                        onPressed: () =>
                            _syncGoogleCalendar(allCommitments.length),
                      ),
                      const SizedBox(width: 8),
                      OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: const Color(0xFF166534),
                          side: const BorderSide(color: Color(0xFF16A34A)),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 8,
                          ),
                          visualDensity: VisualDensity.compact,
                        ),
                        icon: const Icon(
                          Icons.file_download_outlined,
                          size: 14,
                        ),
                        label: const Text(
                          'Export iCal (.ics)',
                          style: TextStyle(fontSize: 11.5),
                        ),
                        onPressed: _exportIcal,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),

                // Commitments Timeline List
                Expanded(
                  child: filtered.isEmpty
                      ? const Center(
                          child: Text(
                            'No commitments in the selected role category for this academic.',
                            style: TextStyle(
                              fontSize: 13,
                              color: Color(0xFF64748B),
                            ),
                          ),
                        )
                      : ListView.separated(
                          itemCount: filtered.length,
                          separatorBuilder: (_, _) =>
                              const SizedBox(height: 10),
                          itemBuilder: (ctx, idx) {
                            final item = filtered[idx];
                            final dateTokens = item.date.split(' ');
                            final dayMonth = dateTokens.length >= 2
                                ? dateTokens.sublist(0, 2).join(' ')
                                : item.date;
                            final yr = dateTokens.isNotEmpty
                                ? dateTokens.last
                                : '2026';

                            return Container(
                              padding: const EdgeInsets.all(14),
                              decoration: BoxDecoration(
                                color: item.isCompleted
                                    ? const Color(0xFFF8FAFC)
                                    : Colors.white,
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(
                                  color: item.isCompleted
                                      ? const Color(0xFFE2E8F0)
                                      : item.roleColor.withValues(alpha: 0.3),
                                  width: item.isCompleted ? 1 : 1.5,
                                ),
                              ),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Container(
                                    width: 85,
                                    padding: const EdgeInsets.symmetric(
                                      vertical: 8,
                                    ),
                                    decoration: BoxDecoration(
                                      color: item.isCompleted
                                          ? const Color(0xFFF1F5F9)
                                          : item.roleColor
                                              .withValues(alpha: 0.08),
                                      borderRadius: BorderRadius.circular(6),
                                    ),
                                    alignment: Alignment.center,
                                    child: Column(
                                      children: [
                                        Text(
                                          dayMonth,
                                          style: TextStyle(
                                            fontSize: 12.5,
                                            fontWeight: FontWeight.w900,
                                            color: item.isCompleted
                                                ? const Color(0xFF64748B)
                                                : item.roleColor,
                                          ),
                                        ),
                                        Text(
                                          yr,
                                          style: const TextStyle(
                                            fontSize: 11,
                                            color: Color(0xFF94A3B8),
                                          ),
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          item.time.split(' ').first,
                                          style: const TextStyle(
                                            fontSize: 10.5,
                                            fontWeight: FontWeight.w700,
                                            color: Color(0xFF475569),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(width: 14),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          children: [
                                            Container(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                horizontal: 8,
                                                vertical: 2,
                                              ),
                                              decoration: BoxDecoration(
                                                color: item.roleColor,
                                                borderRadius:
                                                    BorderRadius.circular(4),
                                              ),
                                              child: Text(
                                                item.roleCategory.toUpperCase(),
                                                style: const TextStyle(
                                                  fontSize: 10,
                                                  fontWeight: FontWeight.w900,
                                                  color: Colors.white,
                                                ),
                                              ),
                                            ),
                                            if (item.isCompleted) ...[
                                              const SizedBox(width: 8),
                                              Container(
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                  horizontal: 6,
                                                  vertical: 2,
                                                ),
                                                decoration: BoxDecoration(
                                                  color: const Color(0xFF16A34A)
                                                      .withValues(alpha: 0.1),
                                                  borderRadius:
                                                      BorderRadius.circular(4),
                                                ),
                                                child: const Text(
                                                  'COMPLETED',
                                                  style: TextStyle(
                                                    fontSize: 10,
                                                    fontWeight: FontWeight.w800,
                                                    color: Color(0xFF16A34A),
                                                  ),
                                                ),
                                              ),
                                            ],
                                          ],
                                        ),
                                        const SizedBox(height: 6),
                                        Text(
                                          item.title,
                                          style: TextStyle(
                                            fontSize: 14,
                                            fontWeight: FontWeight.w800,
                                            color: item.isCompleted
                                                ? const Color(0xFF64748B)
                                                : const Color(0xFF0F172A),
                                          ),
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          item.description,
                                          style: const TextStyle(
                                            fontSize: 12,
                                            color: Color(0xFF475569),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  OutlinedButton(
                                    style: OutlinedButton.styleFrom(
                                      foregroundColor: item.isCompleted
                                          ? const Color(0xFF64748B)
                                          : item.roleColor,
                                      side: BorderSide(
                                        color: item.isCompleted
                                            ? const Color(0xFFCBD5E1)
                                            : item.roleColor,
                                      ),
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 12,
                                        vertical: 8,
                                      ),
                                    ),
                                    onPressed: () {
                                      Navigator.of(context).pop();
                                      if (item.routeTarget != null) {
                                        widget.onNavigateToRoute
                                            ?.call(item.routeTarget!);
                                      }
                                    },
                                    child: Text(
                                      item.actionLabel,
                                      style: const TextStyle(
                                        fontSize: 11.5,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            );
                          },
                        ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildRoleFilterChip(
    String label,
    String? roleCategory, {
    Color color = const Color(0xFF0F172A),
  }) {
    final isSelected = _selectedRoleFilter == roleCategory;
    return InkWell(
      onTap: () => setState(() => _selectedRoleFilter = roleCategory),
      borderRadius: BorderRadius.circular(6),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected ? color : Colors.white,
          borderRadius: BorderRadius.circular(6),
          border: Border.all(
            color: isSelected ? color : const Color(0xFFCBD5E1),
            width: isSelected ? 1.5 : 1,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (isSelected) ...[
              const Icon(Icons.check, size: 14, color: Colors.white),
              const SizedBox(width: 6),
            ] else if (roleCategory != null) ...[
              Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(color: color, shape: BoxShape.circle),
              ),
              const SizedBox(width: 6),
            ],
            Text(
              label,
              style: TextStyle(
                fontSize: 12,
                fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
                color: isSelected ? Colors.white : const Color(0xFF1E293B),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
