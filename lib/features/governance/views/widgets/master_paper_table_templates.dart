import 'package:flutter/material.dart';
import '../../../../config/institution_config.dart';
import '../../../../design_system/orbit_colors.dart';
import '../../../../design_system/orbit_spacing.dart';
import '../../../../shared/services/presentation_window_service.dart';
import '../../../../shared/widgets/orbit_badge.dart';
import '../../models/governance_models.dart';
import '../../models/master_committee_paper.dart';
import '../../../supervision/views/widgets/assessor_cv_viewer_modal.dart';

/// Renders application-specific formal institutional tables for Master Committee Papers.
/// Enhanced for high-readability presentation mode and committee projection.
class MasterPaperTableTemplates extends StatelessWidget {
  const MasterPaperTableTemplates({
    super.key,
    required this.section,
    this.isPrintMode = false,
    this.isAdmin,
    this.onOpenCasePresentation,
  });

  final MasterPaperSection section;
  final bool isPrintMode;
  final bool? isAdmin;
  final void Function(GovernanceCase c)? onOpenCasePresentation;

  bool _canShowActions(BuildContext context) {
    if (isPrintMode) return false;
    if (isAdmin != null) return isAdmin!;
    final profile = InstitutionConfig.activeProfile;
    return (profile.isManager || profile.isOfficer || profile.id == 'manager' || profile.id == 'admin') &&
        !profile.isProgrammeDirector &&
        !profile.isAcademic &&
        !profile.isSupervisor &&
        !profile.isCandidate;
  }

  @override
  Widget build(BuildContext context) {
    if (section.cases.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(OrbitSpacing.lg),
        margin: const EdgeInsets.only(bottom: OrbitSpacing.md),
        decoration: BoxDecoration(
          color: OrbitColors.surfaceSubdued,
          borderRadius: OrbitSpacing.borderRadiusSm,
          border: Border.all(color: OrbitColors.border),
        ),
        child: const Row(
          children: [
            Icon(Icons.info_outline_rounded, size: 18, color: OrbitColors.textMuted),
            SizedBox(width: 10),
            Expanded(
              child: Text(
                'Tiada permohonan dalam kategori ini bagi kitaran ini. (No applications in this category for this cycle).',
                style: TextStyle(
                  fontSize: 14,
                  fontStyle: FontStyle.italic,
                  color: OrbitColors.textMuted,
                ),
              ),
            ),
          ],
        ),
      );
    }

