import 'package:flutter/material.dart';
import '../../../config/institution_config.dart';
import '../../../design_system/orbit_colors.dart';
import '../../../design_system/orbit_spacing.dart';
import '../../../design_system/orbit_typography.dart';
import '../../../shared/widgets/orbit_badge.dart';
import '../../../shared/widgets/orbit_card.dart';
import '../../../shared/services/notifications/orbit_notification_service.dart';
import '../../../shared/widgets/orbit_notification_panel.dart';
import '../../../shared/widgets/orbit_window_modal.dart';
import '../models/academic_profile_models.dart';
import 'widgets/academic_workspace_header.dart';

/// OUMGC / Manager Academic Profile Verification Workspace.
///
/// Restricted to Prototype Manager and authorised OUMGC Verification Officers.
/// Governs review, comparison, Approve & Publish, and Return for Correction
/// of submitted academic profiles for Candidate Supervisor Discovery.
class AcademicProfileVerificationView extends StatefulWidget {
  const AcademicProfileVerificationView({
    super.key,
    this.viewModel,
    this.onNavigateToRoute,
  });

  final dynamic viewModel;
  final ValueChanged<String>? onNavigateToRoute;

  @override
  State<AcademicProfileVerificationView> createState() =>
      _AcademicProfileVerificationViewState();
}

