import '../../auth/doctoral_workspace.dart';
import 'package:flutter/material.dart';
import '../../../config/institution_config.dart';
import '../../../design_system/orbit_colors.dart';
import '../../../design_system/orbit_spacing.dart';
import '../../../design_system/orbit_typography.dart';
import '../../../shared/services/file_service/orbit_file_service.dart';
import '../../../shared/widgets/orbit_badge.dart';
import '../../../shared/widgets/orbit_card.dart';
import '../../../shared/widgets/orbit_reset_password_modal.dart';
import '../../../shared/widgets/orbit_window_modal.dart';
import '../models/candidate_models.dart';

/// Dedicated Candidate Profile page for ORBIT V1.
///
/// Manages Candidate 360 profile:
/// 1. Authoritative Academic Identity (Read-only)
/// 2. Contact Information (Editable with Mailing Address & Phones)
/// 3. Employment & Professional Profile (Editable)
/// 4. Profile Photo management with genuine browser file upload and session state
class CandidateProfileView extends StatefulWidget {
  const CandidateProfileView({
    super.key,
    this.initialProfile,
    this.onNavigateToRoute,
  });

  final CandidateContactProfile? initialProfile;
  final ValueChanged<String>? onNavigateToRoute;

  @override
  State<CandidateProfileView> createState() => _CandidateProfileViewState();
}

class _CandidateProfileViewState extends State<CandidateProfileView> {
  late CandidateContactProfile _profile;
  bool _isEditing = false;

  late final TextEditingController _phoneController;
  late final TextEditingController _contactEmailController;
  late final TextEditingController _altEmailController;
  late final TextEditingController _addressController;
  late final TextEditingController _employerController;
  late final TextEditingController _designationController;
  late final TextEditingController _industryController;
  late final TextEditingController _countryController;
  late final TextEditingController _employmentStatusController;

  @override
  void initState() {
    super.initState();
    _initProfileState();

    _phoneController = TextEditingController(text: _profile.phone);
    _contactEmailController = TextEditingController(text: _profile.contactEmail);
    _altEmailController = TextEditingController(text: _profile.alternativeEmail);
    _addressController = TextEditingController(text: _profile.mailingAddress);
    _employerController = TextEditingController(text: _profile.employer);
    _designationController = TextEditingController(text: _profile.designation);
    _industryController = TextEditingController(text: _profile.industry);
    _countryController = TextEditingController(text: _profile.country);
    _employmentStatusController = TextEditingController(text: _profile.employmentStatus);
  }

  void _initProfileState() {
    _profile = widget.initialProfile ??
        CandidateContactProfile.profileForUser(InstitutionConfig.activeProfile);

    // Check if persistent photo bytes exist in config map
    final savedBytes = InstitutionConfig.candidatePhotoBytesMap[_profile.candidateId];
    if (savedBytes != null) {
      _profile = _profile.copyWith(photoBytes: savedBytes);
    }
  }

