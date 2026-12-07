import '../../auth/doctoral_workspace.dart';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import '../../../config/institution_config.dart';
import '../../../design_system/orbit_colors.dart';
import '../../../design_system/orbit_spacing.dart';
import '../../../design_system/orbit_typography.dart';
import '../../../shared/services/file_service/orbit_file_service.dart';
import '../../../shared/services/notifications/orbit_notification_service.dart';
import '../../../shared/widgets/orbit_badge.dart';
import '../../../shared/widgets/orbit_card.dart';
import '../../../shared/widgets/orbit_notification_panel.dart';
import '../../../shared/widgets/orbit_reset_password_modal.dart';
import '../models/academic_profile_models.dart';
import 'widgets/academic_profile_edit_modal.dart';
import 'widgets/academic_workspace_header.dart';
import 'widgets/bank_account_change_modal.dart';
import 'widgets/oum_cv_preview_modal.dart';

/// Comprehensive Academic Profile & OUM Dossier View for ORBIT V1.
///
/// Features 6 Structured Information Pillars:
/// 1. Academic Identity & Classification (Institutional Relationship & Payment Treatment)
/// 2. Contact Information & Emergency Contacts
/// 3. Academic Expertise, 3-Source Supervision Track Record & Publications (Separate Indexing & Quartile)
/// 4. Academic Integrity & Conflict of Interest Declaration
/// 5. External Academic Identity Verification (One-time Onboarding)
/// 6. Governed Remuneration & Bank Details (Salaried Employment vs Direct Honorarium & Ask Admin)
class AcademicProfileView extends StatefulWidget {
  const AcademicProfileView({
    super.key,
    this.viewModel,
    this.onNavigateToRoute,
  });

  final dynamic viewModel;
  final ValueChanged<String>? onNavigateToRoute;

  @override
  State<AcademicProfileView> createState() => _AcademicProfileViewState();
}

class _AcademicProfileViewState extends State<AcademicProfileView> {
  late SupervisorAcademicProfile _profile;
  bool _isBankUnmasked = false;
  bool _showAuditTrail = false;

  @override
  void initState() {
    super.initState();
    _profile = AcademicProfileRepository.getProfile(
      InstitutionConfig.activeProfile.id,
    );
  }

  @override
  void didUpdateWidget(AcademicProfileView oldWidget) {
    super.didUpdateWidget(oldWidget);
    setState(() {
      _profile = AcademicProfileRepository.getProfile(
        InstitutionConfig.activeProfile.id,
      );
    });
  }

  void _openEditModal() {
    AcademicProfileEditModal.show(
      context,
      profile: _profile,
      onSaved: (updated) {
        setState(() {
          _profile = updated;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            backgroundColor: OrbitColors.success,
            content: Text('Academic Profile & Dossier updated successfully.'),
          ),
        );
      },
    );
  }

  void _openCvPreview() {
    OumCvPreviewModal.show(
      context,
      profile: _profile,
    );
  }