    switch (section.type) {
      case MasterPaperSectionType.pelantikanPenyelia:
        return _buildSupervisorAppointmentTable(context);
      case MasterPaperSectionType.penambahanPenyelia:
        return _buildSupervisorAdditionTable(context);
      case MasterPaperSectionType.pertukaranPenyelia:
        return _buildSupervisorChangeTable(context);
      case MasterPaperSectionType.pelantikanPenilaiPd:
        return _buildPdAssessorTable(context);
      case MasterPaperSectionType.pelantikanPemeriksaViva:
      case MasterPaperSectionType.pelantikanPenilaiPemeriksa:
        return _buildVivaExaminerTable(context);
      case MasterPaperSectionType.custom:
        return _buildSupervisorAppointmentTable(context);
    }
  }

  // --- 1. APPOINTMENT OF SUPERVISOR TABLE ---
  Widget _buildSupervisorAppointmentTable(BuildContext context) {
    final canShowActions = _canShowActions(context);
    return _buildTableWrapper(
      headers: [
        _buildTh('BIL', width: 44, align: TextAlign.center),
        _buildTh('BUTIRAN PELAJAR', flex: 3),
        _buildTh('PROGRAM', flex: 2),
        _buildTh('TAJUK KAJIAN', flex: 4),
        _buildTh('CADANGAN PENYELIA', flex: 4),
        _buildTh('STATUS KEPUTUSAN PGC', width: 180, align: TextAlign.center),
        if (canShowActions) _buildTh('TINDAKAN', width: 110, align: TextAlign.center),
      ],
      rows: section.cases.asMap().entries.map((entry) {
        final idx = entry.key + 1;
        final c = entry.value;
        final wordCount = c.paper.wordCount;
        final isCompliant = wordCount <= 16;

        final supervisors = c.paper.supervisors;

        return _buildTableRow(
          index: idx,
          isEven: idx.isEven,
          cells: [
            _buildTd('$idx', width: 44, align: TextAlign.center, isBold: true),
            _buildCell(
              width: null,
              flex: 3,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(c.candidateName, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
                  const SizedBox(height: 2),
                  Text(c.candidateId, style: const TextStyle(color: OrbitColors.textSecondary, fontSize: 14, fontWeight: FontWeight.w600)),
                  const SizedBox(height: 4),
                  Wrap(
                    spacing: 6,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text('INTAKE: ${c.formattedIntake}', style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5, color: OrbitColors.textPrimary)),
                      if (c.isRepeatExam)
                        OrbitBadge(label: c.repeatExamIndicator, variant: OrbitBadgeVariant.warning),
                    ],
                  ),
                ],
              ),
            ),
            _buildCell(
              width: null,
              flex: 2,
              child: Text(c.programmeShortForm, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15, color: OrbitColors.blueHorizon)),
            ),
            _buildCell(
              width: null,
              flex: 4,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    c.paper.activeTitle,
                    style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600, height: 1.35),
                  ),
                  const SizedBox(height: 6),
                  Wrap(
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      OrbitBadge(
                        label: '$wordCount patah (${isCompliant ? "<=16" : ">16"})',
                        variant: isCompliant ? OrbitBadgeVariant.success : OrbitBadgeVariant.critical,
                      ),
                    ],
                  ),
                ],
              ),
            ),
            _buildCell(
              width: null,
              flex: 4,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (final sup in supervisors) ...[
                    _buildSupervisorDetail(
                      sup,
                      isMain: sup.isMainSupervisor,
                      isPgcAdded: sup.appointmentSource == 'PENAMBAHAN PGC' ||
                          (c.paper.originalSupervisors != null && !c.paper.originalSupervisors!.contains(sup)),
                    ),
                    if (sup != supervisors.last) const SizedBox(height: 8),
                  ],
                ],
              ),
            ),
            _buildCell(
              width: 180,
              align: TextAlign.center,
              child: Center(child: _buildDecisionStatusBadge(c)),
            ),
            if (canShowActions)
              _buildCell(
                width: 110,
                align: TextAlign.center,
                child: _buildCasePresentBtn(context, c),
              ),
          ],
        );
      }).toList(),
    );
  }

  // --- 2. SUPERVISOR ADDITION TABLE ---
  Widget _buildSupervisorAdditionTable(BuildContext context) {
    final canShowActions = _canShowActions(context);
    return _buildTableWrapper(
      headers: [
        _buildTh('BIL', width: 44, align: TextAlign.center),
        _buildTh('BUTIRAN PELAJAR', flex: 3),
        _buildTh('PROGRAM', flex: 2),
        _buildTh('TAJUK KAJIAN', flex: 4),
        _buildTh('PENYELIA SEDIA ADA', flex: 3),
        _buildTh('PENAMBAHAN PENYELIA BERSAMA', flex: 4),
        _buildTh('STATUS KEPUTUSAN PGC', width: 180, align: TextAlign.center),
        if (canShowActions) _buildTh('TINDAKAN', width: 110, align: TextAlign.center),
      ],
      rows: section.cases.asMap().entries.map((entry) {
        final idx = entry.key + 1;
        final c = entry.value;
        final supervisors = c.paper.supervisors;
        final mainSup = supervisors.firstOrNull;
        final addedSup = supervisors.length > 1 ? supervisors[1] : null;

        return _buildTableRow(
          index: idx,
          isEven: idx.isEven,
          cells: [
            _buildTd('$idx', width: 44, align: TextAlign.center, isBold: true),
            _buildCell(
              width: null,
              flex: 3,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(c.candidateName, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
                  const SizedBox(height: 2),
                  Text(c.candidateId, style: const TextStyle(color: OrbitColors.textSecondary, fontSize: 14, fontWeight: FontWeight.w600)),
                  const SizedBox(height: 4),
                  Text('INTAKE: ${c.formattedIntake}', style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5)),
                ],
              ),
            ),
            _buildCell(
              width: null,
              flex: 2,
              child: Text(c.programmeShortForm, style: const TextStyle(color: OrbitColors.blueHorizon, fontSize: 15, fontWeight: FontWeight.w800)),
            ),
            _buildCell(
              width: null,
              flex: 4,
              child: Text(
                c.paper.activeTitle,
                style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600, height: 1.35),
              ),
            ),
            _buildCell(
              width: null,
              flex: 3,
              child: mainSup != null ? _buildSupervisorDetail(mainSup, isMain: true) : const Text('-'),
            ),
            _buildCell(
              width: null,
              flex: 4,
              child: addedSup != null ? _buildSupervisorDetail(addedSup, isMain: false, isPgcAdded: true) : const Text('-'),
            ),
            _buildCell(
              width: 180,
              align: TextAlign.center,
              child: Center(child: _buildDecisionStatusBadge(c)),
            ),
            if (canShowActions)
              _buildCell(
                width: 110,
                align: TextAlign.center,
                child: _buildCasePresentBtn(context, c),
              ),
          ],
        );
      }).toList(),
    );
  }

  // --- 3. SUPERVISOR CHANGE TABLE (PGR02) ---
  Widget _buildSupervisorChangeTable(BuildContext context) {
    final canShowActions = _canShowActions(context);
    return _buildTableWrapper(
      headers: [
        _buildTh('BIL', width: 44, align: TextAlign.center),
        _buildTh('BUTIRAN PELAJAR', flex: 3),
        _buildTh('PROGRAM', flex: 2),
        _buildTh('TAJUK KAJIAN', flex: 4),
        _buildTh('PENYELIA SEMASA', flex: 3),
        _buildTh('CADANGAN PENYELIA BAHARU', flex: 4),
        _buildTh('STATUS KEPUTUSAN PGC', width: 180, align: TextAlign.center),
        if (canShowActions) _buildTh('TINDAKAN', width: 110, align: TextAlign.center),
      ],
      rows: section.cases.asMap().entries.map((entry) {
        final idx = entry.key + 1;
        final c = entry.value;
        final prevSup = c.paper.previousSupervisor ?? 'Prof. Dr. Ismail bin Zakaria, OUM';
        final newSup = c.paper.supervisors.firstOrNull;

        return _buildTableRow(
          index: idx,
          isEven: idx.isEven,
          cells: [
            _buildTd('$idx', width: 44, align: TextAlign.center, isBold: true),
            _buildCell(
              width: null,
              flex: 3,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(c.candidateName, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
                  const SizedBox(height: 2),
                  Text(c.candidateId, style: const TextStyle(color: OrbitColors.textSecondary, fontSize: 14, fontWeight: FontWeight.w600)),
                  const SizedBox(height: 4),
                  Text('INTAKE: ${c.formattedIntake}', style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5)),
                  if (c.paper.academicJustification.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text('Sebab: ${c.paper.academicJustification}', style: const TextStyle(fontSize: 12.5, fontStyle: FontStyle.italic, color: OrbitColors.textSecondary)),
                  ],
                ],
              ),
            ),
            _buildCell(
              width: null,
              flex: 2,
              child: Text(c.programmeShortForm, style: const TextStyle(color: OrbitColors.blueHorizon, fontSize: 15, fontWeight: FontWeight.w800)),
            ),
            _buildCell(
              width: null,
              flex: 4,
              child: Text(
                c.paper.activeTitle,
                style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600, height: 1.35),
              ),
            ),
            _buildCell(
              width: null,
              flex: 3,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    prevSup,
                    style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14.5, color: OrbitColors.textSecondary),
                  ),
                  const SizedBox(height: 2),
                  const Text('(Bidang: Pengurusan / Perniagaan)', style: TextStyle(fontSize: 12, color: OrbitColors.textMuted)),
                ],
              ),
            ),
            _buildCell(
              width: null,
              flex: 4,
              child: newSup != null
                  ? _buildSupervisorDetail(
                      newSup,
                      isMain: c.paper.isSupervisorMain(newSup, 0),
                      customRoleLabel: c.paper.resolveSupervisorMalayRole(newSup, 0),
                    )
                  : const Text('-'),
            ),
            _buildCell(
              width: 180,
              align: TextAlign.center,
              child: Center(child: _buildDecisionStatusBadge(c)),
            ),
            if (canShowActions)
              _buildCell(
                width: 110,
                align: TextAlign.center,
                child: _buildCasePresentBtn(context, c),
              ),
          ],
        );
      }).toList(),
    );
  }

  // --- 4. PROPOSAL DEFENCE ASSESSOR TABLE (PGR03) ---
  Widget _buildPdAssessorTable(BuildContext context) {
    final canShowActions = _canShowActions(context);
    return _buildTableWrapper(
      headers: [
        _buildTh('BIL', width: 44, align: TextAlign.center),
        _buildTh('BUTIRAN PELAJAR', flex: 3),
        _buildTh('PROGRAM', flex: 2),
        _buildTh('TAJUK KAJIAN', flex: 3),
        _buildTh('PENYELIA', flex: 2),
        _buildTh('PENILAI 1', flex: 4),
        _buildTh('PENILAI 2', flex: 4),
        _buildTh('PENILAI 3', flex: 4),
        _buildTh('STATUS KEPUTUSAN PGC', width: 175, align: TextAlign.center),
        if (canShowActions) _buildTh('TINDAKAN', width: 100, align: TextAlign.center),
      ],
      rows: section.cases.asMap().entries.map((entry) {
        final idx = entry.key + 1;
        final c = entry.value;
        final pool = c.paper.proposedExternalAssessors;
        final penilaiDalam = c.paper.pdInternalAssessor;

        final progUpper = c.programmeShortForm.toUpperCase();
        final progFullUpper = c.programme.toUpperCase();
        final isPhd = progUpper.contains('PHD') ||
            progFullUpper.contains('PHD') ||
            progFullUpper.contains('DOCTOR OF PHILOSOPHY');
        final isTwoAssessors = !isPhd &&
            (progUpper == 'DBA' ||
                progUpper == 'EDD' ||
                progUpper == 'DN' ||
                progUpper.contains('MASTER') ||
                progFullUpper.contains('MASTER'));

        final endorsedPool = pool.where((n) => n.nominationStatus == 'DIPERAKUKAN PGC').toList();
        final hasEndorsedAssessors = endorsedPool.isNotEmpty;

        ExaminerNominee? p2Nominee;
        ExaminerNominee? p3Nominee;

        if (hasEndorsedAssessors) {
          p2Nominee = endorsedPool.where(
            (n) => n.role.contains('Penilai 2') || n.role.contains('Penilai Luar 1'),
          ).firstOrNull ?? endorsedPool.first;

          p3Nominee = endorsedPool.where(
            (n) => (n.role.contains('Penilai 3') || n.role.contains('Penilai Luar 2')) && n.name != p2Nominee?.name,
          ).firstOrNull ?? (endorsedPool.where((n) => n.name != p2Nominee?.name).firstOrNull);
        }

        final remainingUnendorsed = pool.where((n) => n.nominationStatus != 'DIPERAKUKAN PGC').toList();

        return _buildTableRow(
          index: idx,
          isEven: idx.isEven,
          cells: [
            _buildTd('$idx', width: 44, align: TextAlign.center, isBold: true),
            _buildCell(
              width: null,
              flex: 3,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(c.candidateName, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
                  const SizedBox(height: 2),
                  Text(c.candidateId, style: const TextStyle(color: OrbitColors.textSecondary, fontSize: 14, fontWeight: FontWeight.w600)),
                  const SizedBox(height: 4),
                  Wrap(
                    spacing: 6,
                    children: [
                      Text('INTAKE: ${c.formattedIntake}', style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5)),
                      if (c.isRepeatExam)
                        OrbitBadge(label: c.repeatExamIndicator, variant: OrbitBadgeVariant.warning),
                    ],
                  ),
                ],
              ),
            ),
            _buildCell(
              width: null,
              flex: 2,
              child: Text(c.programmeShortForm, style: const TextStyle(color: OrbitColors.blueHorizon, fontSize: 15, fontWeight: FontWeight.w800)),
            ),
            _buildCell(
              width: null,
              flex: 3,
              child: Text(
                c.paper.activeTitle,
                style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600, height: 1.35),
              ),
            ),
            _buildCell(
              width: null,
              flex: 2,
              child: Text(
                c.paper.supervisors.isNotEmpty
                    ? '${c.paper.supervisors.first.name}, ${c.paper.supervisors.first.affiliation == "Internal OUM" || c.paper.supervisors.first.institutionName.contains("Open University Malaysia") ? "OUM" : c.paper.supervisors.first.institutionName}'
                    : 'Penyelia OUM',
                style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
              ),
            ),
            _buildCell(
              width: null,
              flex: 4,
              child: (penilaiDalam != null && penilaiDalam.nominationStatus == 'DIPERAKUKAN PGC')
                  ? _buildExaminerDetail(penilaiDalam, isPdAssessor: true)
                  : const Text(
                      '— (Belum Dilantik — Semasa Deliberasi PGC)',
                      style: TextStyle(
                        fontSize: 13,
                        fontStyle: FontStyle.italic,
                        color: OrbitColors.textMuted,
                      ),
                    ),
            ),
            _buildCell(
              width: null,
              flex: 4,
              child: p2Nominee != null
                  ? _buildExaminerDetail(p2Nominee, isProposalPool: true, isPdAssessor: true)
                  : (isPhd
                      ? (pool.isNotEmpty
                          ? _buildExaminerDetail(pool.first, isProposalPool: true, isPdAssessor: true)
                          : const Text(
                              '— (Belum Dilantik — Semasa Deliberasi PGC)',
                              style: TextStyle(
                                fontSize: 13,
                                fontStyle: FontStyle.italic,
                                color: OrbitColors.textMuted,
                              ),
                            ))
                      : (pool.isNotEmpty
                          ? Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                for (final pNom in pool) ...[
                                  _buildExaminerDetail(pNom, isProposalPool: true, isPdAssessor: true),
                                  if (pNom != pool.last) const Divider(height: 10, thickness: 0.5),
                                ],
                              ],
                            )
                          : const Text('-'))),
            ),
            _buildCell(
              width: null,
              flex: 4,
              child: isTwoAssessors
                  ? const Text(
                      'TIDAK BERKAITAN',
                      style: TextStyle(
                        fontSize: 13,
                        fontStyle: FontStyle.italic,
                        color: OrbitColors.textMuted,
                      ),
                    )
                  : (p3Nominee != null
                      ? _buildExaminerDetail(p3Nominee, isProposalPool: true, isPdAssessor: true)
                      : (isPhd
                          ? (p2Nominee != null
                              ? (remainingUnendorsed.isNotEmpty
                                  ? Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        for (final pNom in remainingUnendorsed) ...[
                                          _buildExaminerDetail(pNom, isProposalPool: true, isPdAssessor: true),
                                          if (pNom != remainingUnendorsed.last) const Divider(height: 10, thickness: 0.5),
                                        ],
                                      ],
                                    )
                                  : const Text(
                                      '— (Belum Dilantik — Semasa Deliberasi PGC)',
                                      style: TextStyle(
                                        fontSize: 13,
                                        fontStyle: FontStyle.italic,
                                        color: OrbitColors.textMuted,
                                      ),
                                    ))
                              : (pool.length > 1
                                  ? Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        for (final pNom in pool.skip(1)) ...[
                                          _buildExaminerDetail(pNom, isProposalPool: true, isPdAssessor: true),
                                          if (pNom != pool.last) const Divider(height: 10, thickness: 0.5),
                                        ],
                                      ],
                                    )
                                  : const Text(
                                      '— (Belum Dilantik — Semasa Deliberasi PGC)',
                                      style: TextStyle(
                                        fontSize: 13,
                                        fontStyle: FontStyle.italic,
                                        color: OrbitColors.textMuted,
                                      ),
                                    )))
                          : const Text(
                              'TIDAK BERKAITAN',
                              style: TextStyle(
                                fontSize: 13,
                                fontStyle: FontStyle.italic,
                                color: OrbitColors.textMuted,
                              ),
                            ))),
            ),
            _buildCell(
              width: 175,
              align: TextAlign.center,
              child: Center(child: _buildDecisionStatusBadge(c)),
            ),
            if (canShowActions)
              _buildCell(
                width: 100,
                align: TextAlign.center,
                child: _buildCasePresentBtn(context, c),
              ),
          ],
        );
      }).toList(),
    );
  }

  // --- 5. VIVA VOCE EXAMINER TABLE (PGR04) ---
  Widget _buildVivaExaminerTable(BuildContext context) {
    final canShowActions = _canShowActions(context);
    return _buildTableWrapper(
      headers: [
        _buildTh('BIL', width: 44, align: TextAlign.center),
        _buildTh('BUTIRAN PELAJAR', flex: 3),
        _buildTh('PROGRAM', flex: 2),
        _buildTh('TAJUK KAJIAN', flex: 3),
        _buildTh('PENYELIA', flex: 2),
        _buildTh('PEMERIKSA 1', flex: 4),
        _buildTh('PEMERIKSA 2', flex: 4),
        _buildTh('PEMERIKSA 3', flex: 4),
        _buildTh('STATUS KEPUTUSAN PGC', width: 175, align: TextAlign.center),
        if (canShowActions) _buildTh('TINDAKAN', width: 100, align: TextAlign.center),
      ],
      rows: section.cases.asMap().entries.map((entry) {
        final idx = entry.key + 1;
        final c = entry.value;
        final internalEx = c.paper.vivaInternalExaminer;
        final externalExs = c.paper.vivaExternalExaminers;
        final ext1 = externalExs.isNotEmpty ? externalExs[0] : null;
        final ext2 = externalExs.length > 1 ? externalExs[1] : null;

        final progUpper = c.programmeShortForm.toUpperCase();
        final isTwoExaminers = progUpper == 'DBA' || progUpper == 'EDD' || progUpper == 'DN' ||
            (!progUpper.contains('PHD') && (progUpper.contains('DBA') || progUpper.contains('EDD') || progUpper.contains('DN')));

        return _buildTableRow(
          index: idx,
          isEven: idx.isEven,
          cells: [
            _buildTd('$idx', width: 44, align: TextAlign.center, isBold: true),
            _buildCell(
              width: null,
              flex: 3,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(c.candidateName, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
                  const SizedBox(height: 2),
                  Text(c.candidateId, style: const TextStyle(color: OrbitColors.textSecondary, fontSize: 14, fontWeight: FontWeight.w600)),
                  const SizedBox(height: 4),
                  Wrap(
                    spacing: 6,
                    children: [
                      Text('INTAKE: ${c.formattedIntake}', style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5)),
                      if (c.isRepeatExam)
                        OrbitBadge(label: c.repeatExamIndicator, variant: OrbitBadgeVariant.warning),
                    ],
                  ),
                ],
              ),
            ),
            _buildCell(
              width: null,
              flex: 2,
              child: Text(c.programmeShortForm, style: const TextStyle(color: OrbitColors.blueHorizon, fontSize: 15, fontWeight: FontWeight.w800)),
            ),
            _buildCell(
              width: null,
              flex: 3,
              child: Text(
                c.paper.activeTitle,
                style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600, height: 1.35),
              ),
            ),
            _buildCell(
              width: null,
              flex: 2,
              child: Text(
                c.paper.supervisors.isNotEmpty
                    ? '${c.paper.supervisors.first.name}, ${c.paper.supervisors.first.affiliation == "Internal OUM" || c.paper.supervisors.first.institutionName.contains("Open University Malaysia") ? "OUM" : c.paper.supervisors.first.institutionName}'
                    : 'Penyelia OUM',
                style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
              ),
            ),
            _buildCell(
              width: null,
              flex: 4,
              child: internalEx != null
                  ? _buildExaminerDetail(internalEx, isVivaExaminer: true)
                  : const Text('-'),
            ),
            _buildCell(
              width: null,
              flex: 4,
              child: ext1 != null
                  ? _buildExaminerDetail(ext1, isVivaExaminer: true)
                  : const Text('-'),
            ),
            _buildCell(
              width: null,
              flex: 4,
              child: isTwoExaminers
                  ? const Text('TIDAK BERKAITAN', style: TextStyle(fontSize: 13, fontStyle: FontStyle.italic, color: OrbitColors.textMuted))
                  : (ext2 != null
                      ? _buildExaminerDetail(ext2, isVivaExaminer: true)
                      : const Text('— (Belum Dilantik — Semasa Deliberasi PGC)', style: TextStyle(fontSize: 13, fontStyle: FontStyle.italic, color: OrbitColors.textMuted))),
            ),
            _buildCell(
              width: 175,
              align: TextAlign.center,
              child: Center(child: _buildDecisionStatusBadge(c)),
            ),
            if (canShowActions)
              _buildCell(
                width: 100,
                align: TextAlign.center,
                child: _buildCasePresentBtn(context, c),
              ),
          ],
        );
      }).toList(),
    );
  }

  // --- HELPER FOR PGC DECISION STATUS BADGE ---
  Widget _buildDecisionStatusBadge(GovernanceCase c) {
    final outcome = c.pgcOutcome;
    OrbitBadgeVariant variant;
    String label;

    switch (outcome) {
      case PgcDeliberationOutcome.diperakukan:
        variant = OrbitBadgeVariant.success;
        label = 'DIPERAKUKAN';
        break;
      case PgcDeliberationOutcome.diperakukanDenganPindaan:
        variant = OrbitBadgeVariant.info;
        label = 'DIPERAKUKAN DENGAN PINDAAN';
        break;
      case PgcDeliberationOutcome.ditangguhkan:
        variant = OrbitBadgeVariant.warning;
        label = 'DITANGGUHKAN';
        break;
      case PgcDeliberationOutcome.tidakDiperakukan:
        variant = OrbitBadgeVariant.critical;
        label = 'TIDAK DIPERAKUKAN';
        break;
      case PgcDeliberationOutcome.pending:
        variant = OrbitBadgeVariant.secondary;
        label = 'MENUNGGU KEPUTUSAN';
        break;
    }

    return OrbitBadge(
      label: label,
      variant: variant,
    );
  }

  // --- HELPER COMPONENT FOR SUPERVISOR CELL ---
  Widget _buildSupervisorDetail(AcademicSupervisor sup, {required bool isMain, bool isPgcAdded = false, String? customRoleLabel}) {
    final inst = (sup.affiliation == 'Internal OUM' || sup.institutionName.contains('Open University Malaysia'))
        ? 'OUM'
        : sup.institutionName;
    final roleMalay = customRoleLabel ?? sup.roleLabelMalay;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 6,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            OrbitBadge(
              label: roleMalay,
              variant: isMain ? OrbitBadgeVariant.primary : OrbitBadgeVariant.secondary,
            ),
            if (isPgcAdded || sup.appointmentSource == 'PENAMBAHAN PGC')
              const OrbitBadge(
                label: 'Syor PGC',
                variant: OrbitBadgeVariant.info,
              ),
          ],
        ),
        const SizedBox(height: 3),
        Text(
          '${sup.name}, $inst',
          style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14.5),
        ),
        if (sup.expertise.isNotEmpty) ...[
          const SizedBox(height: 2),
          Text(
            '(Bidang: ${sup.expertise})',
            style: const TextStyle(fontSize: 13.5, color: OrbitColors.textMuted),
          ),
        ],
        if (sup.cvUrl.isNotEmpty) ...[
          const SizedBox(height: 4),
          Builder(
            builder: (ctx) => InkWell(
              onTap: () {
                AssessorCvViewerModal.show(
                  ctx,
                  name: sup.name,
                  institution: sup.institutionName,
                  expertise: sup.expertise,
                  cvFileName: sup.cvUrl.isNotEmpty ? sup.cvUrl : null,
                );
              },
              child: Wrap(
                spacing: 6,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  const Icon(Icons.link_rounded, size: 14, color: OrbitColors.blueHorizon),
                  Text(
                    'CV: ${sup.cvVersion}',
                    style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: OrbitColors.blueHorizon, decoration: TextDecoration.underline),
                  ),
                  const OrbitBadge(label: 'CV VERIFIED', variant: OrbitBadgeVariant.success),
                ],
              ),
            ),
          ),
        ],
      ],
    );
  }

  // --- HELPER COMPONENT FOR EXAMINER CELL ---
  Widget _buildExaminerDetail(
    ExaminerNominee ex, {
    bool isVivaExaminer = false,
    bool isPdAssessor = false,
    bool isProposalPool = false,
  }) {
    if (ex.isNotApplicable) {
      return const Text(
        'TIDAK BERKAITAN',
        style: TextStyle(fontSize: 13, fontStyle: FontStyle.italic, color: OrbitColors.textMuted),
      );
    }

    final effectiveEx = ex.effectiveExaminer;
    final inst = effectiveEx.institution.contains('Open University Malaysia') ? 'OUM' : effectiveEx.institution;
    final resolvedCvUrl = effectiveEx.cvUrl.isNotEmpty
        ? effectiveEx.cvUrl
        : (effectiveEx.name.toLowerCase().contains('zabidi') ||
                effectiveEx.name.toLowerCase().contains('zaidi') ||
                effectiveEx.name.toLowerCase().contains('admah')
            ? 'CV_PROF DR AHMAD ZABIDI ABDUL RAZAK.pdf'
            : (effectiveEx.name.toLowerCase().contains('faridah')
                ? 'Dr_Faridah_Kassim_CV_2026.pdf'
                : (effectiveEx.name.toLowerCase().contains('zulkifli')
                    ? 'Prof_Dr_Zulkifli_Rahman_CV_2026.pdf'
                    : '')));

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (isProposalPool || isPdAssessor) ...[
          OrbitBadge(
            label: effectiveEx.nominationStatus == 'DIPERAKUKAN PGC' ? 'DIPERAKUKAN PGC' : 'DICADANGKAN OLEH PENYELIA',
            variant: effectiveEx.nominationStatus == 'DIPERAKUKAN PGC' ? OrbitBadgeVariant.success : OrbitBadgeVariant.secondary,
            maxLines: 2,
            overflow: TextOverflow.visible,
            softWrap: true,
          ),
          const SizedBox(height: 5),
        ],
        Text(
          '${effectiveEx.name}, $inst',
          style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14.5),
        ),
        if (effectiveEx.expertise.isNotEmpty) ...[
          const SizedBox(height: 2),
          Text(
            '(Bidang: ${effectiveEx.expertise})',
            style: const TextStyle(fontSize: 13.5, color: OrbitColors.textMuted),
          ),
        ],
        if (isVivaExaminer) ...[
          const SizedBox(height: 4),
          Wrap(
            spacing: 6,
            runSpacing: 4,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              if (effectiveEx.cvUrl.isNotEmpty) ...[
                Builder(
                  builder: (ctx) => InkWell(
                    onTap: () {
                      AssessorCvViewerModal.show(
                        ctx,
                        name: effectiveEx.name,
                        institution: effectiveEx.institution,
                        qualification: effectiveEx.qualification,
                        expertise: effectiveEx.expertise,
                        cvFileName: effectiveEx.cvUrl.isNotEmpty ? effectiveEx.cvUrl : null,
                      );
                    },
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.link_rounded, size: 14, color: OrbitColors.blueHorizon),
                        const SizedBox(width: 3),
                        Text(
                          'CV: ${effectiveEx.cvVersion}',
                          style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: OrbitColors.blueHorizon, decoration: TextDecoration.underline),
                        ),
                        const SizedBox(width: 4),
                        const OrbitBadge(label: 'CV VERIFIED', variant: OrbitBadgeVariant.success),
                      ],
                    ),
                  ),
                ),
              ],
              if (ex.isReplacedByPgc) ...[
                const OrbitBadge(
                  label: 'DIGANTIKAN OLEH PGC',
                  variant: OrbitBadgeVariant.warning,
                ),
                Text(
                  '(Ganti: ${ex.name} — ${ex.replacementReason ?? ""})',
                  style: const TextStyle(fontSize: 12, color: Color(0xFF92400E), fontWeight: FontWeight.w600),
                ),
              ] else if (ex.isPdContinuity || ex.appointmentSource == 'LANTIKAN PD') ...[
                Tooltip(
                  message: 'Penilai PD terdahulu — dicadangkan sebagai Pemeriksa Viva berdasarkan prinsip kontinuiti akademik.',
                  child: const OrbitBadge(
                    label: 'PENILAI PD TERDAHULU',
                    variant: OrbitBadgeVariant.primary,
                  ),
                ),
              ],
            ],
          ),
        ] else if (resolvedCvUrl.isNotEmpty) ...[
          const SizedBox(height: 4),
          Builder(
            builder: (ctx) => InkWell(
              onTap: () {
                AssessorCvViewerModal.show(
                  ctx,
                  name: effectiveEx.name,
                  institution: effectiveEx.institution,
                  qualification: effectiveEx.qualification,
                  expertise: effectiveEx.expertise,
                  cvFileName: resolvedCvUrl,
                );
              },
              child: Wrap(
                spacing: 6,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  const Icon(Icons.link_rounded, size: 14, color: OrbitColors.blueHorizon),
                  Text(
                    'CV: ${effectiveEx.cvVersion}',
                    style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: OrbitColors.blueHorizon, decoration: TextDecoration.underline),
                  ),
                  const OrbitBadge(label: 'CV VERIFIED', variant: OrbitBadgeVariant.success),
                ],
              ),
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildCasePresentBtn(BuildContext context, GovernanceCase c) {
    return InkWell(
      onTap: () {
        if (onOpenCasePresentation != null) {
          onOpenCasePresentation!(c);
        } else {
          final profile = InstitutionConfig.activeProfile;
          final effectiveAdmin = isAdmin ??
              ((profile.isManager || profile.isOfficer || profile.id == 'manager') &&
                  !profile.isProgrammeDirector &&
                  !profile.isAcademic &&
                  !profile.isSupervisor &&
                  !profile.isCandidate);
          PresentationWindowService.openPresentationWindow(
            context,
            type: 'paper',
            documentId: c.id,
            version: c.paper.version,
            cycleCode: c.assignedCycleCode,
            isAdmin: effectiveAdmin,
          );
        }
      },
      borderRadius: OrbitSpacing.borderRadiusSm,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: OrbitColors.blueHorizon.withValues(alpha: 0.08),
          borderRadius: OrbitSpacing.borderRadiusSm,
          border: Border.all(color: OrbitColors.blueHorizon.withValues(alpha: 0.3)),
        ),
        child: const FittedBox(
          fit: BoxFit.scaleDown,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.slideshow_rounded, size: 15, color: OrbitColors.blueHorizon),
              SizedBox(width: 4),
              Text(
                'Bentang',
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w800,
                  color: OrbitColors.blueHorizon,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // --- REUSABLE TABLE WRAPPER & ROW BUILDERS ---
  Widget _buildTableWrapper({
    required List<Widget> headers,
    required List<Widget> rows,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: OrbitSpacing.xl),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: isPrintMode ? BorderRadius.zero : OrbitSpacing.borderRadiusSm,
        border: Border.all(color: OrbitColors.border, width: 1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Table Header
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: const BoxDecoration(
              color: Color(0xFFF1F5F9), // Formal slate light table header
              border: Border(bottom: BorderSide(color: OrbitColors.border, width: 1.5)),
            ),
            child: Row(children: headers),
          ),
          // Table Body Rows
          ...rows,
        ],
      ),
    );
  }

  Widget _buildTh(String label, {double? width, int? flex, TextAlign align = TextAlign.left}) {
    final textWidget = Padding(
      padding: const EdgeInsets.symmetric(horizontal: 6),
      child: Text(
        label,
        textAlign: align,
        style: const TextStyle(
          fontSize: 13.5,
          fontWeight: FontWeight.w900,
          color: Color(0xFF334155),
          letterSpacing: 0.4,
        ),
      ),
    );

    if (width != null) {
      return SizedBox(width: width, child: textWidget);
    }
    return Expanded(flex: flex ?? 1, child: textWidget);
  }

  Widget _buildTableRow({
    required int index,
    required bool isEven,
    required List<Widget> cells,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: isEven ? const Color(0xFFFAFAFA) : Colors.white,
        border: const Border(bottom: BorderSide(color: Color(0xFFE2E8F0), width: 0.8)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: cells,
      ),
    );
  }

  Widget _buildTd(String text, {double? width, int? flex, TextAlign align = TextAlign.left, bool isBold = false}) {
    final textWidget = Padding(
      padding: const EdgeInsets.symmetric(horizontal: 6),
      child: Text(
        text,
        textAlign: align,
        style: TextStyle(
          fontSize: 14.5,
          fontWeight: isBold ? FontWeight.w800 : FontWeight.w500,
          color: OrbitColors.textPrimary,
        ),
      ),
    );

    if (width != null) {
      return SizedBox(width: width, child: textWidget);
    }
    return Expanded(flex: flex ?? 1, child: textWidget);
  }

  Widget _buildCell({
    required Widget child,
    double? width,
    int? flex,
    TextAlign align = TextAlign.left,
  }) {
    final cellContent = Padding(
      padding: const EdgeInsets.symmetric(horizontal: 6),
      child: child,
    );
    if (width != null) {
      return SizedBox(width: width, child: cellContent);
    }
    return Expanded(flex: flex ?? 1, child: cellContent);
  }
}