  @override
  void didUpdateWidget(CandidateProfileView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.initialProfile?.candidateId != widget.initialProfile?.candidateId ||
        oldWidget.key != widget.key) {
      setState(() {
        _isEditing = false;
        _initProfileState();
        _syncControllersToProfile();
      });
    }
  }

  void _syncControllersToProfile() {
    _phoneController.text = _profile.phone;
    _contactEmailController.text = _profile.contactEmail;
    _altEmailController.text = _profile.alternativeEmail;
    _addressController.text = _profile.mailingAddress;
    _employerController.text = _profile.employer;
    _designationController.text = _profile.designation;
    _industryController.text = _profile.industry;
    _countryController.text = _profile.country;
    _employmentStatusController.text = _profile.employmentStatus;
  }

  @override
  void dispose() {
    _phoneController.dispose();
    _contactEmailController.dispose();
    _altEmailController.dispose();
    _addressController.dispose();
    _employerController.dispose();
    _designationController.dispose();
    _industryController.dispose();
    _countryController.dispose();
    _employmentStatusController.dispose();
    super.dispose();
  }

  void _saveProfile() {
    setState(() {
      _profile = _profile.copyWith(
        phone: _phoneController.text.trim(),
        contactEmail: _contactEmailController.text.trim(),
        alternativeEmail: _altEmailController.text.trim(),
        mailingAddress: _addressController.text.trim(),
        employer: _employerController.text.trim(),
        designation: _designationController.text.trim(),
        industry: _industryController.text.trim(),
        country: _countryController.text.trim(),
        employmentStatus: _employmentStatusController.text.trim(),
        updatedAt: DateTime.now(),
      );
      CandidateContactProfile.sessionProfilesMap[_profile.candidateId] = _profile;
      CandidateContactProfile.currentSessionProfile = _profile;
      _isEditing = false;
    });

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Contact and employment details updated successfully.'),
        backgroundColor: OrbitColors.success,
      ),
    );
  }

  void _cancelEdit() {
    setState(() {
      _phoneController.text = _profile.phone;
      _contactEmailController.text = _profile.contactEmail;
      _altEmailController.text = _profile.alternativeEmail;
      _addressController.text = _profile.mailingAddress;
      _employerController.text = _profile.employer;
      _designationController.text = _profile.designation;
      _industryController.text = _profile.industry;
      _countryController.text = _profile.country;
      _employmentStatusController.text = _profile.employmentStatus;
      _isEditing = false;
    });
  }

  void _replacePhoto() {
    OrbitPlatformFile? stagedFile;
    String? validationError;

    showDialog(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setModalState) {
          return OrbitWindowModal(
            title: 'Update Profile Photo',
            subtitle: 'Upload a formal portrait for authoritative candidate identity',
            titleIcon: Icons.camera_alt_outlined,
            versionBadge: 'JPG / PNG',
            statusBadge: stagedFile != null ? 'Ready to Apply' : 'Awaiting Selection',
            statusBadgeVariant: stagedFile != null ? OrbitBadgeVariant.success : OrbitBadgeVariant.secondary,
            normalMaxWidth: 640,
            normalMaxHeight: 540,
            body: SingleChildScrollView(
              padding: const EdgeInsets.all(OrbitSpacing.lg),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Select a professional formal portrait for your authoritative candidate record (Max 5 MB, JPG/PNG format):',
                    style: TextStyle(fontSize: 13),
                  ),
                  const SizedBox(height: OrbitSpacing.md),

                  // Validation Error Banner
                  if (validationError != null) ...[
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(OrbitSpacing.sm),
                      margin: const EdgeInsets.only(bottom: OrbitSpacing.md),
                      decoration: BoxDecoration(
                        color: OrbitColors.critical.withValues(alpha: 0.1),
                        borderRadius: OrbitSpacing.borderRadiusSm,
                        border: Border.all(color: OrbitColors.critical.withValues(alpha: 0.3)),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.error_outline_rounded, size: 16, color: OrbitColors.critical),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              validationError!,
                              style: const TextStyle(fontSize: 12, color: OrbitColors.critical, fontWeight: FontWeight.w600),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],

                  if (stagedFile == null) ...[
                    // Empty upload dropzone / trigger
                    InkWell(
                      onTap: () async {
                        final result = await OrbitFileService.pickImage(maxSizeBytes: 5 * 1024 * 1024);
                        if (result.isSuccess && result.file != null) {
                          setModalState(() {
                            stagedFile = result.file;
                            validationError = null;
                          });
                        } else if (result.errorMessage != null) {
                          setModalState(() {
                            validationError = result.errorMessage;
                          });
                        }
                      },
                      borderRadius: OrbitSpacing.borderRadiusMd,
                      child: Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(vertical: 32, horizontal: OrbitSpacing.lg),
                        decoration: BoxDecoration(
                          color: OrbitColors.surfaceSubdued,
                          borderRadius: OrbitSpacing.borderRadiusMd,
                          border: Border.all(color: OrbitColors.blueHorizon.withValues(alpha: 0.3), style: BorderStyle.solid),
                        ),
                        child: Column(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: OrbitColors.blueHorizon.withValues(alpha: 0.1),
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(Icons.cloud_upload_outlined, size: 36, color: OrbitColors.blueHorizon),
                            ),
                            const SizedBox(height: 12),
                            const Text(
                              'Click to Browse / Select Photo from Device',
                              style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13, color: OrbitColors.blueHorizon),
                            ),
                            const SizedBox(height: 4),
                            Text('Supported: JPG, JPEG, PNG (Up to 5 MB)', style: OrbitTypography.bodySmall(color: OrbitColors.textMuted)),
                          ],
                        ),
                      ),
                    ),
                  ] else ...[
                    // Selected File Preview Card
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(OrbitSpacing.md),
                      decoration: BoxDecoration(
                        color: OrbitColors.surfaceSubdued,
                        borderRadius: OrbitSpacing.borderRadiusMd,
                        border: Border.all(color: OrbitColors.border),
                      ),
                      child: Row(
                        children: [
                          if (stagedFile!.bytes != null) ...[
                            ClipRRect(
                              borderRadius: OrbitSpacing.borderRadiusSm,
                              child: Image.memory(
                                stagedFile!.bytes!,
                                width: 64,
                                height: 64,
                                fit: BoxFit.cover,
                                errorBuilder: (context, error, stackTrace) => Container(
                                  width: 64,
                                  height: 64,
                                  decoration: BoxDecoration(
                                    color: OrbitColors.blueHorizon.withValues(alpha: 0.15),
                                    borderRadius: OrbitSpacing.borderRadiusSm,
                                  ),
                                  child: const Icon(Icons.person, size: 36, color: OrbitColors.blueHorizon),
                                ),
                              ),
                            ),
                          ] else ...[
                            Container(
                              width: 64,
                              height: 64,
                              decoration: BoxDecoration(
                                color: OrbitColors.blueHorizon.withValues(alpha: 0.15),
                                borderRadius: OrbitSpacing.borderRadiusSm,
                              ),
                              child: const Icon(Icons.person, size: 36, color: OrbitColors.blueHorizon),
                            ),
                          ],
                          const SizedBox(width: OrbitSpacing.md),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                SelectableText(
                                  stagedFile!.name,
                                  style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
                                ),
                                const SizedBox(height: 2),
                                SelectableText(
                                  'Size: ${stagedFile!.formattedSize} · Type: ${stagedFile!.cleanExtension.toUpperCase()}',
                                  style: OrbitTypography.bodySmall(color: OrbitColors.textMuted),
                                ),
                                const SizedBox(height: 4),
                                const Text(
                                  'Ready to apply to candidate profile',
                                  style: TextStyle(fontSize: 11, color: OrbitColors.success, fontWeight: FontWeight.w600),
                                ),
                              ],
                            ),
                          ),
                          Column(
                            children: [
                              OutlinedButton.icon(
                                onPressed: () async {
                                  final result = await OrbitFileService.pickImage(maxSizeBytes: 5 * 1024 * 1024);
                                  if (result.isSuccess && result.file != null) {
                                    setModalState(() {
                                      stagedFile = result.file;
                                      validationError = null;
                                    });
                                  } else if (result.errorMessage != null) {
                                    setModalState(() {
                                      validationError = result.errorMessage;
                                    });
                                  }
                                },
                                icon: const Icon(Icons.sync_rounded, size: 14),
                                label: const Text('Replace', style: TextStyle(fontSize: 11.5)),
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: OrbitColors.blueHorizon,
                                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                                ),
                              ),
                              const SizedBox(height: 4),
                              TextButton.icon(
                                onPressed: () => setModalState(() => stagedFile = null),
                                icon: const Icon(Icons.delete_outline_rounded, size: 14, color: OrbitColors.critical),
                                label: const Text('Remove', style: TextStyle(fontSize: 11.5, color: OrbitColors.critical)),
                                style: TextButton.styleFrom(padding: EdgeInsets.zero),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
            footer: Container(
              padding: const EdgeInsets.symmetric(horizontal: OrbitSpacing.lg, vertical: OrbitSpacing.md),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(
                    onPressed: () => Navigator.of(dialogContext).pop(),
                    child: const Text('Cancel'),
                  ),
                  const SizedBox(width: OrbitSpacing.md),
                  ElevatedButton(
                    onPressed: stagedFile == null
                        ? null
                        : () {
                            setState(() {
                              _profile = _profile.copyWith(
                                photoUrl: stagedFile!.name,
                                photoBytes: stagedFile!.bytes,
                                photoSizeFormatted: stagedFile!.formattedSize,
                                updatedAt: DateTime.now(),
                              );
                              CandidateContactProfile.sessionProfilesMap[_profile.candidateId] = _profile;
                              CandidateContactProfile.currentSessionProfile = _profile;
                              InstitutionConfig.candidatePhotoBytesMap[_profile.candidateId] = stagedFile!.bytes;
                              InstitutionConfig.candidateAvatarBytesNotifier.value = stagedFile!.bytes;
                              InstitutionConfig.candidateAvatarNotifier.value = stagedFile!.name;
                            });
                            Navigator.of(dialogContext).pop();
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text('Profile photo updated successfully (${stagedFile!.name}).'),
                                backgroundColor: OrbitColors.success,
                              ),
                            );
                          },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: OrbitColors.blueHorizon,
                      foregroundColor: Colors.white,
                      disabledBackgroundColor: OrbitColors.surfaceSubdued,
                    ),
                    child: const Text('Apply Photo'),
                  ),
                ],
              ),
            ),
          );
        },
      ),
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
          // Header Breadcrumb / Title Bar
          Row(
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(
                        'MY PROFILE',
                        style: OrbitTypography.pageTitle(),
                      ),
                      const SizedBox(width: OrbitSpacing.md),
                      const OrbitBadge(
                        label: 'Candidate 360',
                        variant: OrbitBadgeVariant.primary,
                      ),
                      if (_isEditing) ...[
                        const SizedBox(width: OrbitSpacing.md),
                        const OrbitBadge(
                          label: 'EDITING PROFILE',
                          variant: OrbitBadgeVariant.warning,
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Authoritative candidate record & personal contact management',
                    style: OrbitTypography.bodySmall(color: OrbitColors.textMuted),
                  ),
                ],
              ),
              const Spacer(),
              OutlinedButton.icon(
                onPressed: () => OrbitResetPasswordModal.show(
                  context,
                  profile: InstitutionConfig.activeProfile,
                ),
                icon: const Icon(Icons.lock_reset_rounded, size: 16),
                label: const Text('Reset Password'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: const Color(0xFF0F2A4A),
                  side: const BorderSide(color: Color(0xFFCBD5E1)),
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                ),
              ),
              const SizedBox(width: 8),
              if (!_isEditing)
                ElevatedButton.icon(
                  onPressed: () => setState(() => _isEditing = true),
                  icon: const Icon(Icons.edit_outlined, size: 16),
                  label: const Text('Edit Profile'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: OrbitColors.blueHorizon,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                  ),
                )
              else
                Row(
                  children: [
                    TextButton(
                      onPressed: _cancelEdit,
                      child: const Text('Cancel'),
                    ),
                    const SizedBox(width: OrbitSpacing.sm),
                    ElevatedButton.icon(
                      onPressed: _saveProfile,
                      icon: const Icon(Icons.check_rounded, size: 16),
                      label: const Text('Save Changes'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: OrbitColors.success,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                      ),
                    ),
                  ],
                ),
            ],
          ),

          const SizedBox(height: OrbitSpacing.lg),

          // Profile Overview Card with Photo
          OrbitCard(
            child: Row(
              children: [
                Stack(
                  children: [
                    if (_profile.photoBytes != null)
                      ClipOval(
                        child: Image.memory(
                          _profile.photoBytes!,
                          width: 72,
                          height: 72,
                          fit: BoxFit.cover,
                          errorBuilder: (context, error, stackTrace) => CircleAvatar(
                            radius: 36,
                            backgroundColor: OrbitColors.blueHorizon,
                            child: const Text(
                              'AR',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 22,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ),
                      )
                    else
                      CircleAvatar(
                        radius: 36,
                        backgroundColor: OrbitColors.blueHorizon,
                        child: Text(
                          _profile.photoUrl != null ? 'AR' : 'AR',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 22,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    Positioned(
                      bottom: 0,
                      right: 0,
                      child: InkWell(
                        onTap: _replacePhoto,
                        child: Container(
                          padding: const EdgeInsets.all(4),
                          decoration: const BoxDecoration(
                            color: OrbitColors.blueHorizon,
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.camera_alt_rounded,
                            size: 14,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(width: OrbitSpacing.lg),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Wrap(
                        spacing: 8,
                        runSpacing: 4,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Text(
                            _profile.fullName,
                            style: OrbitTypography.sectionTitle().copyWith(fontSize: 18),
                          ),
                          const OrbitBadge(
                            label: 'Active Doctoral Candidate',
                            variant: OrbitBadgeVariant.success,
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Student ID: ${_profile.candidateId} · ${_profile.programme}',
                        style: OrbitTypography.bodySmall(color: OrbitColors.textMuted),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Last updated: ${_profile.updatedAt != null ? "${_profile.updatedAt!.day}/${_profile.updatedAt!.month}/${_profile.updatedAt!.year} ${_profile.updatedAt!.hour.toString().padLeft(2, '0')}:${_profile.updatedAt!.minute.toString().padLeft(2, '0')}" : "Not recorded"}',
                        style: OrbitTypography.bodySmall(color: OrbitColors.textDisabled).copyWith(fontSize: 11),
                      ),
                    ],
                  ),
                ),
                OutlinedButton.icon(
                  onPressed: _replacePhoto,
                  icon: const Icon(Icons.upload_file_rounded, size: 16),
                  label: const Text('Replace Photo'),
                ),
              ],
            ),
          ),

          const SizedBox(height: OrbitSpacing.lg),

          // Two Column Layout for Profile Data
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Column 1: Academic Identity (Read-Only)
              Expanded(
                child: Column(
                  children: [
                    OrbitCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              const Icon(Icons.school_outlined, size: 18, color: OrbitColors.blueHorizon),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text('AUTHORITATIVE ACADEMIC IDENTITY (READ-ONLY)', style: OrbitTypography.subsectionTitle()),
                              ),
                              const SizedBox(width: 8),
                              const OrbitBadge(label: 'OUMGC Record', variant: OrbitBadgeVariant.secondary),
                            ],
                          ),
                          const Divider(height: OrbitSpacing.lg),
                          _buildReadOnlyField('Full Name', _profile.fullName),
                          const SizedBox(height: OrbitSpacing.sm),
                          _buildReadOnlyField('Student ID', _profile.candidateId),
                          const SizedBox(height: OrbitSpacing.sm),
                          _buildReadOnlyField('Academic Programme', _profile.programme),
                          const SizedBox(height: OrbitSpacing.sm),
                          _buildReadOnlyField('Faculty / Institute', _profile.faculty),
                          const SizedBox(height: OrbitSpacing.sm),
                          _buildReadOnlyField('Intake / Cohort', _profile.intake),
                          const SizedBox(height: OrbitSpacing.sm),
                          _buildReadOnlyField('Current Semester', _profile.semester),
                          const SizedBox(height: OrbitSpacing.sm),
                          _buildReadOnlyField('Authentication Account', _profile.authEmail),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(width: OrbitSpacing.lg),

              // Column 2: Contact & Employment (Editable)
              Expanded(
                child: Column(
                  children: [
                    // Contact Information Card
                    OrbitCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              const Icon(Icons.contact_mail_outlined, size: 18, color: OrbitColors.blueHorizon),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text('PERSONAL & CONTACT INFORMATION', style: OrbitTypography.subsectionTitle()),
                              ),
                              const SizedBox(width: 8),
                              OrbitBadge(
                                label: _isEditing ? 'Editing Enabled' : 'Verified',
                                variant: _isEditing ? OrbitBadgeVariant.warning : OrbitBadgeVariant.success,
                              ),
                            ],
                          ),
                          const Divider(height: OrbitSpacing.lg),
                          _buildField(
                            label: 'Mobile Phone',
                            controller: _phoneController,
                            value: _profile.phone,
                            isEditable: _isEditing,
                          ),
                          const SizedBox(height: OrbitSpacing.sm),
                          _buildField(
                            label: 'Contact Email',
                            controller: _contactEmailController,
                            value: _profile.contactEmail,
                            isEditable: _isEditing,
                          ),
                          const SizedBox(height: OrbitSpacing.sm),
                          _buildField(
                            label: 'Alternative Personal Email',
                            controller: _altEmailController,
                            value: _profile.alternativeEmail,
                            isEditable: _isEditing,
                          ),
                          const SizedBox(height: OrbitSpacing.sm),
                          _buildField(
                            label: 'Mailing Address',
                            controller: _addressController,
                            value: _profile.mailingAddress,
                            isEditable: _isEditing,
                            maxLines: 2,
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: OrbitSpacing.lg),

                    // Employment Information Card
                    OrbitCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              const Icon(Icons.work_outline_rounded, size: 18, color: OrbitColors.blueHorizon),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text('EMPLOYMENT & PROFESSIONAL RECORD', style: OrbitTypography.subsectionTitle()),
                              ),
                              const SizedBox(width: 8),
                              OrbitBadge(
                                label: _isEditing ? 'Editable' : 'Active',
                                variant: OrbitBadgeVariant.secondary,
                              ),
                            ],
                          ),
                          const Divider(height: OrbitSpacing.lg),
                          _buildField(
                            label: 'Employment Status',
                            controller: _employmentStatusController,
                            value: _profile.employmentStatus,
                            isEditable: _isEditing,
                          ),
                          const SizedBox(height: OrbitSpacing.sm),
                          _buildField(
                            label: 'Employer / Organisation',
                            controller: _employerController,
                            value: _profile.employer,
                            isEditable: _isEditing,
                          ),
                          const SizedBox(height: OrbitSpacing.sm),
                          _buildField(
                            label: 'Job Designation / Position',
                            controller: _designationController,
                            value: _profile.designation,
                            isEditable: _isEditing,
                          ),
                          const SizedBox(height: OrbitSpacing.sm),
                          _buildField(
                            label: 'Industry / Sector',
                            controller: _industryController,
                            value: _profile.industry,
                            isEditable: _isEditing,
                          ),
                          const SizedBox(height: OrbitSpacing.sm),
                          _buildField(
                            label: 'Country of Employment',
                            controller: _countryController,
                            value: _profile.country,
                            isEditable: _isEditing,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildReadOnlyField(String label, String value) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: OrbitColors.surfaceSubdued,
        borderRadius: OrbitSpacing.borderRadiusSm,
        border: Border.all(color: OrbitColors.border),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 140,
            child: Text(
              label,
              style: OrbitTypography.bodySmall(color: OrbitColors.textMuted).copyWith(fontWeight: FontWeight.w600),
            ),
          ),
          const SizedBox(width: OrbitSpacing.sm),
          Expanded(
            child: Text(
              value,
              style: OrbitTypography.body(color: OrbitColors.textPrimary, fontWeight: FontWeight.w600).copyWith(fontSize: 12.5),
              textAlign: TextAlign.end,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildField({
    required String label,
    required TextEditingController controller,
    required String value,
    required bool isEditable,
    int maxLines = 1,
  }) {
    if (!isEditable) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: OrbitColors.surface,
          borderRadius: OrbitSpacing.borderRadiusSm,
          border: Border.all(color: OrbitColors.border),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: 140,
              child: Text(
                label,
                style: OrbitTypography.bodySmall(color: OrbitColors.textMuted).copyWith(fontWeight: FontWeight.w600),
              ),
            ),
            const SizedBox(width: OrbitSpacing.sm),
            Expanded(
              child: Text(
                value,
                style: OrbitTypography.body(color: OrbitColors.textPrimary, fontWeight: FontWeight.w600).copyWith(fontSize: 12.5),
                textAlign: TextAlign.end,
              ),
            ),
          ],
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: OrbitTypography.bodySmall(color: OrbitColors.textMuted).copyWith(fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 4),
        TextField(
          controller: controller,
          maxLines: maxLines,
          decoration: const InputDecoration(
            isDense: true,
            border: OutlineInputBorder(),
            contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          ),
          style: const TextStyle(fontSize: 13),
        ),
      ],
    );
  }
}