  Future<void> _handleDirectPhotoUpload() async {
    final result = await OrbitFileService.pickImage(maxSizeBytes: 2 * 1024 * 1024);
    if (result.isSuccess && result.file != null) {
      final updated = _profile.copyWith(
        avatarBytes: result.file!.bytes,
        avatarUrl: result.file!.dataUrl,
        lastUpdated: DateTime.now(),
      );
      AcademicProfileRepository.saveProfile(updated);
      if (!mounted) return;
      setState(() {
        _profile = updated;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: OrbitColors.success,
          content: Text('Profile photo "${result.file!.name}" updated successfully.'),
        ),
      );
    } else if (result.errorMessage != null) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: OrbitColors.critical,
          content: Text(result.errorMessage!),
        ),
      );
    }
  }

  Future<void> _handleCvUpload() async {
    final result = await OrbitFileService.pickDocument(
      allowedExtensions: const ['pdf'],
      maxSizeBytes: 10 * 1024 * 1024,
    );
    if (result.isSuccess && result.file != null) {
      final updated = _profile.copyWith(
        supportingCvFileName: result.file!.name,
        verificationStatus: ProfileVerificationStatus.submitted,
        lastUpdated: DateTime.now(),
      );
      AcademicProfileRepository.saveProfile(updated);
      if (!mounted) return;
      setState(() {
        _profile = updated;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: OrbitColors.success,
          content: Text('Curriculum Vitae "${result.file!.name}" uploaded and submitted for verification.'),
        ),
      );
    }
  }

  void _downloadAcademicCv() {
    final fileName = _profile.supportingCvFileName ?? '${_profile.fullName.replaceAll(" ", "_")}_Official_OUM_CV_2026.pdf';
    final cvText = '''
================================================================================
OPEN UNIVERSITY MALAYSIA (OUM)
OFFICIAL ACADEMIC CURRICULUM VITAE & DOSSIER
================================================================================

1. ACADEMIC IDENTITY & CREDENTIALS
Name: ${_profile.displayNameWithTitle}
Academic Category: ${_profile.academicCategory.label}
Institutional Relationship: ${_profile.institutionalRelationship.label}
Payment Treatment: ${_profile.paymentTreatment.label}
Academic Rank: ${_profile.academicRank}
Faculty: ${_profile.faculty}
Department: ${_profile.department}
Highest Qualification: ${_profile.highestQualificationTitle} (${_profile.qualificationAwardingInstitution})

2. POSTGRADUATE SUPERVISION TRACK RECORD (3-SOURCE PROVENANCE)
A. OUM Supervision Record:
   - Historical Completed (PhD): ${_profile.historicalDoctoralCompleted}
   - Historical Completed (Master's): ${_profile.historicalMasterCompleted}
   - Active Doctoral Supervisees: ${_profile.activeDoctoralLoad} / ${_profile.maxDoctoralCapacity ?? 'Verification Required'}
   - Capacity Status: ${_profile.capacityStatus.label}
B. External / Previous Institution Supervision Record:
   - External Completed (Doctoral): ${_profile.verifiedExternalDoctoralCompleted}
   - External Completed (Master's): ${_profile.verifiedExternalMasterCompleted}

3. RESEARCH SPECIALISATIONS & KEYWORDS
Research Areas: ${_profile.researchInterests.join(', ')}
Keywords: ${_profile.expertiseKeywords.join(', ')}

4. VERIFIED PUBLICATIONS (${_profile.publications.length})
${_profile.publications.map((p) => '• ${p.title} (${p.publicationYear}) - ${p.venueName} [${p.indexingSource.label} / ${p.quartile.label}]').join('\n')}

5. INSTITUTIONAL AFFILIATIONS & ETHICS
Affiliations: ${_profile.affiliateInstitutions.join(', ')}
Ethics Declaration: ${_profile.conflictDeclarationText}

Certified Institutional Record — ORBIT Postgraduate Governance
================================================================================
''';

    final bytes = Uint8List.fromList(cvText.codeUnits);
    final file = OrbitPlatformFile(
      name: fileName,
      size: bytes.length,
      bytes: bytes,
      extension: 'pdf',
      mimeType: 'application/pdf',
    );

    OrbitFileService.viewOrDownload(file);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: OrbitColors.success,
        content: Text('Downloading academic CV file: $fileName'),
      ),
    );
  }

  void _openBankChangeRequestModal() {
    BankAccountChangeModal.show(
      context,
      currentProfile: _profile,
      onSubmitted: (req) {
        final newRequests = List<BankAccountChangeRequest>.from(_profile.bankChangeRequests)..add(req);
        final newAudit = List<AcademicProfileAuditEvent>.from(_profile.auditTrail)
          ..add(
            AcademicProfileAuditEvent(
              id: 'AUD-${DateTime.now().millisecondsSinceEpoch}',
              timestamp: DateTime.now(),
              actor: _profile.displayNameWithTitle,
              action: 'Bank Account Change Request Submitted via Ask Admin (Step 1)',
              referenceOrStatus: 'Req ID: ${req.requestId} · Status: Pending Admin Review',
              reason: req.reason,
            ),
          );

        final updated = _profile.copyWith(
          bankChangeRequests: newRequests,
          auditTrail: newAudit,
        );
        AcademicProfileRepository.saveProfile(updated);
        setState(() {
          _profile = updated;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            backgroundColor: OrbitColors.blueHorizon,
            content: Text('Bank account change request submitted for OUMGC Admin review (Step 1 of 2).'),
          ),
        );
      },
    );
  }

  void _handleAdminAuthoriseBankUnlock(BankAccountChangeRequest req) {
    final updatedRequests = _profile.bankChangeRequests.map((r) {
      if (r.requestId == req.requestId) {
        return r.copyWith(
          status: 'Approved / Unlocked for Update',
          reviewedBy: 'OUMGC Finance Administrator',
          reviewedAt: DateTime.now(),
          reviewRemarks: 'One-time replacement details entry authorized.',
        );
      }
      return r;
    }).toList();

    final unlockedBank = _profile.paymentAccount?.copyWith(isLocked: false);

    final newAudit = List<AcademicProfileAuditEvent>.from(_profile.auditTrail)
      ..add(
        AcademicProfileAuditEvent(
          id: 'AUD-${DateTime.now().millisecondsSinceEpoch}',
          timestamp: DateTime.now(),
          actor: 'OUMGC Finance Administrator',
          action: 'Bank Account Change Request Approved & Form Unlocked (Step 2)',
          referenceOrStatus: 'Req ID: ${req.requestId} · Form Unlocked for Academic Entry',
        ),
      );

    final updated = _profile.copyWith(
      bankChangeRequests: updatedRequests,
      paymentAccount: unlockedBank,
      auditTrail: newAudit,
    );
    AcademicProfileRepository.saveProfile(updated);
    setState(() {
      _profile = updated;
    });
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        backgroundColor: OrbitColors.success,
        content: Text('Bank account update authorized by Admin. The account form is now unlocked for replacement entry.'),
      ),
    );
  }

  void _openReplacementBankModal() {
    ReplacementBankAccountModal.show(
      context,
      currentProfile: _profile,
      onSubmitted: (replacement) {
        // Archive old account to immutable bankHistory
        final newHistory = List<PaymentAccountDetails>.from(_profile.bankHistory);
        if (_profile.paymentAccount != null) {
          newHistory.add(_profile.paymentAccount!);
        }

        final updatedRequests = _profile.bankChangeRequests.map((r) {
          if (r.status.contains('Approved') || r.status.contains('Pending')) {
            return r.copyWith(
              status: 'Completed / Finance Verification',
              proposedBankDetails: replacement,
            );
          }
          return r;
        }).toList();

        final newAudit = List<AcademicProfileAuditEvent>.from(_profile.auditTrail)
          ..add(
            AcademicProfileAuditEvent(
              id: 'AUD-${DateTime.now().millisecondsSinceEpoch}',
              timestamp: DateTime.now(),
              actor: _profile.displayNameWithTitle,
              action: 'Replacement Bank Account Submitted for Finance Verification (Step 3)',
              referenceOrStatus: 'New Bank: ${replacement.bankName} · Status: Under Finance Verification',
            ),
          );

        final updated = _profile.copyWith(
          paymentAccount: replacement,
          bankHistory: newHistory,
          bankChangeRequests: updatedRequests,
          auditTrail: newAudit,
        );
        AcademicProfileRepository.saveProfile(updated);
        setState(() {
          _profile = updated;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            backgroundColor: OrbitColors.success,
            content: Text('Replacement bank details submitted and routed for Finance Verification.'),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final verified = DoctoralWorkspaceScope.maybeOf(context);
    if (verified != null) return DoctoralWorkspaceRecords(scope: verified);
    return SingleChildScrollView(
      padding: const EdgeInsets.all(OrbitSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 1. Navy Header with Academic-Neutral Nomenclature
          AcademicWorkspaceHeader(
            title: 'Academic Profile & OUM Dossier',
            subtitle:
                'View and manage your contact information, academic biography, research domains, CV credentials, and institutional capacity.',
            portalModeBadge:
                '${_profile.displayNameWithTitle} (${_profile.academicRank})',
            unreadNotificationsCount:
                OrbitNotificationService.instance.getUnreadCount(InstitutionConfig.activeProfile.id),
            onNotificationsPressed: () {
              OrbitNotificationPanel.show(
                context,
                activeProfile: InstitutionConfig.activeProfile,
                onNavigateToRoute: widget.onNavigateToRoute,
              );
            },
            onProfilePressed: () {},
            statusMetrics: [
              HeaderMetricItem(
                label: 'Supervision Capacity',
                value: _profile.maxDoctoralCapacity != null
                    ? '${_profile.currentSuperviseesCount} / ${_profile.maxDoctoralCapacity} Active'
                    : '${_profile.currentSuperviseesCount} Active (Verification Required)',
                valueColor: const Color(0xFF00C7B5),
                dotColor: const Color(0xFF00C7B5),
              ),
              HeaderMetricItem(
                label: 'Available Capacity',
                value: _profile.availableDoctoralCapacity != null
                    ? '${_profile.availableDoctoralCapacity} Places Available'
                    : 'Capacity Verification Required',
                valueColor: const Color(0xFF38BDF8),
                dotColor: const Color(0xFF38BDF8),
              ),
              HeaderMetricItem(
                label: 'Institutional Affiliation',
                value: _profile.authenticPrimaryFaculty,
              ),
              const HeaderMetricItem(
                label: 'OUM Master CV',
                value: 'Verified & Attached (2026)',
                valueColor: Color(0xFF38BDF8),
              ),
            ],
          ),

          const SizedBox(height: OrbitSpacing.xl),

          // 2. Profile Dossier Box
          OrbitCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 12,
                  runSpacing: 8,
                  children: [
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.account_box_outlined, color: OrbitColors.blueHorizon, size: 22),
                        const SizedBox(width: 8),
                        Flexible(
                          child: Text(
                            'Academic Profile & Credentials Settings',
                            style: OrbitTypography.sectionTitle(),
                          ),
                        ),
                      ],
                    ),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        OutlinedButton.icon(
                          onPressed: () => OrbitResetPasswordModal.show(
                            context,
                            profile: InstitutionConfig.activeProfile,
                          ),
                          icon: const Icon(Icons.lock_reset_rounded, size: 16),
                          label: const Text('RESET PASSWORD'),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: const Color(0xFF091E42),
                            side: const BorderSide(color: Color(0xFFCBD5E1)),
                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
                            textStyle: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800),
                          ),
                        ),
                        ElevatedButton.icon(
                          onPressed: _openEditModal,
                          icon: const Icon(Icons.edit_note_rounded, size: 16),
                          label: const Text('UPDATE PROFILE & DOSSIER'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF091E42),
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
                            textStyle: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  'Manage your verified academic identity, emergency contacts, research specialisations, and financial remuneration information.',
                  style: OrbitTypography.bodySmall(color: OrbitColors.textMuted),
                ),
                const SizedBox(height: OrbitSpacing.md),

                // Lifecycle Verification Status Banner (Draft / Submitted / Returned)
                _buildVerificationStatusBanner(),

                // Avatar and Photo Badge Row
                _buildAvatarBar(),

                const SizedBox(height: OrbitSpacing.lg),

                // About Me / Professional Profile
                _buildAboutMeCard(),

                const SizedBox(height: OrbitSpacing.lg),

                // Structured Pillars Layout
                LayoutBuilder(
                  builder: (context, constraints) {
                    final isWide = constraints.maxWidth >= 900;

                    if (!isWide) {
                      return Column(
                        children: [
                          _buildAcademicIdentityCard(),
                          const SizedBox(height: OrbitSpacing.md),
                          _buildAcademicQualificationsCard(),
                          const SizedBox(height: OrbitSpacing.md),
                          _buildAffiliateInstitutionsCard(),
                          const SizedBox(height: OrbitSpacing.md),
                          _buildContactInfoCard(),
                          const SizedBox(height: OrbitSpacing.md),
                          _buildExpertiseAndSupervisionCard(),
                          const SizedBox(height: OrbitSpacing.md),
                          _buildIntegrityAndEthicsCard(),
                        ],
                      );
                    }

                    return Column(
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(child: _buildAcademicIdentityCard()),
                            const SizedBox(width: OrbitSpacing.lg),
                            Expanded(child: _buildContactInfoCard()),
                          ],
                        ),
                        const SizedBox(height: OrbitSpacing.lg),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(child: _buildAcademicQualificationsCard()),
                            const SizedBox(width: OrbitSpacing.lg),
                            Expanded(child: _buildAffiliateInstitutionsCard()),
                          ],
                        ),
                        const SizedBox(height: OrbitSpacing.lg),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(child: _buildExpertiseAndSupervisionCard()),
                            const SizedBox(width: OrbitSpacing.lg),
                            Expanded(child: _buildIntegrityAndEthicsCard()),
                          ],
                        ),
                      ],
                    );
                  },
                ),
              ],
            ),
          ),

          const SizedBox(height: OrbitSpacing.xl),

          // 3. Identity Verification Card (For External Academics)
          if (_profile.academicCategory.isExternal) ...[
            _buildExternalIdentityCard(),
            const SizedBox(height: OrbitSpacing.xl),
          ],

          // 4. Master Curriculum Vitae (CV) & Publications Card
          _buildMasterCvCard(),

          const SizedBox(height: OrbitSpacing.xl),

          // 5. Bank & Remuneration Details Card
          _buildBankDetailsCard(),
        ],
      ),
    );
  }

  Widget _buildAvatarBar() {
    final hasBytes = _profile.avatarBytes != null;
    final hasUrl = _profile.avatarUrl != null && _profile.avatarUrl!.isNotEmpty;

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 14,
        runSpacing: 10,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              CircleAvatar(
                radius: 28,
                backgroundColor: const Color(0xFF0F2A4A),
                backgroundImage: hasBytes ? MemoryImage(_profile.avatarBytes!) : (hasUrl ? NetworkImage(_profile.avatarUrl!) as ImageProvider : null),
                child: (!hasBytes && !hasUrl)
                    ? Text(
                        _profile.personalTitle.isNotEmpty && _profile.fullName.isNotEmpty
                            ? '${_profile.fullName.split(' ').first[0]}${_profile.fullName.split(' ').last[0]}'
                            : 'HI',
                        style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold),
                      )
                    : null,
              ),
              const SizedBox(width: 14),
              Flexible(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: 8,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(_profile.displayNameWithTitle, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                        OrbitBadge(
                          label: _profile.academicCategory.label,
                          variant: _profile.academicCategory.isInternal
                              ? OrbitBadgeVariant.secondary
                              : OrbitBadgeVariant.info,
                        ),
                        OrbitBadge(
                          label: _profile.verificationStatus.label,
                          variant: _profile.verificationStatus == ProfileVerificationStatus.verified
                              ? OrbitBadgeVariant.success
                              : (_profile.verificationStatus == ProfileVerificationStatus.submitted
                                  ? OrbitBadgeVariant.warning
                                  : (_profile.verificationStatus == ProfileVerificationStatus.returned
                                      ? OrbitBadgeVariant.critical
                                      : OrbitBadgeVariant.neutral)),
                        ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text('${_profile.academicRank} · ${_profile.faculty}', style: const TextStyle(fontSize: 11.5, color: Color(0xFF64748B))),
                  ],
                ),
              ),
            ],
          ),
          OutlinedButton.icon(
            onPressed: _handleDirectPhotoUpload,
            icon: const Icon(Icons.photo_camera_outlined, size: 14),
            label: const Text('Change Photo'),
            style: OutlinedButton.styleFrom(
              foregroundColor: const Color(0xFF0F2A4A),
              side: const BorderSide(color: Color(0xFF0F2A4A)),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              textStyle: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildVerificationStatusBanner() {
    final status = _profile.verificationStatus;
    if (status == ProfileVerificationStatus.verified) {
      return const SizedBox.shrink();
    }

    Color bgColor;
    Color borderColor;
    IconData icon;
    String title;
    String description;
    bool showSubmitButton = false;

    switch (status) {
      case ProfileVerificationStatus.draft:
        bgColor = const Color(0xFFF1F5F9);
        borderColor = const Color(0xFF94A3B8);
        icon = Icons.edit_note_rounded;
        title = 'Draft Profile (${_profile.profileVersion})';
        description =
            'Changes saved to this profile are private draft records. Candidate Supervisor Discovery continues displaying your previous verified snapshot until you submit and OUMGC approves.';
        showSubmitButton = true;
        break;
      case ProfileVerificationStatus.submitted:
        bgColor = const Color(0xFFFEF3C7);
        borderColor = const Color(0xFFF59E0B);
        icon = Icons.pending_actions_rounded;
        title = 'Submitted for Verification (${_profile.profileVersion})';
        description =
            'Your updated profile and dossier was submitted on ${_profile.submittedAt != null ? _formatDate(_profile.submittedAt!) : 'recently'} and is currently pending review by OUMGC. Candidate discovery continues showing your previous verified snapshot.';
        break;
      case ProfileVerificationStatus.returned:
        bgColor = const Color(0xFFFEE2E2);
        borderColor = const Color(0xFFEF4444);
        icon = Icons.assignment_return_rounded;
        title = 'Returned for Correction (${_profile.profileVersion})';
        description =
            'Reviewer note: "${_profile.returnReason ?? 'Please update requested sections and resubmit.'}" Your previous verified snapshot remains active in candidate discovery.';
        showSubmitButton = true;
        break;
      case ProfileVerificationStatus.verified:
        return const SizedBox.shrink();
    }

    return Container(
      margin: const EdgeInsets.only(bottom: OrbitSpacing.md),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: borderColor),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 20, color: borderColor),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                const SizedBox(height: 2),
                Text(description, style: const TextStyle(fontSize: 12, height: 1.35)),
              ],
            ),
          ),
          if (showSubmitButton) ...[
            const SizedBox(width: 8),
            ElevatedButton.icon(
              key: const Key('banner_submit_for_verification_btn'),
              onPressed: () {
                AcademicProfileRepository.submitForVerification(_profile.id);
                setState(() {
                  _profile = AcademicProfileRepository.getProfile(_profile.id);
                });
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Profile submitted for OUMGC verification.'),
                    backgroundColor: Color(0xFF0F2A4A),
                  ),
                );
              },
              icon: const Icon(Icons.send_rounded, size: 14),
              label: const Text('Submit for Verification'),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF0F2A4A),
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                textStyle: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold),
              ),
            ),
          ],
        ],
      ),
    );
  }

  String _formatDate(DateTime dt) {
    return '${dt.day.toString().padLeft(2, '0')}/${dt.month.toString().padLeft(2, '0')}/${dt.year}';
  }

  // ABOUT ME / PROFESSIONAL PROFILE
  Widget _buildAboutMeCard() {
    final hasAboutMe = _profile.aboutMe != null && _profile.aboutMe!.trim().isNotEmpty;
    final isVerified = _profile.isVerifiedByAdmin;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(OrbitSpacing.md),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        borderRadius: OrbitSpacing.borderRadiusMd,
        border: Border.all(color: OrbitColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 8,
            runSpacing: 6,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.person_pin_outlined, size: 18, color: OrbitColors.blueHorizon),
                  const SizedBox(width: 8),
                  Text('ABOUT ME / PROFESSIONAL PROFILE', style: OrbitTypography.tableHeader()),
                ],
              ),
              OrbitBadge(
                label: isVerified ? 'Verified & Publicly Visible' : 'Pending Verification (Private)',
                variant: isVerified ? OrbitBadgeVariant.success : OrbitBadgeVariant.warning,
              ),
            ],
          ),
          const SizedBox(height: 10),
          if (hasAboutMe)
            Text(
              _profile.aboutMe!,
              style: const TextStyle(fontSize: 13, height: 1.5, color: OrbitColors.textPrimary),
            )
          else
            const Text(
              'No professional profile summary recorded. Click "UPDATE PROFILE & DOSSIER" to add your academic background and supervision strengths.',
              style: TextStyle(fontSize: 12.5, color: OrbitColors.textMuted, fontStyle: FontStyle.italic),
            ),
          const SizedBox(height: 8),
          Text(
            isVerified
                ? 'This verified summary is displayed to postgraduate candidates during supervisor discovery and to academic committees.'
                : 'Note: Unverified drafts remain hidden from candidate supervisor discovery until verified by OUMGC/Admin.',
            style: const TextStyle(fontSize: 11, color: Color(0xFF64748B)),
          ),
        ],
      ),
    );
  }

  // ACADEMIC QUALIFICATIONS
  Widget _buildAcademicQualificationsCard() {
    final phd = _profile.phdQualification;
    final master = _profile.masterQualification;

    return Container(
      padding: const EdgeInsets.all(OrbitSpacing.md),
      decoration: BoxDecoration(
        color: OrbitColors.surfaceSubdued,
        borderRadius: OrbitSpacing.borderRadiusMd,
        border: Border.all(color: OrbitColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.school_outlined, size: 16, color: OrbitColors.blueHorizon),
              const SizedBox(width: 6),
              Expanded(
                child: Text('ACADEMIC QUALIFICATIONS', style: OrbitTypography.tableHeader()),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // Doctoral Qualification Entry
          _buildQualificationEntry(
            title: 'A. Doctoral Qualification',
            degree: phd?.degreeTitle,
            field: phd?.fieldOfStudy,
            institution: phd?.awardingInstitution,
            year: phd != null && phd.graduationYear > 0 ? '${phd.graduationYear}' : null,
            isVerified: phd?.isVerified ?? false,
          ),

          const SizedBox(height: 12),

          // Master's Qualification Entry
          _buildQualificationEntry(
            title: 'B. Master’s Qualification',
            degree: master?.degreeTitle,
            field: master?.fieldOfStudy,
            institution: master?.awardingInstitution,
            year: master != null && master.graduationYear > 0 ? '${master.graduationYear}' : null,
            isVerified: master?.isVerified ?? false,
          ),
        ],
      ),
    );
  }

  Widget _buildQualificationEntry({
    required String title,
    required String? degree,
    required String? field,
    required String? institution,
    required String? year,
    required bool isVerified,
  }) {
    final hasRecord = (degree != null && degree.isNotEmpty) || (institution != null && institution.isNotEmpty);

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: OrbitColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: Color(0xFF0F2A4A))),
              if (hasRecord)
                OrbitBadge(
                  label: isVerified ? 'Verified' : 'Pending Verification',
                  variant: isVerified ? OrbitBadgeVariant.success : OrbitBadgeVariant.warning,
                ),
            ],
          ),
          const SizedBox(height: 6),
          if (!hasRecord)
            const Text(
              'No verified qualification recorded.',
              style: TextStyle(fontSize: 12, color: OrbitColors.textMuted, fontStyle: FontStyle.italic),
            )
          else ...[
            Text(degree ?? 'Doctoral Degree', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: OrbitColors.textPrimary)),
            if (field != null && field.isNotEmpty) ...[
              const SizedBox(height: 2),
              Text('Specialisation: $field', style: const TextStyle(fontSize: 12, color: OrbitColors.textSecondary)),
            ],
            const SizedBox(height: 2),
            Text(
              'Awarded by: ${institution ?? "Institution not recorded"}${year != null ? " ($year)" : ""}',
              style: const TextStyle(fontSize: 11.5, color: Color(0xFF64748B), fontWeight: FontWeight.w500),
            ),
          ],
        ],
      ),
    );
  }

  // AFFILIATE INSTITUTIONS
  Widget _buildAffiliateInstitutionsCard() {
    final affiliates = _profile.effectiveAffiliateInstitutions;

    return Container(
      padding: const EdgeInsets.all(OrbitSpacing.md),
      decoration: BoxDecoration(
        color: OrbitColors.surfaceSubdued,
        borderRadius: OrbitSpacing.borderRadiusMd,
        border: Border.all(color: OrbitColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.account_balance_outlined, size: 16, color: OrbitColors.blueHorizon),
              const SizedBox(width: 6),
              Expanded(
                child: Text('AFFILIATE INSTITUTIONS', style: OrbitTypography.tableHeader()),
              ),
            ],
          ),
          const SizedBox(height: 12),
          // Primary Affiliation Card
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(6),
              border: Border.all(color: OrbitColors.border),
            ),
            child: Row(
              children: [
                const Icon(Icons.school, size: 16, color: OrbitColors.blueHorizon),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Open University Malaysia (OUM)', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12.5)),
                      Text('Primary Academic Affiliation · ${_profile.faculty}', style: const TextStyle(fontSize: 11, color: OrbitColors.textSecondary)),
                    ],
                  ),
                ),
                const OrbitBadge(label: 'Primary OUM', variant: OrbitBadgeVariant.info),
              ],
            ),
          ),
          const SizedBox(height: 10),
          if (affiliates.isEmpty)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(6),
                border: Border.all(color: OrbitColors.border),
              ),
              child: const Text(
                'No verified affiliate institutions recorded.',
                style: TextStyle(fontSize: 12, color: OrbitColors.textMuted, fontStyle: FontStyle.italic),
              ),
            )
          else
            ...affiliates.map((item) {
              return Container(
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(color: OrbitColors.border),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.business_outlined, size: 16, color: OrbitColors.textSecondary),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(item.institutionName, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
                          Text(
                            item.periodOrYear != null && item.periodOrYear!.isNotEmpty
                                ? '${item.relationshipOrRole} · ${item.periodOrYear}'
                                : item.relationshipOrRole,
                            style: const TextStyle(fontSize: 11, color: Color(0xFF64748B)),
                          ),
                        ],
                      ),
                    ),
                    OrbitBadge(
                      label: item.isVerified ? 'Verified' : 'Pending',
                      variant: item.isVerified ? OrbitBadgeVariant.success : OrbitBadgeVariant.warning,
                    ),
                  ],
                ),
              );
            }),
        ],
      ),
    );
  }

  // PILLAR 1: ACADEMIC IDENTITY
  Widget _buildAcademicIdentityCard() {
    return Container(
      padding: const EdgeInsets.all(OrbitSpacing.md),
      decoration: BoxDecoration(
        color: OrbitColors.surfaceSubdued,
        borderRadius: OrbitSpacing.borderRadiusMd,
        border: Border.all(color: OrbitColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.badge_outlined, size: 16, color: OrbitColors.blueHorizon),
              const SizedBox(width: 6),
              Expanded(
                child: Text('1. ACADEMIC IDENTITY & CLASSIFICATION', style: OrbitTypography.tableHeader()),
              ),
            ],
          ),
          const SizedBox(height: 12),
          _buildFieldDisplay('Academic Category', _profile.academicCategory.label),
          const SizedBox(height: 10),
          _buildFieldDisplay('Institutional Relationship', _profile.institutionalRelationship.label),
          const SizedBox(height: 10),
          _buildFieldDisplay('Payment Treatment', _profile.paymentTreatment.label),
          const SizedBox(height: 10),
          _buildFieldDisplay('Official Title / Salutation', _profile.personalTitle),
          const SizedBox(height: 10),
          _buildFieldDisplay('Full Legal Name', _profile.fullName, isReadOnly: true),
          const SizedBox(height: 10),
          _buildFieldDisplay('Academic Rank (Supervision Capacity)', _profile.maxDoctoralCapacity != null ? '${_profile.academicRank} (Max: ${_profile.maxDoctoralCapacity})' : '${_profile.academicRank} (Capacity Verification Required)'),
          const SizedBox(height: 10),
          _buildFieldDisplay('Faculty & Department', '${_profile.faculty} · ${_profile.department}'),
        ],
      ),
    );
  }

  // PILLAR 2: CONTACT INFORMATION
  Widget _buildContactInfoCard() {
    return Container(
      padding: const EdgeInsets.all(OrbitSpacing.md),
      decoration: BoxDecoration(
        color: OrbitColors.surfaceSubdued,
        borderRadius: OrbitSpacing.borderRadiusMd,
        border: Border.all(color: OrbitColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.contacts_outlined, size: 16, color: OrbitColors.blueHorizon),
              const SizedBox(width: 6),
              Expanded(
                child: Text('2. CONTACT INFORMATION', style: OrbitTypography.tableHeader()),
              ),
            ],
          ),
          const SizedBox(height: 12),
          _buildFieldDisplay('Institutional Email Address', _profile.institutionalEmail, isReadOnly: true),
          const SizedBox(height: 10),
          _buildFieldDisplay('Mobile Phone [Private]', _profile.mobilePhone.isNotEmpty ? _profile.mobilePhone : '+6012-3456789'),
          const SizedBox(height: 10),
          _buildFieldDisplay('Office / Correspondence Address', _profile.officeAddress),
          const SizedBox(height: 10),
          _buildFieldDisplay(
            'Emergency Contact',
            '${_profile.emergencyContactName} (${_profile.emergencyContactRelationship}) · ${_profile.emergencyContactPhone}',
          ),
        ],
      ),
    );
  }

  // PILLAR 3: ACADEMIC EXPERTISE & 3-SOURCE SUPERVISION
  Widget _buildExpertiseAndSupervisionCard() {
    return Container(
      padding: const EdgeInsets.all(OrbitSpacing.md),
      decoration: BoxDecoration(
        color: OrbitColors.surfaceSubdued,
        borderRadius: OrbitSpacing.borderRadiusMd,
        border: Border.all(color: OrbitColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.psychology_outlined, size: 16, color: OrbitColors.blueHorizon),
              const SizedBox(width: 6),
              Expanded(
                child: Text('3. ACADEMIC EXPERTISE & SUPERVISION RECORD', style: OrbitTypography.tableHeader()),
              ),
            ],
          ),
          const SizedBox(height: 12),
          _buildFieldDisplay('Research Interests', _profile.researchInterests.isNotEmpty ? _profile.researchInterests.join(', ') : 'Educational Leadership & Digital Transformation'),
          const SizedBox(height: 10),
          _buildFieldDisplay('Expertise Keywords', _profile.expertiseKeywords.isNotEmpty ? _profile.expertiseKeywords.join(', ') : 'ODL, Learning Analytics, Curriculum'),
          const SizedBox(height: 10),
          _buildFieldDisplay('Highest Qualification', '${_profile.highestQualificationTitle} (${_profile.qualificationAwardingInstitution})'),
          const SizedBox(height: 12),
          const Text('Supervision Track Record (3-Source Provenance)', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: OrbitColors.textSecondary)),
          const SizedBox(height: 6),
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(6),
              border: Border.all(color: OrbitColors.border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('• OUM Supervision Baseline:', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.bold)),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        _profile.isHistoricalCompletionsVerified
                            ? '${_profile.historicalDoctoralCompleted} PhD Completed | ${_profile.activeDoctoralLoad} PhD Ongoing'
                            : '${_profile.historicalDoctoralCompleted} PhD Completed (Legacy template copy · Unverified) | ${_profile.activeDoctoralLoad} PhD Ongoing',
                        textAlign: TextAlign.end,
                        style: const TextStyle(fontSize: 11.5, color: Color(0xFF0F2A4A), fontWeight: FontWeight.w700),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Expanded(
                      child: Text('• OUM Master\'s Supervisions:', style: TextStyle(fontSize: 11.5)),
                    ),
                    Text('${_profile.historicalMasterCompleted} Completed', style: const TextStyle(fontSize: 11.5, color: OrbitColors.textMuted)),
                  ],
                ),
                const SizedBox(height: 4),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Expanded(
                      child: Text('• External Verified Track Record:', style: TextStyle(fontSize: 11.5)),
                    ),
                    Text('${_profile.verifiedExternalDoctoralCompleted} Doctoral Completed', style: const TextStyle(fontSize: 11.5, color: OrbitColors.successText, fontWeight: FontWeight.w700)),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // PILLAR 4: ACADEMIC INTEGRITY & GOVERNANCE
  Widget _buildIntegrityAndEthicsCard() {
    return Container(
      padding: const EdgeInsets.all(OrbitSpacing.md),
      decoration: BoxDecoration(
        color: OrbitColors.surfaceSubdued,
        borderRadius: OrbitSpacing.borderRadiusMd,
        border: Border.all(color: OrbitColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.gavel_outlined, size: 16, color: OrbitColors.blueHorizon),
              const SizedBox(width: 6),
              Text('4. ACADEMIC INTEGRITY & ETHICS', style: OrbitTypography.tableHeader()),
            ],
          ),
          const SizedBox(height: 12),
          _buildFieldDisplay('Conflict of Interest Status', _profile.hasConflictDeclaration ? 'Active Annual Declaration Disclosed & Endorsed' : 'Declaration Pending'),
          const SizedBox(height: 10),
          _buildFieldDisplay('Declaration Notes / Recusal Context', _profile.conflictDeclarationText, maxLines: 3),
          const SizedBox(height: 10),
          _buildFieldDisplay('Institutional Affiliations', _profile.affiliateInstitutions.join(' · ')),
        ],
      ),
    );
  }

  // PILLAR 5: EXTERNAL IDENTITY DOCUMENT CARD
  Widget _buildExternalIdentityCard() {
    final doc = _profile.identityDocument;
    final isMalaysian = _profile.academicCategory == AcademicCategory.externalMalaysian;
    final docType = isMalaysian ? 'Malaysian Identity Card (MyKad)' : 'International Passport';

    return OrbitCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(isMalaysian ? Icons.badge : Icons.travel_explore, color: OrbitColors.blueHorizon, size: 20),
              const SizedBox(width: 8),
              Expanded(
                child: Text('5. EXTERNAL ACADEMIC IDENTITY VERIFICATION (ONE-TIME ONBOARDING)', style: OrbitTypography.sectionTitle()),
              ),
              const SizedBox(width: 8),
              if (doc != null)
                OrbitBadge(
                  label: doc.status.label,
                  variant: doc.status == IdentityVerificationStatus.verified
                      ? OrbitBadgeVariant.success
                      : OrbitBadgeVariant.warning,
                )
              else
                const OrbitBadge(label: 'Upload Required', variant: OrbitBadgeVariant.warning),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            'Under OUM financial compliance, external panel members and assessors must submit a certified copy of their $docType for identity verification and honorarium disbursement clearance.',
            style: OrbitTypography.bodySmall(color: OrbitColors.textMuted),
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xFFF1F5F9),
              borderRadius: BorderRadius.circular(6),
              border: Border.all(color: OrbitColors.border),
            ),
            child: Row(
              children: [
                const Icon(Icons.file_present_rounded, size: 24, color: OrbitColors.blueHorizon),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        doc != null ? '${doc.documentType} (${doc.fileName})' : 'No $docType uploaded yet',
                        style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold),
                      ),
                      Text(
                        doc != null
                            ? 'Submission locked for Admin / Finance Verification'
                            : 'Upload required before first honorarium processing',
                        style: const TextStyle(fontSize: 11.5, color: Color(0xFF64748B)),
                      ),
                    ],
                  ),
                ),
                if (doc == null || !doc.isLocked)
                  ElevatedButton.icon(
                    onPressed: _openEditModal,
                    icon: const Icon(Icons.upload_file, size: 14),
                    label: Text(doc == null ? 'Upload $docType' : 'Update Document'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF091E42),
                      foregroundColor: Colors.white,
                      textStyle: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.bold),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // MASTER CV CARD
  Widget _buildMasterCvCard() {
    return OrbitCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.description_outlined, color: OrbitColors.blueHorizon, size: 20),
              const SizedBox(width: 8),
              Expanded(
                child: Text('MASTER CURRICULUM VITAE (CV) & PUBLICATIONS', style: OrbitTypography.sectionTitle()),
              ),
              const SizedBox(width: 8),
              OrbitBadge(
                label: '${_profile.verifiedPublicationsCount} Verified Publications',
                variant: OrbitBadgeVariant.success,
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            'Master academic Curriculum Vitae and scholarly publications verified by OUMGC. Faculty administrators and PGC examine these credentials during appointment vetting.',
            style: OrbitTypography.bodySmall(color: OrbitColors.textMuted),
          ),
          const SizedBox(height: OrbitSpacing.lg),

          Container(
            padding: const EdgeInsets.all(OrbitSpacing.md),
            decoration: BoxDecoration(
              color: OrbitColors.surfaceSubdued,
              borderRadius: OrbitSpacing.borderRadiusMd,
              border: Border.all(color: OrbitColors.border),
            ),
            child: Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 16,
              runSpacing: 12,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Supervisor CV (PDF format):', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
                    const SizedBox(height: 6),
                    Wrap(
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: 8,
                      runSpacing: 6,
                      children: [
                        ElevatedButton.icon(
                          onPressed: _handleCvUpload,
                          icon: const Icon(Icons.upload_file_outlined, size: 16),
                          label: const Text('Upload / Update CV'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF091E42),
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
                            textStyle: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700),
                          ),
                        ),
                        ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 400),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(Icons.check_circle_rounded, color: OrbitColors.success, size: 16),
                              const SizedBox(width: 4),
                              Flexible(
                                child: Text(
                                  'Attached: ${_profile.supportingCvFileName ?? "Official_OUM_CV_2026.pdf"}',
                                  style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: OrbitColors.success),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ],
                ),

                // Download & Preview Buttons
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(color: OrbitColors.border),
                  ),
                  child: Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      OutlinedButton.icon(
                        onPressed: _openCvPreview,
                        icon: const Icon(Icons.visibility_outlined, size: 16),
                        label: const Text('Preview OUM Academic CV'),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: const Color(0xFF091E42),
                          side: const BorderSide(color: Color(0xFF091E42)),
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
                          textStyle: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700),
                        ),
                      ),
                      ElevatedButton.icon(
                        onPressed: _downloadAcademicCv,
                        icon: const Icon(Icons.download_rounded, size: 16),
                        label: const Text('Download Academic CV'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF0284C7),
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
                          textStyle: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // Publication Cards
          if (_profile.publications.isNotEmpty) ...[
            const SizedBox(height: OrbitSpacing.lg),
            const Text('Verified Scholarly Publications', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.bold, color: Color(0xFF0F2A4A))),
            const SizedBox(height: 8),
            ..._profile.publications.map((pub) {
              return Container(
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(color: OrbitColors.border),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(Icons.article_outlined, size: 18, color: OrbitColors.blueHorizon),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(pub.title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12.5)),
                          const SizedBox(height: 2),
                          Text('${pub.authors} (${pub.publicationYear}) · ${pub.venueName}', style: const TextStyle(fontSize: 11.5, color: OrbitColors.textSecondary)),
                          const SizedBox(height: 4),
                          Row(
                            children: [
                              OrbitBadge(label: pub.indexingSource.label, variant: OrbitBadgeVariant.info),
                              const SizedBox(width: 6),
                              if (pub.quartile != PublicationQuartile.notApplicable)
                                OrbitBadge(label: 'Quartile: ${pub.quartile.label}', variant: OrbitBadgeVariant.success),
                              const SizedBox(width: 6),
                              OrbitBadge(label: pub.verificationStatus.label, variant: pub.isVerified ? OrbitBadgeVariant.success : OrbitBadgeVariant.warning),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              );
            }),
          ],
        ],
      ),
    );
  }

  // PILLAR 6: BANK & PAYMENT INFORMATION
  Widget _buildBankDetailsCard() {
    final isInternal = _profile.academicCategory.isInternal;

    // 1. Informational Card for Regular Internal OUM Academics
    if (isInternal) {
      return Container(
        padding: const EdgeInsets.all(OrbitSpacing.lg),
        decoration: BoxDecoration(
          color: const Color(0xFFF0FDF4), // Light green/neutral
          borderRadius: OrbitSpacing.borderRadiusLg,
          border: Border.all(color: const Color(0xFFBBF7D0)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Row(
              children: [
                Icon(Icons.verified_user_outlined, color: Color(0xFF16A34A), size: 22),
                SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'REMUNERATION STATUS: SALARIED OUM EMPLOYMENT DUTY',
                    style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: Color(0xFF15803D)),
                  ),
                ),
                SizedBox(width: 8),
                OrbitBadge(
                  label: 'Salaried Payroll',
                  variant: OrbitBadgeVariant.success,
                ),
              ],
            ),
            const SizedBox(height: 6),
            const Text(
              'As a regular full-time OUM academic, standard supervision, committee, and examination duties are performed as part of your employment contract with Open University Malaysia and are remunerated through standard monthly payroll. No separate honorarium bank account registration in ORBIT is required.',
              style: TextStyle(fontSize: 12, color: Color(0xFF166534), height: 1.4),
            ),
          ],
        ),
      );
    }

    // 2. Direct Honorarium Bank Account Card (Adjunct, External Malaysian, External International)
    final bank = _profile.paymentAccount;
    final hasPendingRequest = _profile.bankChangeRequests.any((r) => r.status.contains('Pending'));
    final isRegistered = bank != null && bank.accountNumber.isNotEmpty;
    final isUnlockedForUpdate = bank != null && (!bank.isLocked || _profile.bankChangeRequests.any((r) => r.status.contains('Approved') || r.status.contains('Unlocked')));

    return Container(
      padding: const EdgeInsets.all(OrbitSpacing.lg),
      decoration: BoxDecoration(
        color: const Color(0xFFFFFBEB), // Pale Amber
        borderRadius: OrbitSpacing.borderRadiusLg,
        border: Border.all(color: const Color(0xFFFDE68A)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.account_balance_rounded, color: Color(0xFFD97706), size: 22),
              const SizedBox(width: 8),
              const Expanded(
                child: Text(
                  'REGISTERED BANK ACCOUNT & FINANCE REMUNERATION',
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: Color(0xFF92400E)),
                ),
              ),
              const SizedBox(width: 8),
              OrbitBadge(
                label: bank?.status.label ?? 'Not Registered',
                variant: bank?.status == BankVerificationStatus.verified
                    ? OrbitBadgeVariant.success
                    : OrbitBadgeVariant.warning,
              ),
            ],
          ),
          const SizedBox(height: 6),
          const Text(
            'The banking details below are secured under OUM financial codes and are used exclusively for processing direct institutional honorariums and panel evaluation fees.',
            style: TextStyle(fontSize: 11.5, color: Color(0xFFB45309)),
          ),
          const SizedBox(height: 14),

          if (!isRegistered) ...[
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(6),
                border: Border.all(color: const Color(0xFFFDE68A)),
              ),
              child: Row(
                children: [
                  const Icon(Icons.info_outline, color: Color(0xFFD97706), size: 18),
                  const SizedBox(width: 8),
                  const Expanded(
                    child: Text(
                      'No bank account currently registered. Complete your one-time bank registration to enable honorarium payouts.',
                      style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Color(0xFF92400E)),
                    ),
                  ),
                  ElevatedButton.icon(
                    onPressed: _openEditModal,
                    icon: const Icon(Icons.add_card, size: 14),
                    label: const Text('Register Bank Details'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFFD97706),
                      foregroundColor: Colors.white,
                    ),
                  ),
                ],
              ),
            ),
          ] else ...[
            Row(
              children: [
                Expanded(
                  child: _buildBankField('Bank Name', bank.bankName),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Wrap(
                        alignment: WrapAlignment.spaceBetween,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        spacing: 4,
                        runSpacing: 2,
                        children: [
                          const Text('Account Number', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: Color(0xFF92400E))),
                          InkWell(
                            onTap: () => setState(() => _isBankUnmasked = !_isBankUnmasked),
                            child: Text(
                              _isBankUnmasked ? 'Hide' : 'Show',
                              style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.bold, color: Color(0xFFD97706)),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(4),
                          border: Border.all(color: const Color(0xFFFDE68A)),
                        ),
                        child: Text(
                          _isBankUnmasked ? bank.accountNumber : bank.maskedAccountNumber,
                          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: Color(0xFF78350F)),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: _buildBankField('Account Holder', bank.accountHolderName),
                ),
              ],
            ),
            if (bank.isOverseas) ...[
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(child: _buildBankField('Bank Country', bank.bankCountry ?? 'Overseas')),
                  const SizedBox(width: 16),
                  Expanded(child: _buildBankField('SWIFT / BIC Code', bank.swiftCode ?? '-')),
                ],
              ),
            ],
            const SizedBox(height: 12),

            // Discreet "Ask Admin" Link & Governed Action Row
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 8,
              runSpacing: 8,
              children: [
                if (bank.isLocked && !isUnlockedForUpdate)
                  InkWell(
                    onTap: _openBankChangeRequestModal,
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.help_outline, size: 14, color: Color(0xFF92400E)),
                        SizedBox(width: 4),
                        Flexible(
                          child: Text(
                            'Need to update your registered payment details? Ask Admin',
                            style: TextStyle(
                              fontSize: 11.5,
                              color: Color(0xFF92400E),
                              fontWeight: FontWeight.w600,
                              decoration: TextDecoration.underline,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                TextButton.icon(
                  onPressed: () => setState(() => _showAuditTrail = !_showAuditTrail),
                  icon: Icon(_showAuditTrail ? Icons.expand_less : Icons.expand_more, size: 16, color: const Color(0xFF92400E)),
                  label: Text(
                    _showAuditTrail ? 'Hide Governance Audit Trail' : 'View Governance Audit Trail (${_profile.auditTrail.length})',
                    style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.bold, color: Color(0xFF92400E)),
                  ),
                ),
              ],
            ),

            if (isUnlockedForUpdate) ...[
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xFFF0FDF4),
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(color: const Color(0xFFBBF7D0)),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.lock_open_rounded, color: Color(0xFF16A34A), size: 20),
                    const SizedBox(width: 10),
                    const Expanded(
                      child: Text(
                        'Admin Authorisation Granted: Bank details unlocked for one-time update.',
                        style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Color(0xFF166534)),
                      ),
                    ),
                    ElevatedButton.icon(
                      onPressed: _openReplacementBankModal,
                      icon: const Icon(Icons.edit, size: 14),
                      label: const Text('Enter Replacement Details'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF16A34A),
                        foregroundColor: Colors.white,
                      ),
                    ),
                  ],
                ),
              ),
            ],

            if (hasPendingRequest && !isUnlockedForUpdate) ...[
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: OrbitColors.infoLight,
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(color: OrbitColors.infoBorder),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.pending_actions, size: 18, color: OrbitColors.blueHorizon),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Change Request Submitted (${_profile.bankChangeRequests.last.requestId}): Reason — "${_profile.bankChangeRequests.last.reason}". Awaiting Admin authorisation.',
                        style: const TextStyle(fontSize: 11.5, color: OrbitColors.textPrimary, fontWeight: FontWeight.w600),
                      ),
                    ),
                    const SizedBox(width: 8),
                    const OrbitBadge(label: 'Pending Admin Review', variant: OrbitBadgeVariant.warning),
                    const SizedBox(width: 8),
                    OutlinedButton(
                      onPressed: () => _handleAdminAuthoriseBankUnlock(_profile.bankChangeRequests.last),
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        textStyle: const TextStyle(fontSize: 11),
                      ),
                      child: const Text('Admin: Authorise'),
                    ),
                  ],
                ),
              ),
            ],

            if (_showAuditTrail) ...[
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(color: const Color(0xFFFDE68A)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('IMMUTABLE AUDIT HISTORY', style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w800, color: Color(0xFF92400E))),
                    const SizedBox(height: 6),
                    for (final ev in _profile.auditTrail) ...[
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 4),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '${ev.timestamp.year}-${ev.timestamp.month.toString().padLeft(2, '0')}-${ev.timestamp.day.toString().padLeft(2, '0')} ${ev.timestamp.hour.toString().padLeft(2, '0')}:${ev.timestamp.minute.toString().padLeft(2, '0')}',
                              style: const TextStyle(fontSize: 10.5, color: Color(0xFF64748B), fontWeight: FontWeight.bold),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                '${ev.action} [${ev.actor}] · ${ev.referenceOrStatus}',
                                style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const Divider(height: 8),
                    ],
                  ],
                ),
              ),
            ],
          ],
        ],
      ),
    );
  }

  Widget _buildFieldDisplay(String label, String value, {bool isReadOnly = false, int maxLines = 1}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: OrbitColors.textSecondary),
        ),
        const SizedBox(height: 4),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          decoration: BoxDecoration(
            color: isReadOnly ? const Color(0xFFF1F5F9) : Colors.white,
            borderRadius: BorderRadius.circular(4),
            border: Border.all(color: OrbitColors.border),
          ),
          child: Text(
            value,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: isReadOnly ? OrbitColors.textMuted : OrbitColors.textPrimary,
            ),
            maxLines: maxLines,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }

  Widget _buildBankField(String label, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: Color(0xFF92400E))),
        const SizedBox(height: 4),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(4),
            border: Border.all(color: const Color(0xFFFDE68A)),
          ),
          child: Text(
            value,
            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: Color(0xFF78350F)),
          ),
        ),
      ],
    );
  }
}