class _AcademicProfileVerificationViewState
    extends State<AcademicProfileVerificationView> {
  String _activeTab = 'pending'; // 'pending', 'all', 'returned', 'verified'
  final TextEditingController _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _refresh() {
    setState(() {});
  }

  String _formatDate(DateTime dt) {
    return '${dt.day.toString().padLeft(2, '0')}/${dt.month.toString().padLeft(2, '0')}/${dt.year}';
  }

  @override
  Widget build(BuildContext context) {
    final activeProfile = InstitutionConfig.activeProfile;

    // Strict role check: managers and authorised verification officers only
    if (!activeProfile.canVerifyAcademicProfiles) {
      return Scaffold(
        backgroundColor: OrbitColors.surfaceSubdued,
        body: Center(
          child: OrbitCard(
            child: Padding(
              padding: const EdgeInsets.all(OrbitSpacing.xl),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.gpp_bad_rounded,
                      size: 48, color: OrbitColors.error),
                  const SizedBox(height: OrbitSpacing.md),
                  Text('Access Restricted',
                      style: OrbitTypography.sectionTitle()),
                  const SizedBox(height: OrbitSpacing.sm),
                  Text(
                    'Academic Profile Verification is restricted to OUMGC Managers and Verification Officers.\n'
                    'Your active role (${activeProfile.roleTitle}) is not authorised to view this section.',
                    textAlign: TextAlign.center,
                    style: OrbitTypography.bodySmall(
                        color: OrbitColors.textMuted),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    final allProfiles = AcademicProfileRepository.getAllProfiles();
    final pendingProfiles = AcademicProfileRepository.getPendingSubmissions();
    final returnedProfiles = allProfiles
        .where((p) =>
            p.verificationStatus == ProfileVerificationStatus.returned)
        .toList();
    final verifiedProfiles = allProfiles
        .where((p) =>
            p.verificationStatus == ProfileVerificationStatus.verified)
        .toList();

    List<SupervisorAcademicProfile> displayedList;
    switch (_activeTab) {
      case 'pending':
        displayedList = pendingProfiles;
        break;
      case 'returned':
        displayedList = returnedProfiles;
        break;
      case 'verified':
        displayedList = verifiedProfiles;
        break;
      case 'all':
      default:
        displayedList = allProfiles;
        break;
    }

    final query = _searchController.text.trim().toLowerCase();
    if (query.isNotEmpty) {
      displayedList = displayedList.where((p) {
        return p.fullName.toLowerCase().contains(query) ||
            p.displayNameWithTitle.toLowerCase().contains(query) ||
            p.academicId.toLowerCase().contains(query) ||
            p.department.toLowerCase().contains(query) ||
            p.faculty.toLowerCase().contains(query) ||
            p.academicRank.toLowerCase().contains(query);
      }).toList();
    }

    return Scaffold(
      backgroundColor: OrbitColors.surfaceSubdued,
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(OrbitSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // 1. Header with Verification Metrics
            AcademicWorkspaceHeader(
              title: 'Academic Profile Verification',
              subtitle:
                  'Review submitted academic CV profiles, credentials, affiliations, and photos before publication to Candidate Supervisor Discovery.',
              portalModeBadge:
                  '${activeProfile.displayName} (${activeProfile.roleTitle})',
              unreadNotificationsCount: OrbitNotificationService.instance
                  .getUnreadCount(activeProfile.id),
              onNotificationsPressed: () {
                OrbitNotificationPanel.show(
                  context,
                  activeProfile: activeProfile,
                  onNavigateToRoute: widget.onNavigateToRoute,
                );
              },
              onProfilePressed: () {},
              statusMetrics: [
                HeaderMetricItem(
                  label: 'Pending Verification',
                  value: '${pendingProfiles.length} Profiles',
                  valueColor: pendingProfiles.isNotEmpty
                      ? const Color(0xFFF59E0B)
                      : const Color(0xFF00C7B5),
                  dotColor: pendingProfiles.isNotEmpty
                      ? const Color(0xFFF59E0B)
                      : const Color(0xFF00C7B5),
                ),
                HeaderMetricItem(
                  label: 'Verified & Public',
                  value: '${verifiedProfiles.length} Profiles',
                  valueColor: const Color(0xFF00C7B5),
                  dotColor: const Color(0xFF00C7B5),
                ),
                HeaderMetricItem(
                  label: 'Returned for Correction',
                  value: '${returnedProfiles.length} Profiles',
                  valueColor: returnedProfiles.isNotEmpty
                      ? const Color(0xFFEF4444)
                      : const Color(0xFF94A3B8),
                  dotColor: returnedProfiles.isNotEmpty
                      ? const Color(0xFFEF4444)
                      : const Color(0xFF94A3B8),
                ),
                const HeaderMetricItem(
                  label: 'Governing Authority',
                  value: 'OUMGC / MJPAU',
                  valueColor: Color(0xFF38BDF8),
                ),
              ],
            ),

            const SizedBox(height: OrbitSpacing.xl),

            // 2. Control & Search Bar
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
                      // Filter Tabs
                      Wrap(
                        spacing: 8,
                        runSpacing: 4,
                        children: [
                          _buildTabButton(
                            id: 'pending',
                            label: 'Pending Verification (${pendingProfiles.length})',
                            isSelected: _activeTab == 'pending',
                            badgeColor: pendingProfiles.isNotEmpty
                                ? const Color(0xFFF59E0B)
                                : null,
                          ),
                          _buildTabButton(
                            id: 'verified',
                            label: 'Verified & Public (${verifiedProfiles.length})',
                            isSelected: _activeTab == 'verified',
                          ),
                          _buildTabButton(
                            id: 'returned',
                            label: 'Returned (${returnedProfiles.length})',
                            isSelected: _activeTab == 'returned',
                          ),
                          _buildTabButton(
                            id: 'all',
                            label: 'All Profiles (${allProfiles.length})',
                            isSelected: _activeTab == 'all',
                          ),
                        ],
                      ),

                      // Search field
                      SizedBox(
                        width: 260,
                        child: TextField(
                          controller: _searchController,
                          onChanged: (_) => setState(() {}),
                          decoration: InputDecoration(
                            hintText: 'Search academic or ID...',
                            prefixIcon: const Icon(Icons.search_rounded,
                                size: 18, color: OrbitColors.blueHorizon),
                            suffixIcon: _searchController.text.isNotEmpty
                                ? IconButton(
                                    icon: const Icon(Icons.clear_rounded,
                                        size: 16),
                                    onPressed: () => setState(
                                        () => _searchController.clear()),
                                  )
                                : null,
                            isDense: true,
                            border: const OutlineInputBorder(),
                            contentPadding: const EdgeInsets.symmetric(
                                horizontal: 10, vertical: 8),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            const SizedBox(height: OrbitSpacing.lg),

            // 3. Profiles List
            if (displayedList.isEmpty) ...[
              OrbitCard(
                child: Padding(
                  padding: const EdgeInsets.all(OrbitSpacing.xxl),
                  child: Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.assignment_turned_in_outlined,
                            size: 40, color: OrbitColors.textMuted),
                        const SizedBox(height: OrbitSpacing.md),
                        Text(
                          _activeTab == 'pending'
                              ? 'No Profiles Pending Verification'
                              : 'No Matching Profiles Found',
                          style: OrbitTypography.sectionTitle(),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          _activeTab == 'pending'
                              ? 'All submitted academic profiles have been reviewed and processed.'
                              : 'Try adjusting your search criteria.',
                          style: OrbitTypography.bodySmall(
                              color: OrbitColors.textMuted),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ] else ...[
              ListView.separated(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: displayedList.length,
                separatorBuilder: (_, _) =>
                    const SizedBox(height: OrbitSpacing.md),
                itemBuilder: (context, index) {
                  final profile = displayedList[index];
                  return _buildProfileCard(profile);
                },
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildTabButton({
    required String id,
    required String label,
    required bool isSelected,
    Color? badgeColor,
  }) {
    return ElevatedButton(
      onPressed: () => setState(() => _activeTab = id),
      style: ElevatedButton.styleFrom(
        backgroundColor: isSelected ? const Color(0xFF0F2A4A) : Colors.white,
        foregroundColor:
            isSelected ? Colors.white : const Color(0xFF0F2A4A),
        elevation: isSelected ? 1 : 0,
        side: BorderSide(
          color: isSelected
              ? const Color(0xFF0F2A4A)
              : const Color(0xFFCBD5E1),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        textStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
      ),
      child: Text(label),
    );
  }

  Widget _buildProfileCard(SupervisorAcademicProfile profile) {
    final hasBytes = profile.avatarBytes != null;
    final hasUrl =
        profile.avatarUrl != null && profile.avatarUrl!.isNotEmpty;
    final isPending =
        profile.verificationStatus == ProfileVerificationStatus.submitted;

    return OrbitCard(
      child: Padding(
        padding: const EdgeInsets.all(OrbitSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Avatar / Photo Preview
                CircleAvatar(
                  radius: 28,
                  backgroundColor: const Color(0xFF0F2A4A),
                  backgroundImage: hasBytes
                      ? MemoryImage(profile.avatarBytes!)
                      : (hasUrl
                          ? NetworkImage(profile.avatarUrl!) as ImageProvider
                          : null),
                  child: (!hasBytes && !hasUrl)
                      ? Text(
                          profile.fullName.isNotEmpty
                              ? profile.fullName
                                  .split(' ')
                                  .map((s) => s.isNotEmpty ? s[0] : '')
                                  .take(2)
                                  .join()
                              : 'HI',
                          style: const TextStyle(
                              color: Colors.white,
                              fontSize: 16,
                              fontWeight: FontWeight.bold),
                        )
                      : null,
                ),
                const SizedBox(width: OrbitSpacing.md),

                // Core Details
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Wrap(
                        crossAxisAlignment: WrapCrossAlignment.center,
                        spacing: 8,
                        runSpacing: 4,
                        children: [
                          Text(
                            profile.displayNameWithTitle,
                            style: OrbitTypography.sectionTitle().copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          OrbitBadge(
                            label: profile.verificationStatus.label,
                            variant: profile.verificationStatus ==
                                    ProfileVerificationStatus.verified
                                ? OrbitBadgeVariant.success
                                : (profile.verificationStatus ==
                                        ProfileVerificationStatus.submitted
                                    ? OrbitBadgeVariant.warning
                                    : (profile.verificationStatus ==
                                            ProfileVerificationStatus.returned
                                        ? OrbitBadgeVariant.critical
                                        : OrbitBadgeVariant.neutral)),
                          ),
                          OrbitBadge(
                            label: 'Version: ${profile.profileVersion}',
                            variant: OrbitBadgeVariant.info,
                          ),
                          OrbitBadge(
                            label: profile.academicCategory.label,
                            variant: profile.academicCategory.isInternal
                                ? OrbitBadgeVariant.secondary
                                : OrbitBadgeVariant.info,
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Wrap(
                        spacing: 12,
                        runSpacing: 4,
                        children: [
                          Text(
                            'Canonical ID: ${profile.academicId}',
                            style: const TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.bold,
                                color: OrbitColors.blueHorizon),
                          ),
                          Text(
                            'Rank: ${profile.academicRank}',
                            style: OrbitTypography.bodySmall(
                                color: OrbitColors.textSecondary),
                          ),
                          Text(
                            'Faculty: ${profile.authenticPrimaryFaculty}',
                            style: OrbitTypography.bodySmall(
                                color: OrbitColors.textMuted),
                          ),
                          if (profile.submittedAt != null)
                            Text(
                              'Submitted: ${_formatDate(profile.submittedAt!)}',
                              style: OrbitTypography.bodySmall(
                                  color: const Color(0xFFD97706)),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),

                const SizedBox(width: OrbitSpacing.md),

                // Review Dossier Action Button
                ElevatedButton.icon(
                  key: Key('review_dossier_${profile.academicId}'),
                  onPressed: () => _openDossierModal(profile),
                  icon: const Icon(Icons.folder_shared_outlined, size: 16),
                  label: Text(isPending ? 'REVIEW DOSSIER' : 'VIEW DOSSIER'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: isPending
                        ? const Color(0xFF0F2A4A)
                        : const Color(0xFF334155),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(
                        horizontal: 14, vertical: 10),
                    textStyle: const TextStyle(
                        fontSize: 12, fontWeight: FontWeight.bold),
                  ),
                ),
              ],
            ),

            const Divider(height: OrbitSpacing.lg),

            // Key Highlights: About Me, Qualifications, Affiliations
            Wrap(
              spacing: 24,
              runSpacing: 8,
              children: [
                if (profile.aboutMe != null &&
                    profile.aboutMe!.trim().isNotEmpty) ...[
                  SizedBox(
                    width: 380,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('ABOUT ME / SUMMARY',
                            style: OrbitTypography.tableHeader()),
                        const SizedBox(height: 2),
                        Text(
                          profile.aboutMe!,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                              fontSize: 12,
                              height: 1.35,
                              color: OrbitColors.textSecondary),
                        ),
                      ],
                    ),
                  ),
                ],
                SizedBox(
                  width: 320,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('QUALIFICATIONS',
                          style: OrbitTypography.tableHeader()),
                      const SizedBox(height: 2),
                      Text(
                        'PhD: ${profile.phdQualification?.summary ?? 'Not recorded'}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            fontSize: 11.5, color: OrbitColors.textPrimary),
                      ),
                      Text(
                        'Master: ${profile.masterQualification?.summary ?? 'Not recorded'}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            fontSize: 11.5, color: OrbitColors.textMuted),
                      ),
                    ],
                  ),
                ),
                if (profile.effectiveAffiliateInstitutions.isNotEmpty) ...[
                  SizedBox(
                    width: 280,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('AFFILIATE INSTITUTIONS',
                            style: OrbitTypography.tableHeader()),
                        const SizedBox(height: 2),
                        Text(
                          profile.effectiveAffiliateInstitutions
                              .map((a) => a.institutionName)
                              .join(', '),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                              fontSize: 11.5, color: OrbitColors.textSecondary),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }

  void _openDossierModal(SupervisorAcademicProfile profile) {
    showDialog(
      context: context,
      barrierDismissible: true,
      builder: (dialogCtx) {
        return _VerificationDossierModal(
          submittedProfile: profile,
          previousVerifiedProfile:
              AcademicProfileRepository.getPreviousVerifiedProfile(profile.id),
          onApproved: () {
            _refresh();
          },
          onReturned: () {
            _refresh();
          },
        );
      },
    );
  }
}

/// Verification Dossier Modal allowing Review, Comparison, Approve & Publish, and Return for Correction
class _VerificationDossierModal extends StatefulWidget {
  const _VerificationDossierModal({
    required this.submittedProfile,
    required this.previousVerifiedProfile,
    required this.onApproved,
    required this.onReturned,
  });

  final SupervisorAcademicProfile submittedProfile;
  final SupervisorAcademicProfile? previousVerifiedProfile;
  final VoidCallback onApproved;
  final VoidCallback onReturned;

  @override
  State<_VerificationDossierModal> createState() =>
      _VerificationDossierModalState();
}

class _VerificationDossierModalState extends State<_VerificationDossierModal>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final TextEditingController _remarksController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    _remarksController.dispose();
    super.dispose();
  }

  String _formatDate(DateTime dt) {
    return '${dt.day.toString().padLeft(2, '0')}/${dt.month.toString().padLeft(2, '0')}/${dt.year}';
  }

  void _handleApproveAndPublish() {
    final activeAdmin = InstitutionConfig.activeProfile;
    AcademicProfileRepository.approveAndPublish(
      id: widget.submittedProfile.id,
      reviewerName: activeAdmin.displayName,
      remarks: _remarksController.text.trim().isNotEmpty
          ? _remarksController.text.trim()
          : null,
    );

    widget.onApproved();
    Navigator.of(context).pop();

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: OrbitColors.success,
        content: Text(
          'Academic Profile for ${widget.submittedProfile.displayNameWithTitle} approved and published to Candidate Supervisor Discovery.',
        ),
      ),
    );
  }

  void _handleReturnForCorrection() {
    showDialog(
      context: context,
      builder: (promptCtx) {
        final reasonController = TextEditingController();
        String? errorMessage;
        return StatefulBuilder(
          builder: (ctx, setPromptState) {
            return AlertDialog(
              title: const Row(
                children: [
                  Icon(Icons.assignment_return_rounded,
                      color: Color(0xFFEF4444)),
                  SizedBox(width: 8),
                  Text('Return Profile for Correction'),
                ],
              ),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Specify the correction reason for ${widget.submittedProfile.displayNameWithTitle}. '
                    'This notification note will be sent directly to the academic.',
                    style: OrbitTypography.bodySmall(
                        color: OrbitColors.textSecondary),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    key: const Key('return_correction_reason_input'),
                    controller: reasonController,
                    maxLines: 3,
                    decoration: InputDecoration(
                      hintText:
                          'E.g. Please clarify awarding institution for PhD, or re-upload accredited photo...',
                      border: const OutlineInputBorder(),
                      errorText: errorMessage,
                    ),
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(promptCtx).pop(),
                  child: const Text('Cancel'),
                ),
                ElevatedButton(
                  key: const Key('confirm_return_correction_btn'),
                  onPressed: () {
                    final reason = reasonController.text.trim();
                    if (reason.isEmpty) {
                      setPromptState(() {
                        errorMessage = 'Please provide a correction reason.';
                      });
                      return;
                    }
                    Navigator.of(promptCtx).pop();

                    final activeAdmin = InstitutionConfig.activeProfile;
                    AcademicProfileRepository.returnForCorrection(
                      id: widget.submittedProfile.id,
                      reviewerName: activeAdmin.displayName,
                      reason: reason,
                    );

                    widget.onReturned();
                    Navigator.of(context).pop();

                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        backgroundColor: OrbitColors.error,
                        content: Text(
                          'Profile for ${widget.submittedProfile.displayNameWithTitle} returned for correction.',
                        ),
                      ),
                    );
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFFDC2626),
                    foregroundColor: Colors.white,
                  ),
                  child: const Text('Confirm Return'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final sub = widget.submittedProfile;
    final prev = widget.previousVerifiedProfile;
    final isPending =
        sub.verificationStatus == ProfileVerificationStatus.submitted;

    return OrbitWindowModal(
      title: 'ACADEMIC PROFILE VERIFICATION DOSSIER',
      subtitle:
          '${sub.displayNameWithTitle} (${sub.academicRank}) · Canonical ID: ${sub.academicId}',
      versionBadge: 'Version ${sub.profileVersion}',
      statusBadge: sub.verificationStatus.label,
      statusBadgeVariant:
          sub.verificationStatus == ProfileVerificationStatus.verified
              ? OrbitBadgeVariant.success
              : (sub.verificationStatus == ProfileVerificationStatus.submitted
                  ? OrbitBadgeVariant.warning
                  : OrbitBadgeVariant.critical),
      normalMaxWidth: 1060,
      normalMaxHeight: 880,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Navigation Tabs
          TabBar(
            controller: _tabController,
            labelColor: OrbitColors.blueHorizon,
            unselectedLabelColor: OrbitColors.textMuted,
            indicatorColor: OrbitColors.blueHorizon,
            tabs: const [
              Tab(
                icon: Icon(Icons.description_outlined, size: 18),
                text: 'Review Submitted Profile',
              ),
              Tab(
                icon: Icon(Icons.compare_arrows_rounded, size: 18),
                text: 'Compare with Previous Verified Version',
              ),
            ],
          ),

          const SizedBox(height: OrbitSpacing.md),

          // Tab Content
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: [
                _buildSubmittedDossierTab(sub),
                _buildComparisonTab(sub, prev),
              ],
            ),
          ),
        ],
      ),
      footer: Container(
        padding: const EdgeInsets.symmetric(
            horizontal: OrbitSpacing.lg, vertical: OrbitSpacing.md),
        decoration: const BoxDecoration(
          color: OrbitColors.surfaceSubdued,
          border: Border(top: BorderSide(color: OrbitColors.border)),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            // Governance note
            Expanded(
              child: Text(
                'OUMGC verification certifies snapshot for Candidate Supervisor Discovery.',
                style: OrbitTypography.bodySmall(color: OrbitColors.textMuted),
              ),
            ),
            const SizedBox(width: OrbitSpacing.md),
            Wrap(
              spacing: 10,
              children: [
                OutlinedButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: const Text('Close'),
                ),
                if (isPending) ...[
                  OutlinedButton.icon(
                    key: const Key('return_for_correction_btn'),
                    onPressed: _handleReturnForCorrection,
                    icon: const Icon(Icons.assignment_return_rounded,
                        size: 16, color: Color(0xFFDC2626)),
                    label: const Text('Return for Correction'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: const Color(0xFFDC2626),
                      side: const BorderSide(color: Color(0xFFDC2626)),
                    ),
                  ),
                  ElevatedButton.icon(
                    key: const Key('approve_and_publish_btn'),
                    onPressed: _handleApproveAndPublish,
                    icon: const Icon(Icons.check_circle_rounded, size: 16),
                    label: const Text('Approve & Publish'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF16A34A),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 10),
                      textStyle: const TextStyle(
                          fontSize: 12.5, fontWeight: FontWeight.bold),
                    ),
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSubmittedDossierTab(SupervisorAcademicProfile sub) {
    final hasBytes = sub.avatarBytes != null;
    final hasUrl = sub.avatarUrl != null && sub.avatarUrl!.isNotEmpty;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(OrbitSpacing.sm),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 1. Identity & Photo Box
          Container(
            padding: const EdgeInsets.all(OrbitSpacing.md),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: OrbitSpacing.borderRadiusMd,
              border: Border.all(color: OrbitColors.border),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                CircleAvatar(
                  radius: 36,
                  backgroundColor: const Color(0xFF0F2A4A),
                  backgroundImage: hasBytes
                      ? MemoryImage(sub.avatarBytes!)
                      : (hasUrl
                          ? NetworkImage(sub.avatarUrl!) as ImageProvider
                          : null),
                  child: (!hasBytes && !hasUrl)
                      ? Text(
                          sub.fullName.isNotEmpty
                              ? sub.fullName
                                  .split(' ')
                                  .map((s) => s.isNotEmpty ? s[0] : '')
                                  .take(2)
                                  .join()
                              : 'HI',
                          style: const TextStyle(
                              color: Colors.white,
                              fontSize: 20,
                              fontWeight: FontWeight.bold),
                        )
                      : null,
                ),
                const SizedBox(width: OrbitSpacing.lg),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Wrap(
                        crossAxisAlignment: WrapCrossAlignment.center,
                        spacing: 8,
                        children: [
                          Text(
                            sub.displayNameWithTitle,
                            style: OrbitTypography.sectionTitle().copyWith(
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                            ),
                          ),
                          OrbitBadge(
                            label: sub.academicCategory.label,
                            variant: sub.academicCategory.isInternal
                                ? OrbitBadgeVariant.secondary
                                : OrbitBadgeVariant.info,
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Canonical Academic ID: ${sub.academicId}',
                        style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 12,
                            color: OrbitColors.blueHorizon),
                      ),
                      Text(
                        '${sub.currentPosition} · ${sub.department}',
                        style: OrbitTypography.bodySmall(
                            color: OrbitColors.textSecondary),
                      ),
                      Text(
                        'Faculty: ${sub.authenticPrimaryFaculty}',
                        style: OrbitTypography.bodySmall(
                            color: OrbitColors.textMuted),
                      ),
                      Text(
                        'Institutional Email: ${sub.institutionalEmail}',
                        style: OrbitTypography.bodySmall(
                            color: OrbitColors.textMuted),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: OrbitSpacing.md),

          // 2. About Me / Professional Profile
          _buildDossierCard(
            title: 'ABOUT ME / PROFESSIONAL PROFILE',
            icon: Icons.person_pin_outlined,
            content: Text(
              sub.aboutMe != null && sub.aboutMe!.trim().isNotEmpty
                  ? sub.aboutMe!
                  : 'No About Me content recorded in this submission.',
              style: const TextStyle(
                  fontSize: 13, height: 1.45, color: OrbitColors.textPrimary),
            ),
          ),

          const SizedBox(height: OrbitSpacing.md),

          // 3. Qualifications
          _buildDossierCard(
            title: 'ACADEMIC QUALIFICATIONS',
            icon: Icons.workspace_premium_outlined,
            content: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildQualificationRow(
                  level: 'Doctoral (PhD)',
                  summary: sub.phdQualification?.summary ?? 'None declared',
                  institution: sub.phdQualification?.awardingInstitution,
                  year: sub.phdQualification?.graduationYear,
                ),
                const SizedBox(height: 8),
                _buildQualificationRow(
                  level: 'Master’s Degree',
                  summary: sub.masterQualification?.summary ?? 'None declared',
                  institution: sub.masterQualification?.awardingInstitution,
                  year: sub.masterQualification?.graduationYear,
                ),
              ],
            ),
          ),

          const SizedBox(height: OrbitSpacing.md),

          // 4. Affiliate Institutions
          _buildDossierCard(
            title: 'AFFILIATE INSTITUTIONS',
            icon: Icons.business_outlined,
            content: sub.effectiveAffiliateInstitutions.isEmpty
                ? const Text('None declared',
                    style: TextStyle(
                        fontSize: 12, fontStyle: FontStyle.italic))
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: sub.effectiveAffiliateInstitutions.map((a) {
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 4),
                        child: Text(
                          '• ${a.summary}',
                          style: const TextStyle(
                              fontSize: 12.5,
                              color: OrbitColors.textPrimary),
                        ),
                      );
                    }).toList(),
                  ),
          ),

          const SizedBox(height: OrbitSpacing.md),

          // 5. Audit Trail & Verification History
          _buildDossierCard(
            title: 'VERIFICATION AUDIT HISTORY',
            icon: Icons.history_rounded,
            content: sub.auditTrail.isEmpty
                ? const Text('No prior verification audit events recorded.',
                    style: TextStyle(
                        fontSize: 12, fontStyle: FontStyle.italic))
                : Column(
                    children: sub.auditTrail.reversed.map((event) {
                      return Container(
                        margin: const EdgeInsets.only(bottom: 6),
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF8FAFC),
                          borderRadius: BorderRadius.circular(4),
                          border: Border.all(
                              color: const Color(0xFFE2E8F0)),
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              _formatDate(event.timestamp),
                              style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 11,
                                  color: OrbitColors.blueHorizon),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    '${event.action} (${event.referenceOrStatus})',
                                    style: const TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.bold),
                                  ),
                                  Text(
                                    'Actor: ${event.actor}',
                                    style: OrbitTypography.bodySmall(
                                        color: OrbitColors.textMuted),
                                  ),
                                  if (event.reason != null &&
                                      event.reason!.isNotEmpty)
                                    Text(
                                      'Notes: ${event.reason}',
                                      style: const TextStyle(
                                          fontSize: 11.5,
                                          fontStyle: FontStyle.italic,
                                          color: Color(0xFF475569)),
                                    ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      );
                    }).toList(),
                  ),
          ),

          const SizedBox(height: OrbitSpacing.md),

          // 6. Privacy Suppression Safeguard Banner
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xFFEFF6FF),
              borderRadius: BorderRadius.circular(6),
              border: Border.all(color: const Color(0xFFBFDBFE)),
            ),
            child: const Row(
              children: [
                Icon(Icons.privacy_tip_outlined,
                    size: 20, color: Color(0xFF1D4ED8)),
                SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Candidate Privacy Protection Active: IC/Passport number, personal phone, alternate email, '
                    'emergency contact details, and banking information are strictly suppressed and will not appear in Candidate Discovery.',
                    style: TextStyle(
                        fontSize: 11.5,
                        color: Color(0xFF1E40AF),
                        height: 1.35),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildComparisonTab(
    SupervisorAcademicProfile submitted,
    SupervisorAcademicProfile? previous,
  ) {
    if (previous == null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(OrbitSpacing.xl),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.info_outline_rounded,
                  size: 40, color: OrbitColors.blueHorizon),
              const SizedBox(height: 8),
              Text('Initial Profile Submission',
                  style: OrbitTypography.sectionTitle()),
              const SizedBox(height: 4),
              Text(
                'No previous verified profile snapshot exists for this academic. This submission establishes the baseline verified version.',
                textAlign: TextAlign.center,
                style: OrbitTypography.bodySmall(color: OrbitColors.textMuted),
              ),
            ],
          ),
        ),
      );
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.all(OrbitSpacing.sm),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Guidance
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: const Color(0xFFF8FAFC),
              borderRadius: BorderRadius.circular(6),
              border: Border.all(color: OrbitColors.border),
            ),
            child: Row(
              children: [
                const Icon(Icons.compare_arrows_rounded,
                    size: 18, color: OrbitColors.blueHorizon),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Comparing Submitted Version (${submitted.profileVersion}) against Currently Published Verified Snapshot (${previous.profileVersion}).',
                    style: OrbitTypography.bodySmall(
                        color: OrbitColors.textSecondary),
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: OrbitSpacing.md),

          // Side-by-side comparison items
          _buildComparisonRow(
            fieldTitle: 'PROFILE PHOTO',
            submittedWidget: _buildPhotoPreview(submitted),
            previousWidget: _buildPhotoPreview(previous),
          ),

          const SizedBox(height: OrbitSpacing.md),

          _buildComparisonRow(
            fieldTitle: 'ABOUT ME / PROFESSIONAL PROFILE',
            submittedWidget: Text(
              submitted.aboutMe ?? 'None',
              style: const TextStyle(
                  fontSize: 12, height: 1.4, color: OrbitColors.textPrimary),
            ),
            previousWidget: Text(
              previous.aboutMe ?? 'None',
              style: const TextStyle(
                  fontSize: 12, height: 1.4, color: OrbitColors.textMuted),
            ),
          ),

          const SizedBox(height: OrbitSpacing.md),

          _buildComparisonRow(
            fieldTitle: 'DOCTORAL QUALIFICATION',
            submittedWidget: Text(
              submitted.phdQualification?.summary ?? 'None declared',
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
            ),
            previousWidget: Text(
              previous.phdQualification?.summary ?? 'None declared',
              style: const TextStyle(fontSize: 12, color: OrbitColors.textMuted),
            ),
          ),

          const SizedBox(height: OrbitSpacing.md),

          _buildComparisonRow(
            fieldTitle: 'MASTER’S QUALIFICATION',
            submittedWidget: Text(
              submitted.masterQualification?.summary ?? 'None declared',
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
            ),
            previousWidget: Text(
              previous.masterQualification?.summary ?? 'None declared',
              style: const TextStyle(fontSize: 12, color: OrbitColors.textMuted),
            ),
          ),

          const SizedBox(height: OrbitSpacing.md),

          _buildComparisonRow(
            fieldTitle: 'AFFILIATE INSTITUTIONS',
            submittedWidget: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: submitted.effectiveAffiliateInstitutions
                  .map((a) => Text('• ${a.summary}',
                      style: const TextStyle(fontSize: 12)))
                  .toList(),
            ),
            previousWidget: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: previous.effectiveAffiliateInstitutions
                  .map((a) => Text('• ${a.summary}',
                      style: const TextStyle(
                          fontSize: 12, color: OrbitColors.textMuted)))
                  .toList(),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPhotoPreview(SupervisorAcademicProfile p) {
    final hasBytes = p.avatarBytes != null;
    final hasUrl = p.avatarUrl != null && p.avatarUrl!.isNotEmpty;

    return Row(
      children: [
        CircleAvatar(
          radius: 24,
          backgroundColor: const Color(0xFF0F2A4A),
          backgroundImage: hasBytes
              ? MemoryImage(p.avatarBytes!)
              : (hasUrl ? NetworkImage(p.avatarUrl!) as ImageProvider : null),
          child: (!hasBytes && !hasUrl)
              ? Text(
                  p.fullName.isNotEmpty ? p.fullName[0] : 'HI',
                  style: const TextStyle(color: Colors.white, fontSize: 14),
                )
              : null,
        ),
        const SizedBox(width: 8),
        Text(
          hasBytes || hasUrl ? 'Custom Photo Set' : 'Default / None',
          style: const TextStyle(fontSize: 12),
        ),
      ],
    );
  }

  Widget _buildComparisonRow({
    required String fieldTitle,
    required Widget submittedWidget,
    required Widget previousWidget,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: OrbitSpacing.borderRadiusMd,
        border: Border.all(color: OrbitColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: const BoxDecoration(
              color: Color(0xFFF1F5F9),
              border: Border(bottom: BorderSide(color: Color(0xFFE2E8F0))),
            ),
            child: Text(fieldTitle, style: OrbitTypography.tableHeader()),
          ),
          Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Icon(Icons.upload_file_rounded,
                              size: 14, color: Color(0xFF2563EB)),
                          const SizedBox(width: 4),
                          Text('Submitted Snapshot',
                              style: OrbitTypography.bodySmall(
                                  color: const Color(0xFF2563EB))),
                        ],
                      ),
                      const SizedBox(height: 6),
                      submittedWidget,
                    ],
                  ),
                ),
                Container(
                  width: 1,
                  height: 60,
                  color: const Color(0xFFE2E8F0),
                  margin: const EdgeInsets.symmetric(horizontal: 12),
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Icon(Icons.check_circle_outline_rounded,
                              size: 14, color: Color(0xFF16A34A)),
                          const SizedBox(width: 4),
                          Text('Currently Published (Verified)',
                              style: OrbitTypography.bodySmall(
                                  color: const Color(0xFF16A34A))),
                        ],
                      ),
                      const SizedBox(height: 6),
                      previousWidget,
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDossierCard({
    required String title,
    required IconData icon,
    required Widget content,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(OrbitSpacing.md),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: OrbitSpacing.borderRadiusMd,
        border: Border.all(color: OrbitColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 16, color: OrbitColors.blueHorizon),
              const SizedBox(width: 8),
              Text(title, style: OrbitTypography.tableHeader()),
            ],
          ),
          const SizedBox(height: 8),
          content,
        ],
      ),
    );
  }

  Widget _buildQualificationRow({
    required String level,
    required String summary,
    String? institution,
    int? year,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(level,
            style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.bold,
                color: OrbitColors.blueHorizon)),
        const SizedBox(height: 2),
        Text(summary,
            style: const TextStyle(
                fontSize: 12.5, color: OrbitColors.textPrimary)),
      ],
    );
  }
}
