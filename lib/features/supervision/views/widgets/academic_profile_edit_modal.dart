import 'dart:typed_data';
import 'package:flutter/material.dart';
import '../../../../design_system/orbit_colors.dart';
import '../../../../design_system/orbit_spacing.dart';
import '../../../../design_system/orbit_typography.dart';
import '../../../../shared/services/file_service/orbit_file_service.dart';
import '../../../../shared/widgets/orbit_badge.dart';
import '../../../../shared/widgets/orbit_window_modal.dart';
import '../../models/academic_profile_models.dart';
import '../../models/supervision_capacity_policy.dart';
import 'oum_cv_preview_modal.dart';

/// Comprehensive modal for editing canonical Academic Profile / OUM CV & Onboarding Dossier
class AcademicProfileEditModal extends StatefulWidget {
  const AcademicProfileEditModal({
    super.key,
    required this.initialProfile,
    required this.onProfileSaved,
  });

  final SupervisorAcademicProfile initialProfile;
  final ValueChanged<SupervisorAcademicProfile> onProfileSaved;

  static Future<void> show(
    BuildContext context, {
    required SupervisorAcademicProfile profile,
    required ValueChanged<SupervisorAcademicProfile> onSaved,
  }) {
    return showDialog(
      context: context,
      barrierDismissible: true,
      builder: (context) => AcademicProfileEditModal(
        initialProfile: profile,
        onProfileSaved: onSaved,
      ),
    );
  }

  @override
  State<AcademicProfileEditModal> createState() => _AcademicProfileEditModalState();
}

class _AcademicProfileEditModalState extends State<AcademicProfileEditModal> {
  late final TextEditingController _customTitleController;
  late final TextEditingController _fullNameController;
  late final TextEditingController _icController;
  late final TextEditingController _mobileController;
  late final TextEditingController _altEmailController;
  late final TextEditingController _officeAddressController;
  late final TextEditingController _emergencyNameController;
  late final TextEditingController _emergencyRelationshipController;
  late final TextEditingController _emergencyPhoneController;

  late final TextEditingController _positionController;
  late final TextEditingController _deptController;
  late final TextEditingController _interestsController;
  late final TextEditingController _keywordsController;
  late final TextEditingController _conflictController;

  // About Me Controller
  late final TextEditingController _aboutMeController;

  // Structured Academic Qualifications Controllers
  late final TextEditingController _phdDegreeController;
  late final TextEditingController _phdFieldController;
  late final TextEditingController _phdInstitutionController;
  late final TextEditingController _phdYearController;

  late final TextEditingController _masterDegreeController;
  late final TextEditingController _masterFieldController;
  late final TextEditingController _masterInstitutionController;
  late final TextEditingController _masterYearController;

  // Affiliate Institutions State
  late List<AffiliateInstitution> _affiliateInstitutions;

  // Bank Info Controllers (for initial registration / draft)
  late final TextEditingController _bankAccountHolderController;
  late final TextEditingController _bankAccountNumberController;
  late final TextEditingController _taxIdController;
  late final TextEditingController _swiftCodeController;
  late final TextEditingController _customBankNameController;
  late final TextEditingController _bankCountryController;
  late final TextEditingController _bankAddressController;

  late String _selectedSalutation;
  late String _academicRank;
  late AcademicCategory _academicCategory;
  late bool _isAcceptingNominations;
  late bool _hasConflictDeclaration;
  late ProfileVerificationStatus _verificationStatus;

  // Supervision & Publication state
  late List<ExternalSupervisionRecord> _externalSupervisionRecords;
  late List<AcademicPublicationRecord> _publications;

  // Bank state
  late String _selectedBankName;
  late bool _isBankLocked;
  late BankVerificationStatus _bankStatus;

  // Identity doc state
  ExternalIdentityDocument? _stagedIdentityDoc;

  // Avatar state
  String? _avatarUrl;
  Uint8List? _avatarBytes;
  String? _avatarFileName;

  String? _successMessage;
  String? _photoErrorMessage;

  @override
  void initState() {
    super.initState();
    final p = widget.initialProfile;

    // Salutation
    if (AcademicSalutationRegistry.standardSalutations.contains(p.personalTitle)) {
      _selectedSalutation = p.personalTitle;
      _customTitleController = TextEditingController();
    } else if (p.personalTitle.isNotEmpty) {
      _selectedSalutation = AcademicSalutationRegistry.customSalutationOption;
      _customTitleController = TextEditingController(text: p.personalTitle);
    } else {
      _selectedSalutation = 'Prof. Dr.';
      _customTitleController = TextEditingController();
    }

    _fullNameController = TextEditingController(text: p.fullName);
    _icController = TextEditingController(text: p.icPassportNumber);
    _mobileController = TextEditingController(text: p.mobilePhone);
    _altEmailController = TextEditingController(text: p.alternateEmail);
    _officeAddressController = TextEditingController(text: p.officeAddress);
    _emergencyNameController = TextEditingController(text: p.emergencyContactName);
    _emergencyRelationshipController = TextEditingController(text: p.emergencyContactRelationship);
    _emergencyPhoneController = TextEditingController(text: p.emergencyContactPhone);

    _positionController = TextEditingController(text: p.currentPosition);
    _deptController = TextEditingController(text: p.department);
    _interestsController = TextEditingController(text: p.researchInterests.join(', '));
    _keywordsController = TextEditingController(text: p.expertiseKeywords.join(', '));
    _conflictController = TextEditingController(text: p.conflictDeclarationText);

    // About Me & Qualifications
    _aboutMeController = TextEditingController(text: p.aboutMe ?? '');

    _phdDegreeController = TextEditingController(text: p.phdQualification?.degreeTitle ?? '');
    _phdFieldController = TextEditingController(text: p.phdQualification?.fieldOfStudy ?? '');
    _phdInstitutionController = TextEditingController(text: p.phdQualification?.awardingInstitution ?? '');
    _phdYearController = TextEditingController(
      text: p.phdQualification != null && p.phdQualification!.graduationYear > 0 ? '${p.phdQualification!.graduationYear}' : '',
    );

    _masterDegreeController = TextEditingController(text: p.masterQualification?.degreeTitle ?? '');
    _masterFieldController = TextEditingController(text: p.masterQualification?.fieldOfStudy ?? '');
    _masterInstitutionController = TextEditingController(text: p.masterQualification?.awardingInstitution ?? '');
    _masterYearController = TextEditingController(
      text: p.masterQualification != null && p.masterQualification!.graduationYear > 0 ? '${p.masterQualification!.graduationYear}' : '',
    );

    _affiliateInstitutions = List.from(p.effectiveAffiliateInstitutions);

    _academicRank = p.academicRank;
    _academicCategory = p.academicCategory;
    _isAcceptingNominations = p.isAcceptingNominations;
    _hasConflictDeclaration = p.hasConflictDeclaration;
    _verificationStatus = p.verificationStatus;
    _avatarUrl = p.avatarUrl;
    _avatarBytes = p.avatarBytes;

    _externalSupervisionRecords = List.from(p.externalSupervisionRecords);
    _publications = List.from(p.publications);

    // Bank setup
    final bank = p.paymentAccount;
    _selectedBankName = bank?.bankName ?? MalaysianBankRegistry.majorBanks.first;
    if (!MalaysianBankRegistry.majorBanks.contains(_selectedBankName) && _selectedBankName.isNotEmpty) {
      if (bank?.isOverseas == true) {
        _selectedBankName = MalaysianBankRegistry.overseasBank;
      } else {
        _selectedBankName = MalaysianBankRegistry.otherMalaysianBank;
      }
    }
    _bankAccountHolderController = TextEditingController(text: bank?.accountHolderName ?? p.fullName);
    _bankAccountNumberController = TextEditingController(text: bank?.accountNumber ?? '');
    _taxIdController = TextEditingController(text: bank?.taxIdentificationNumber ?? '');
    _swiftCodeController = TextEditingController(text: bank?.swiftCode ?? '');
    _customBankNameController = TextEditingController(text: bank?.bankName ?? '');
    _bankCountryController = TextEditingController(text: bank?.bankCountry ?? '');
    _bankAddressController = TextEditingController(text: bank?.bankAddress ?? '');
    _isBankLocked = bank?.isLocked ?? false;
    _bankStatus = bank?.status ?? BankVerificationStatus.notRegistered;

    // Identity Document
    _stagedIdentityDoc = p.identityDocument;
  }

  @override
  void dispose() {
    _customTitleController.dispose();
    _fullNameController.dispose();
    _icController.dispose();
    _mobileController.dispose();
    _altEmailController.dispose();
    _officeAddressController.dispose();
    _emergencyNameController.dispose();
    _emergencyRelationshipController.dispose();
    _emergencyPhoneController.dispose();
    _positionController.dispose();
    _deptController.dispose();
    _interestsController.dispose();
    _keywordsController.dispose();
    _conflictController.dispose();
    _aboutMeController.dispose();
    _phdDegreeController.dispose();
    _phdFieldController.dispose();
    _phdInstitutionController.dispose();
    _phdYearController.dispose();
    _masterDegreeController.dispose();
    _masterFieldController.dispose();
    _masterInstitutionController.dispose();
    _masterYearController.dispose();
    _bankAccountHolderController.dispose();
    _bankAccountNumberController.dispose();
    _taxIdController.dispose();
    _swiftCodeController.dispose();
    _customBankNameController.dispose();
    _bankCountryController.dispose();
    _bankAddressController.dispose();
    super.dispose();
  }

  String get _effectiveTitle {
    if (_selectedSalutation == AcademicSalutationRegistry.customSalutationOption) {
      return _customTitleController.text.trim();
    }
    return _selectedSalutation;
  }

  Future<void> _handlePhotoPick() async {
    final result = await OrbitFileService.pickImage(maxSizeBytes: 2 * 1024 * 1024);
    if (result.isSuccess && result.file != null) {
      if (!mounted) return;
      setState(() {
        _avatarBytes = result.file!.bytes;
        _avatarFileName = result.file!.name;
        _avatarUrl = result.file!.dataUrl;
        _photoErrorMessage = null;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: OrbitColors.success,
          content: Text('Selected image "${result.file!.name}". Click Save Draft or Submit to apply.'),
        ),
      );
    } else if (result.errorMessage != null) {
      if (!mounted) return;
      setState(() {
        _photoErrorMessage = result.errorMessage;
      });
    }
  }

  Future<void> _handleIdentityDocPick(String docType) async {
    final result = await OrbitFileService.pickDocument(
      allowedExtensions: const ['pdf', 'jpg', 'jpeg', 'png'],
      maxSizeBytes: 5 * 1024 * 1024,
    );
    if (result.isSuccess && result.file != null) {
      if (!mounted) return;
      setState(() {
        _stagedIdentityDoc = ExternalIdentityDocument(
          documentType: docType,
          documentNumber: _icController.text.trim(),
          fileName: result.file!.name,
          fileSizeBytes: result.file!.size,
          fileDataUrl: result.file!.dataUrl,
          fileBytes: result.file!.bytes,
          status: IdentityVerificationStatus.uploaded,
          submittedAt: DateTime.now(),
        );
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: OrbitColors.success,
          content: Text('$docType "${result.file!.name}" attached successfully.'),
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

  PaymentAccountDetails _buildPaymentAccount(bool willLock) {
    final isOverseas = _selectedBankName == MalaysianBankRegistry.overseasBank;
    final bankName = isOverseas
        ? (_customBankNameController.text.trim().isNotEmpty ? _customBankNameController.text.trim() : 'Overseas International Bank')
        : (_selectedBankName == MalaysianBankRegistry.otherMalaysianBank
            ? _customBankNameController.text.trim()
            : _selectedBankName);

    final status = willLock
        ? BankVerificationStatus.submitted
        : (_bankStatus == BankVerificationStatus.notRegistered
            ? (_bankAccountNumberController.text.trim().isNotEmpty ? BankVerificationStatus.draft : BankVerificationStatus.notRegistered)
            : _bankStatus);

    return PaymentAccountDetails(
      bankName: bankName,
      accountNumber: _bankAccountNumberController.text.trim(),
      accountHolderName: _bankAccountHolderController.text.trim(),
      taxIdentificationNumber: _taxIdController.text.trim(),
      swiftCode: isOverseas ? _swiftCodeController.text.trim() : null,
      isOverseas: isOverseas,
      bankCountry: isOverseas ? _bankCountryController.text.trim() : 'Malaysia',
      bankAddress: isOverseas ? _bankAddressController.text.trim() : null,
      isLocked: willLock ? true : _isBankLocked,
      status: status,
      submittedAt: willLock ? DateTime.now() : widget.initialProfile.paymentAccount?.submittedAt,
      verifiedAt: widget.initialProfile.paymentAccount?.verifiedAt,
      verifiedBy: widget.initialProfile.paymentAccount?.verifiedBy,
    );
  }

  void _saveDraft() {
    final updated = _buildUpdatedProfile(ProfileVerificationStatus.draft, lockBankAndIdentity: false);
    AcademicProfileRepository.saveProfile(updated);
    widget.onProfileSaved(updated);
    setState(() {
      _verificationStatus = ProfileVerificationStatus.draft;
      _successMessage = 'Academic profile draft saved successfully.';
    });
  }

  void _submitForVerification() {
    final updated = _buildUpdatedProfile(ProfileVerificationStatus.submitted, lockBankAndIdentity: true);
    AcademicProfileRepository.saveProfile(updated);
    widget.onProfileSaved(updated);
    setState(() {
      _verificationStatus = ProfileVerificationStatus.submitted;
      if (_academicCategory.requiresOrbitBankRegistration) {
        _isBankLocked = true;
        _bankStatus = BankVerificationStatus.submitted;
      }
      _successMessage = 'Profile & Dossier submitted for Faculty & OUMGC Verification.';
    });
  }

  SupervisorAcademicProfile _buildUpdatedProfile(ProfileVerificationStatus status, {required bool lockBankAndIdentity}) {
    final hasBankInfo = _bankAccountNumberController.text.trim().isNotEmpty;
    PaymentAccountDetails? payment = widget.initialProfile.paymentAccount;
    if (_academicCategory.requiresOrbitBankRegistration && !_isBankLocked && hasBankInfo) {
      payment = _buildPaymentAccount(lockBankAndIdentity);
    } else if (!_academicCategory.requiresOrbitBankRegistration) {
      payment = null;
    }

    ExternalIdentityDocument? idDoc = _stagedIdentityDoc;
    if (idDoc != null && lockBankAndIdentity) {
      idDoc = idDoc.copyWith(
        status: IdentityVerificationStatus.submitted,
        isLocked: true,
      );
    }

    final newAuditTrail = List<AcademicProfileAuditEvent>.from(widget.initialProfile.auditTrail);
    if (lockBankAndIdentity) {
      newAuditTrail.add(
        AcademicProfileAuditEvent(
          id: 'AUD-${DateTime.now().millisecondsSinceEpoch}',
          timestamp: DateTime.now(),
          actor: 'Academic Profile Owner ($_effectiveTitle ${_fullNameController.text.trim()})',
          action: 'Profile & Dossier Submitted for Verification',
          referenceOrStatus: 'Status: Submitted',
        ),
      );
    }

    // Structured PhD qualification
    AcademicQualification? phd;
    if (_phdDegreeController.text.trim().isNotEmpty || _phdInstitutionController.text.trim().isNotEmpty) {
      phd = AcademicQualification(
        level: 'PhD',
        degreeTitle: _phdDegreeController.text.trim().isNotEmpty ? _phdDegreeController.text.trim() : 'Doctor of Philosophy',
        fieldOfStudy: _phdFieldController.text.trim(),
        awardingInstitution: _phdInstitutionController.text.trim(),
        graduationYear: int.tryParse(_phdYearController.text.trim()) ?? (widget.initialProfile.phdQualification?.graduationYear ?? DateTime.now().year),
        isVerified: widget.initialProfile.phdQualification?.isVerified ?? (status == ProfileVerificationStatus.verified),
      );
    }

    // Structured Master's qualification
    AcademicQualification? master;
    if (_masterDegreeController.text.trim().isNotEmpty || _masterInstitutionController.text.trim().isNotEmpty) {
      master = AcademicQualification(
        level: 'Master',
        degreeTitle: _masterDegreeController.text.trim().isNotEmpty ? _masterDegreeController.text.trim() : 'Master of Education',
        fieldOfStudy: _masterFieldController.text.trim(),
        awardingInstitution: _masterInstitutionController.text.trim(),
        graduationYear: int.tryParse(_masterYearController.text.trim()) ?? (widget.initialProfile.masterQualification?.graduationYear ?? DateTime.now().year),
        isVerified: widget.initialProfile.masterQualification?.isVerified ?? (status == ProfileVerificationStatus.verified),
      );
    }

    final validAffiliates = _affiliateInstitutions
        .where((a) => a.institutionName.trim().isNotEmpty)
        .toList();

    return widget.initialProfile.copyWith(
      personalTitle: _effectiveTitle,
      fullName: _fullNameController.text.trim(),
      academicCategory: _academicCategory,
      icPassportNumber: _icController.text.trim(),
      mobilePhone: _mobileController.text.trim(),
      alternateEmail: _altEmailController.text.trim(),
      aboutMe: _aboutMeController.text.trim().isNotEmpty ? _aboutMeController.text.trim() : null,
      clearAboutMe: _aboutMeController.text.trim().isEmpty,
      phdQualification: phd,
      masterQualification: master,
      affiliateInstitutionRecords: validAffiliates,
      affiliateInstitutions: [
        'Open University Malaysia',
        ...validAffiliates.map((a) => a.institutionName.trim()),
      ],
      officeAddress: _officeAddressController.text.trim(),
      emergencyContactName: _emergencyNameController.text.trim(),
      emergencyContactRelationship: _emergencyRelationshipController.text.trim(),
      emergencyContactPhone: _emergencyPhoneController.text.trim(),
      currentPosition: _positionController.text.trim(),
      department: _deptController.text.trim(),
      academicRank: _academicRank,
      researchInterests: _interestsController.text.split(',').map((s) => s.trim()).where((s) => s.isNotEmpty).toList(),
      expertiseKeywords: _keywordsController.text.split(',').map((s) => s.trim()).where((s) => s.isNotEmpty).toList(),
      externalSupervisionRecords: _externalSupervisionRecords,
      publications: _publications,
      conflictDeclarationText: _conflictController.text.trim(),
      hasConflictDeclaration: _hasConflictDeclaration,
      isAcceptingNominations: _isAcceptingNominations,
      verificationStatus: status,
      submittedAt: status == ProfileVerificationStatus.submitted ? DateTime.now() : widget.initialProfile.submittedAt,
      profileVersion: (status == ProfileVerificationStatus.submitted && widget.initialProfile.profileVersion == 'v1.0')
          ? 'v1.1'
          : widget.initialProfile.profileVersion,
      paymentAccount: payment,
      clearPaymentAccount: !_academicCategory.requiresOrbitBankRegistration,
      identityDocument: idDoc,
      auditTrail: newAuditTrail,
      lastUpdated: DateTime.now(),
      avatarUrl: _avatarUrl,
      avatarBytes: _avatarBytes,
    );
  }

  @override
  Widget build(BuildContext context) {
    return OrbitWindowModal(
      title: 'EDIT ACADEMIC PROFILE & OUM DOSSIER',
      subtitle: '${widget.initialProfile.displayNameWithTitle} · ${widget.initialProfile.faculty}',
      normalMaxWidth: 980,
      enableSelectionArea: false,
      footer: Padding(
        padding: const EdgeInsets.all(OrbitSpacing.md),
        child: Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 12,
          runSpacing: 10,
          children: [
            OutlinedButton.icon(
              onPressed: () {
                final current = _buildUpdatedProfile(_verificationStatus, lockBankAndIdentity: false);
                OumCvPreviewModal.show(context, profile: current);
              },
              icon: const Icon(Icons.preview_outlined, size: 16),
              label: const Text('Preview OUM CV'),
              style: OutlinedButton.styleFrom(
                foregroundColor: OrbitColors.blueHorizon,
                side: const BorderSide(color: OrbitColors.border),
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              ),
            ),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                OutlinedButton.icon(
                  onPressed: _saveDraft,
                  icon: const Icon(Icons.save_outlined, size: 16),
                  label: const Text('Save Draft'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: OrbitColors.textPrimary,
                    side: const BorderSide(color: OrbitColors.border),
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  ),
                ),
                ElevatedButton.icon(
                  onPressed: _submitForVerification,
                  icon: const Icon(Icons.verified_outlined, size: 16),
                  label: const Text('Submit for Verification'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: OrbitColors.blueHorizon,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
      body: LayoutBuilder(
        builder: (context, constraints) {
          final isNarrow = constraints.maxWidth < 720;

          return SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: OrbitSpacing.lg, vertical: OrbitSpacing.md),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (_successMessage != null) ...[
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: OrbitColors.successBg,
                      borderRadius: OrbitSpacing.borderRadiusSm,
                      border: Border.all(color: OrbitColors.successBorder),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.check_circle_outline, color: OrbitColors.successText, size: 18),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            _successMessage!,
                            style: const TextStyle(color: OrbitColors.successText, fontWeight: FontWeight.w600, fontSize: 13),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: OrbitSpacing.lg),
                ],

                // Status Banner
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: OrbitColors.surfaceSubdued,
                    borderRadius: OrbitSpacing.borderRadiusMd,
                    border: Border.all(color: OrbitColors.border),
                  ),
                  child: Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 16,
                    runSpacing: 10,
                    children: [
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.badge_outlined, size: 22, color: OrbitColors.blueHorizon),
                          const SizedBox(width: 12),
                          Flexible(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Wrap(
                                  crossAxisAlignment: WrapCrossAlignment.center,
                                  spacing: 8,
                                  runSpacing: 4,
                                  children: [
                                    Text('VERIFICATION STATUS: ', style: OrbitTypography.tableHeader()),
                                    OrbitBadge(
                                      label: _verificationStatus.label,
                                      variant: _verificationStatus == ProfileVerificationStatus.verified
                                          ? OrbitBadgeVariant.success
                                          : OrbitBadgeVariant.warning,
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 2),
                                Text(_verificationStatus.description, style: OrbitTypography.bodySmall(color: OrbitColors.textMuted)),
                              ],
                            ),
                          ),
                        ],
                      ),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Text('Accepting Supervisees:', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                          const SizedBox(width: 8),
                          Switch(
                            value: _isAcceptingNominations,
                            onChanged: (val) => setState(() => _isAcceptingNominations = val),
                            activeThumbColor: OrbitColors.blueHorizon,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: OrbitSpacing.lg),

                // Profile Photo / Avatar Card
                _buildPhotoCard(),

                const SizedBox(height: OrbitSpacing.lg),

                // About Me / Professional Profile
                _buildAboutMeSection(),

                const SizedBox(height: OrbitSpacing.lg),

                // PILLAR 1: ACADEMIC IDENTITY
                _buildSectionHeader('1. Academic Identity & Classification (Institutional Baseline)'),
                const SizedBox(height: 12),
                if (isNarrow) ...[
                  _buildAcademicCategoryDropdown(),
                  const SizedBox(height: 10),
                  _buildSalutationDropdown(),
                  if (_selectedSalutation == AcademicSalutationRegistry.customSalutationOption) ...[
                    const SizedBox(height: 10),
                    _buildTextField('Custom Salutation / Title', _customTitleController),
                  ],
                  const SizedBox(height: 10),
                  _buildTextField('Full Legal Name (as per IC / Passport)', _fullNameController),
                  const SizedBox(height: 10),
                  _buildTextField('Current Position / Designation', _positionController),
                  const SizedBox(height: 10),
                  _buildTextField('Department / Division', _deptController),
                  const SizedBox(height: 10),
                  _buildRankDropdown(),
                ] else ...[
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(flex: 4, child: _buildAcademicCategoryDropdown()),
                      const SizedBox(width: OrbitSpacing.md),
                      Expanded(
                        flex: 2,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _buildSalutationDropdown(),
                            if (_selectedSalutation == AcademicSalutationRegistry.customSalutationOption) ...[
                              const SizedBox(height: 8),
                              _buildTextField('Custom Title', _customTitleController),
                            ],
                          ],
                        ),
                      ),
                      const SizedBox(width: OrbitSpacing.md),
                      Expanded(flex: 4, child: _buildTextField('Full Legal Name (as per IC / Passport)', _fullNameController)),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(flex: 4, child: _buildTextField('Current Position / Designation', _positionController)),
                      const SizedBox(width: OrbitSpacing.md),
                      Expanded(flex: 3, child: _buildTextField('Department / Division', _deptController)),
                      const SizedBox(width: OrbitSpacing.md),
                      Expanded(flex: 3, child: _buildRankDropdown()),
                    ],
                  ),
                ],

                const SizedBox(height: OrbitSpacing.lg),

                // Academic Qualifications
                _buildQualificationsSection(isNarrow),

                const SizedBox(height: OrbitSpacing.lg),

                // Affiliate Institutions
                _buildAffiliateInstitutionsSection(isNarrow),

                const SizedBox(height: OrbitSpacing.lg),

                // PILLAR 2: CONTACT INFORMATION
                _buildSectionHeader('2. Contact Information & Emergency Contacts'),
                const SizedBox(height: 12),
                if (isNarrow) ...[
                  _buildTextField('IC / Passport No. [Admin Restricted]', _icController, isPrivate: true),
                  const SizedBox(height: 10),
                  _buildTextField('Mobile Phone [Admin Restricted]', _mobileController, isPrivate: true),
                  const SizedBox(height: 10),
                  _buildTextField('Alternate Personal Email [Private]', _altEmailController, isPrivate: true),
                  const SizedBox(height: 10),
                  _buildTextField('Office / Campus / Correspondence Address', _officeAddressController),
                  const SizedBox(height: 10),
                  _buildTextField('Emergency Contact Name', _emergencyNameController),
                  const SizedBox(height: 10),
                  _buildTextField('Relationship (Spouse, Parent, etc.)', _emergencyRelationshipController),
                  const SizedBox(height: 10),
                  _buildTextField('Emergency Contact Phone', _emergencyPhoneController, isPrivate: true),
                ] else ...[
                  Row(
                    children: [
                      Expanded(child: _buildTextField('IC / Passport No. [Admin Restricted]', _icController, isPrivate: true)),
                      const SizedBox(width: OrbitSpacing.md),
                      Expanded(child: _buildTextField('Mobile Phone [Admin Restricted]', _mobileController, isPrivate: true)),
                      const SizedBox(width: OrbitSpacing.md),
                      Expanded(child: _buildTextField('Alternate Personal Email [Private]', _altEmailController, isPrivate: true)),
                    ],
                  ),
                  const SizedBox(height: 12),
                  _buildTextField('Office / Campus / Correspondence Address', _officeAddressController),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(flex: 3, child: _buildTextField('Emergency Contact Name', _emergencyNameController)),
                      const SizedBox(width: OrbitSpacing.md),
                      Expanded(flex: 2, child: _buildTextField('Relationship', _emergencyRelationshipController)),
                      const SizedBox(width: OrbitSpacing.md),
                      Expanded(flex: 3, child: _buildTextField('Emergency Contact Phone', _emergencyPhoneController, isPrivate: true)),
                    ],
                  ),
                ],

                const SizedBox(height: OrbitSpacing.lg),

                // PILLAR 3: ACADEMIC EXPERTISE & RESEARCH
                _buildSectionHeader('3. Academic Expertise & Research Specialisations'),
                const SizedBox(height: 12),
                _buildTextField('Research Interests (comma-separated)', _interestsController, maxLines: 2),
                const SizedBox(height: 10),
                _buildTextField('Expertise Keywords for Candidate Discovery (comma-separated)', _keywordsController),

                const SizedBox(height: OrbitSpacing.lg),

                // PILLAR 4: SCHOLARLY PUBLICATIONS MANAGEMENT (CRUD)
                _buildSectionHeader('4. Scholarly Publications (Record Management)'),
                const SizedBox(height: 12),
                _buildPublicationManagementSection(),

                const SizedBox(height: OrbitSpacing.lg),

                // PILLAR 5: EXTERNAL / PRIOR SUPERVISION EXPERIENCE (CRUD)
                _buildSectionHeader('5. External / Prior Institution Supervision Experience'),
                const SizedBox(height: 12),
                _buildExternalSupervisionManagementSection(),

                const SizedBox(height: OrbitSpacing.lg),

                // PILLAR 6: ACADEMIC INTEGRITY & GOVERNANCE
                _buildSectionHeader('6. Academic Integrity & Conflict of Interest Declaration'),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Checkbox(
                      value: _hasConflictDeclaration,
                      onChanged: (val) => setState(() => _hasConflictDeclaration = val ?? true),
                      activeColor: OrbitColors.blueHorizon,
                    ),
                    const Expanded(
                      child: Text(
                        'I confirm that I have disclosed any potential personal, financial, familial, or professional conflict of interest.',
                        style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                _buildTextField('Conflict Details / Recusal Notes (if any)', _conflictController, maxLines: 2),

                const SizedBox(height: OrbitSpacing.lg),

                // PILLAR 7: IDENTITY VERIFICATION (EXTERNAL ACADEMICS ONLY)
                if (_academicCategory.isExternal) ...[
                  _buildSectionHeader('7. External Academic Identity Verification (One-Time Onboarding)'),
                  const SizedBox(height: 12),
                  _buildIdentityVerificationCard(),
                  const SizedBox(height: OrbitSpacing.lg),
                ],

                // PILLAR 8: BANK & PAYMENT INFORMATION
                _buildSectionHeader('${_academicCategory.isExternal ? "8" : "7"}. Bank & Payment Information (Finance Remuneration)'),
                const SizedBox(height: 12),
                _buildBankDetailsSection(isNarrow),

                const SizedBox(height: OrbitSpacing.xl),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildSectionHeader(String title) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: const Color(0xFF0F2A4A).withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(4),
        border: const Border(left: BorderSide(color: Color(0xFF0F2A4A), width: 3)),
      ),
      child: Text(
        title,
        style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: Color(0xFF0F2A4A)),
      ),
    );
  }

  Widget _buildPhotoCard() {
    final hasBytes = _avatarBytes != null;
    final hasUrl = _avatarUrl != null && _avatarUrl!.isNotEmpty;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        borderRadius: OrbitSpacing.borderRadiusMd,
        border: Border.all(color: OrbitColors.border),
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 32,
            backgroundColor: const Color(0xFF0F2A4A),
            backgroundImage: hasBytes ? MemoryImage(_avatarBytes!) : (hasUrl ? NetworkImage(_avatarUrl!) as ImageProvider : null),
            child: (!hasBytes && !hasUrl)
                ? Text(
                    widget.initialProfile.personalTitle.isNotEmpty && widget.initialProfile.fullName.isNotEmpty
                        ? '${widget.initialProfile.fullName.split(' ').first[0]}${widget.initialProfile.fullName.split(' ').last[0]}'
                        : 'HI',
                    style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold),
                  )
                : null,
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Academic Profile Photo / Portrait', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                const SizedBox(height: 2),
                const Text('Select an official portrait (JPG/PNG, max 2MB) from your local computer for institutional records.', style: TextStyle(fontSize: 11.5, color: Color(0xFF64748B))),
                if (_avatarFileName != null) ...[
                  const SizedBox(height: 4),
                  Text('Selected File: $_avatarFileName', style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: OrbitColors.successText)),
                ],
                if (_photoErrorMessage != null) ...[
                  const SizedBox(height: 4),
                  Text(_photoErrorMessage!, style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: OrbitColors.critical)),
                ],
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    ElevatedButton.icon(
                      onPressed: _handlePhotoPick,
                      icon: const Icon(Icons.upload_file_rounded, size: 14),
                      label: const Text('Change Photo (Browse File)'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF0F2A4A),
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                        textStyle: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold),
                      ),
                    ),
                    if (hasBytes || hasUrl)
                      OutlinedButton.icon(
                        onPressed: () {
                          setState(() {
                            _avatarBytes = null;
                            _avatarUrl = null;
                            _avatarFileName = null;
                          });
                        },
                        icon: const Icon(Icons.delete_outline, size: 14),
                        label: const Text('Reset to Initials'),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: OrbitColors.critical,
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                          textStyle: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600),
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAcademicCategoryDropdown() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Academic Category', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: OrbitColors.textSecondary)),
        const SizedBox(height: 4),
        DropdownButtonFormField<AcademicCategory>(
          initialValue: _academicCategory,
          isExpanded: true,
          decoration: InputDecoration(
            contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            border: OutlineInputBorder(borderRadius: OrbitSpacing.borderRadiusSm),
          ),
          items: AcademicCategory.values.map((cat) {
            return DropdownMenuItem(
              value: cat,
              child: Text(cat.label, style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600), overflow: TextOverflow.ellipsis),
            );
          }).toList(),
          onChanged: (val) {
            if (val != null) setState(() => _academicCategory = val);
          },
        ),
      ],
    );
  }

  Widget _buildSalutationDropdown() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Official Title / Prefix', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: OrbitColors.textSecondary)),
        const SizedBox(height: 4),
        DropdownButtonFormField<String>(
          initialValue: _selectedSalutation,
          isExpanded: true,
          decoration: InputDecoration(
            contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            border: OutlineInputBorder(borderRadius: OrbitSpacing.borderRadiusSm),
          ),
          items: AcademicSalutationRegistry.standardSalutations.map((s) {
            return DropdownMenuItem(
              value: s,
              child: Text(s, style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600), overflow: TextOverflow.ellipsis),
            );
          }).toList(),
          onChanged: (val) {
            if (val != null) setState(() => _selectedSalutation = val);
          },
        ),
      ],
    );
  }

  Widget _buildRankDropdown() {
    const unverifiedRankValue = 'Academic rank pending authoritative confirmation';

    final rankOptions = <MapEntry<String, String>>[
      for (final rank in AcademicRank.values)
        MapEntry(rank.englishTitle, '${rank.englishTitle} (Max: ${rank.maxActiveSupervision})'),
    ];

    final isStandardRank = rankOptions.any((entry) => entry.key == _academicRank);
    if (!isStandardRank && _academicRank.isNotEmpty) {
      rankOptions.insert(
        0,
        const MapEntry(
          unverifiedRankValue,
          'Academic rank pending authoritative confirmation (Capacity Verification Required)',
        ),
      );
    }

    final seen = <String>{};
    final uniqueItems = <DropdownMenuItem<String>>[];
    for (final entry in rankOptions) {
      if (seen.add(entry.key)) {
        uniqueItems.add(
          DropdownMenuItem<String>(
            value: entry.key,
            child: Text(
              entry.value,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: entry.key == unverifiedRankValue ? OrbitColors.warning : OrbitColors.textPrimary,
              ),
              overflow: TextOverflow.ellipsis,
            ),
          ),
        );
      }
    }

    final selectedValue = uniqueItems.any((item) => item.value == _academicRank)
        ? _academicRank
        : (uniqueItems.isNotEmpty ? uniqueItems.first.value : null);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Academic Rank (MJPAU Capacity)',
          style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: OrbitColors.textSecondary),
        ),
        const SizedBox(height: 4),
        DropdownButtonFormField<String>(
          key: const Key('academic_profile_rank_dropdown'),
          initialValue: selectedValue,
          isExpanded: true,
          decoration: InputDecoration(
            contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            border: OutlineInputBorder(borderRadius: OrbitSpacing.borderRadiusSm),
          ),
          items: uniqueItems,
          onChanged: (val) {
            if (val != null) setState(() => _academicRank = val);
          },
        ),
      ],
    );
  }

  Widget _buildIdentityVerificationCard() {
    final doc = _stagedIdentityDoc;
    final isMalaysian = _academicCategory == AcademicCategory.externalMalaysian;
    final requiredDocLabel = isMalaysian ? 'Malaysian Identity Card (MyKad)' : 'International Passport';

    return Container(
      padding: const EdgeInsets.all(OrbitSpacing.md),
      decoration: BoxDecoration(
        color: const Color(0xFFF1F5F9),
        borderRadius: OrbitSpacing.borderRadiusMd,
        border: Border.all(color: OrbitColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(isMalaysian ? Icons.badge : Icons.travel_explore, size: 20, color: OrbitColors.blueHorizon),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'REQUIRED: Copy of $requiredDocLabel',
                  style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              if (doc != null) ...[
                const SizedBox(width: 8),
                OrbitBadge(
                  label: doc.status.label,
                  variant: doc.status == IdentityVerificationStatus.verified
                      ? OrbitBadgeVariant.success
                      : OrbitBadgeVariant.warning,
                ),
              ],
            ],
          ),
          const SizedBox(height: 6),
          Text(
            'External academics must upload a verified copy of their ${isMalaysian ? "MyKad" : "Passport"} for official identity audit and Finance honorarium processing.',
            style: const TextStyle(fontSize: 11.5, color: Color(0xFF475569)),
          ),
          const SizedBox(height: 10),
          if (doc != null) ...[
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(4),
                border: Border.all(color: OrbitColors.border),
              ),
              child: Row(
                children: [
                  const Icon(Icons.file_present_rounded, size: 18, color: OrbitColors.blueHorizon),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      '${doc.documentType} · ${doc.fileName}',
                      style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                    ),
                  ),
                  if (doc.isLocked)
                    const Text('Locked for Verification', style: TextStyle(fontSize: 11, color: OrbitColors.textMuted, fontWeight: FontWeight.bold))
                  else
                    IconButton(
                      icon: const Icon(Icons.close, size: 16, color: OrbitColors.critical),
                      tooltip: 'Remove',
                      onPressed: () => setState(() => _stagedIdentityDoc = null),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 8),
          ],
          if (doc == null || !doc.isLocked)
            ElevatedButton.icon(
              onPressed: () => _handleIdentityDocPick(requiredDocLabel),
              icon: const Icon(Icons.upload_file_outlined, size: 14),
              label: Text(doc == null ? 'Upload $requiredDocLabel' : 'Replace Uploaded Document'),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF0F2A4A),
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                textStyle: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.bold),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildBankDetailsSection(bool isNarrow) {
    // 1. Regular Internal OUM Academic: Salaried Employment Info
    if (!_academicCategory.requiresOrbitBankRegistration) {
      return Container(
        padding: const EdgeInsets.all(OrbitSpacing.md),
        decoration: BoxDecoration(
          color: const Color(0xFFF0FDF4),
          borderRadius: OrbitSpacing.borderRadiusMd,
          border: Border.all(color: const Color(0xFFBBF7D0)),
        ),
        child: const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.check_circle_outline, color: Color(0xFF16A34A), size: 18),
                SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Salaried OUM Employment Duty (No Bank Account Required)',
                    style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.bold, color: Color(0xFF15803D)),
                  ),
                ),
              ],
            ),
            SizedBox(height: 6),
            Text(
              'As a Regular Internal OUM Academic, remuneration is administered through monthly staff payroll. No separate bank account entry is required in ORBIT.',
              style: TextStyle(fontSize: 11.5, color: Color(0xFF166534)),
            ),
          ],
        ),
      );
    }

    if (_isBankLocked) {
      return Container(
        padding: const EdgeInsets.all(OrbitSpacing.md),
        decoration: BoxDecoration(
          color: const Color(0xFFFFFBEB),
          borderRadius: OrbitSpacing.borderRadiusMd,
          border: Border.all(color: const Color(0xFFFDE68A)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.lock_outline_rounded, color: Color(0xFFD97706), size: 18),
                const SizedBox(width: 8),
                const Expanded(
                  child: Text(
                    'REGISTERED BANK DETAILS (LOCKED)',
                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: Color(0xFF92400E)),
                  ),
                ),
                const SizedBox(width: 8),
                OrbitBadge(
                  label: _bankStatus.label,
                  variant: _bankStatus == BankVerificationStatus.verified
                      ? OrbitBadgeVariant.success
                      : OrbitBadgeVariant.warning,
                ),
              ],
            ),
            const SizedBox(height: 8),
            const Text(
              'Your registered bank account is locked under OUM Finance Governance. Direct overwriting is disabled to maintain audited payment records.',
              style: TextStyle(fontSize: 11.5, color: Color(0xFFB45309)),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Bank Name', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Color(0xFF92400E))),
                      Text(_selectedBankName, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700)),
                    ],
                  ),
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Account Number', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Color(0xFF92400E))),
                      Text(
                        _bankAccountNumberController.text.length > 4
                            ? '************${_bankAccountNumberController.text.substring(_bankAccountNumberController.text.length - 4)}'
                            : '************',
                        style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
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

    // Editable / New Registration Mode (Bank Type Gating: SWIFT/country/address only when Overseas Bank selected)
    final isOverseas = _selectedBankName == MalaysianBankRegistry.overseasBank;
    final isOther = _selectedBankName == MalaysianBankRegistry.otherMalaysianBank;

    return Container(
      padding: const EdgeInsets.all(OrbitSpacing.md),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        borderRadius: OrbitSpacing.borderRadiusMd,
        border: Border.all(color: OrbitColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.account_balance, size: 18, color: OrbitColors.blueHorizon),
              const SizedBox(width: 8),
              const Text('Initial Bank Account Registration', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700)),
              const Spacer(),
              const OrbitBadge(label: 'One-Time Entry', variant: OrbitBadgeVariant.info),
            ],
          ),
          const SizedBox(height: 6),
          const Text(
            'Enter your bank details accurately. Once submitted, this record will lock pending Finance Department verification.',
            style: TextStyle(fontSize: 11.5, color: Color(0xFF64748B)),
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            initialValue: _selectedBankName,
            isExpanded: true,
            decoration: InputDecoration(
              labelText: 'Select Bank',
              contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              border: OutlineInputBorder(borderRadius: OrbitSpacing.borderRadiusSm),
            ),
            items: MalaysianBankRegistry.majorBanks.map((b) {
              return DropdownMenuItem(value: b, child: Text(b, style: const TextStyle(fontSize: 12.5), overflow: TextOverflow.ellipsis));
            }).toList(),
            onChanged: (val) {
              if (val != null) setState(() => _selectedBankName = val);
            },
          ),
          if (isOverseas || isOther) ...[
            const SizedBox(height: 10),
            _buildTextField(isOverseas ? 'Overseas Bank Name' : 'Other Bank Name', _customBankNameController),
          ],
          if (isOverseas) ...[
            const SizedBox(height: 10),
            if (isNarrow) ...[
              _buildTextField('Bank Country', _bankCountryController),
              const SizedBox(height: 10),
              _buildTextField('SWIFT / BIC Code', _swiftCodeController),
              const SizedBox(height: 10),
              _buildTextField('Bank Address / Branch', _bankAddressController),
            ] else ...[
              Row(
                children: [
                  Expanded(child: _buildTextField('Bank Country', _bankCountryController)),
                  const SizedBox(width: OrbitSpacing.md),
                  Expanded(child: _buildTextField('SWIFT / BIC Code', _swiftCodeController)),
                ],
              ),
              const SizedBox(height: 10),
              _buildTextField('Bank Address / Branch', _bankAddressController),
            ],
          ],
          const SizedBox(height: 10),
          if (isNarrow) ...[
            _buildTextField('Account Holder Name', _bankAccountHolderController),
            const SizedBox(height: 10),
            _buildTextField('Bank Account Number', _bankAccountNumberController),
            const SizedBox(height: 10),
            _buildTextField('Tax Identification Number (if applicable)', _taxIdController),
          ] else ...[
            Row(
              children: [
                Expanded(flex: 3, child: _buildTextField('Account Holder Name', _bankAccountHolderController)),
                const SizedBox(width: OrbitSpacing.md),
                Expanded(flex: 3, child: _buildTextField('Bank Account Number', _bankAccountNumberController)),
                const SizedBox(width: OrbitSpacing.md),
                Expanded(flex: 2, child: _buildTextField('Tax Identification No.', _taxIdController)),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildTextField(String label, TextEditingController controller, {int maxLines = 1, bool isPrivate = false}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Flexible(
              child: Text(
                label,
                style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: OrbitColors.textMuted),
                overflow: TextOverflow.ellipsis,
              ),
            ),
            if (isPrivate) ...[
              const SizedBox(width: 4),
              const Icon(Icons.lock_outline, size: 12, color: OrbitColors.warningText),
            ],
          ],
        ),
        const SizedBox(height: 4),
        TextField(
          controller: controller,
          maxLines: maxLines,
          enableInteractiveSelection: true,
          style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
          decoration: InputDecoration(
            contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            border: OutlineInputBorder(
              borderRadius: OrbitSpacing.borderRadiusSm,
              borderSide: const BorderSide(color: OrbitColors.border),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: OrbitSpacing.borderRadiusSm,
              borderSide: const BorderSide(color: OrbitColors.border),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: OrbitSpacing.borderRadiusSm,
              borderSide: const BorderSide(color: OrbitColors.blueHorizon, width: 1.5),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildPublicationManagementSection() {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        borderRadius: OrbitSpacing.borderRadiusMd,
        border: Border.all(color: OrbitColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Row(
                  children: [
                    const Icon(Icons.article_outlined, size: 20, color: Color(0xFF0F2A4A)),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Text(
                        'Scholarly Publications (${_publications.length})',
                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Color(0xFF0F2A4A)),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ),
              ElevatedButton.icon(
                onPressed: () => _openPublicationForm(),
                icon: const Icon(Icons.add, size: 14),
                label: const Text('Add Publication'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF0F2A4A),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  textStyle: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          if (_publications.isEmpty)
            const Center(
              child: Padding(
                padding: EdgeInsets.symmetric(vertical: 16),
                child: Text('No publication records added yet. Click "+ Add Publication" to record scholarly works.',
                    style: TextStyle(fontSize: 12, color: OrbitColors.textMuted)),
              ),
            )
          else
            ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: _publications.length,
              separatorBuilder: (_, _) => const SizedBox(height: 8),
              itemBuilder: (context, idx) {
                final pub = _publications[idx];
                return Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(color: OrbitColors.border),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(pub.title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12.5)),
                            const SizedBox(height: 2),
                            Text('${pub.authors} (${pub.publicationYear}) · ${pub.venueName}',
                                style: const TextStyle(fontSize: 11.5, color: OrbitColors.textSecondary)),
                            const SizedBox(height: 4),
                            Wrap(
                              spacing: 6,
                              runSpacing: 4,
                              children: [
                                OrbitBadge(label: pub.indexingSource.label, variant: OrbitBadgeVariant.info),
                                if (pub.quartile != PublicationQuartile.notApplicable)
                                  OrbitBadge(label: 'Quartile: ${pub.quartile.label}', variant: OrbitBadgeVariant.success),
                                OrbitBadge(
                                  label: pub.verificationStatus.label,
                                  variant: pub.isVerified ? OrbitBadgeVariant.success : OrbitBadgeVariant.warning,
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton(
                            icon: const Icon(Icons.edit_outlined, size: 16, color: Color(0xFF0F2A4A)),
                            onPressed: () => _openPublicationForm(existing: pub, index: idx),
                            tooltip: 'Edit Publication',
                          ),
                          IconButton(
                            icon: const Icon(Icons.delete_outline, size: 16, color: OrbitColors.critical),
                            onPressed: () => setState(() => _publications.removeAt(idx)),
                            tooltip: 'Remove Publication',
                          ),
                        ],
                      ),
                    ],
                  ),
                );
              },
            ),
        ],
      ),
    );
  }

  void _openPublicationForm({AcademicPublicationRecord? existing, int? index}) {
    final isEditing = existing != null;
    final titleCtrl = TextEditingController(text: existing?.title ?? '');
    final authorsCtrl = TextEditingController(text: existing?.authors ?? _fullNameController.text.trim());
    final venueCtrl = TextEditingController(text: existing?.venueName ?? '');
    final yearCtrl = TextEditingController(text: (existing?.publicationYear ?? DateTime.now().year).toString());
    final doiCtrl = TextEditingController(text: existing?.doiOrUrl ?? '');
    PublicationType selectedType = existing?.publicationType ?? PublicationType.journalArticle;
    PublicationIndexingSource selectedIndexing = existing?.indexingSource ?? PublicationIndexingSource.scopus;
    PublicationQuartile selectedQuartile = existing?.quartile ?? PublicationQuartile.q1;
    PublicationVerificationStatus selectedStatus = existing?.verificationStatus ?? PublicationVerificationStatus.draft;

    showDialog(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: Text(isEditing ? 'Edit Publication Record' : 'Add Publication Record',
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
              content: SizedBox(
                width: 650,
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      TextField(
                        controller: titleCtrl,
                        decoration: const InputDecoration(labelText: 'Publication Title *', border: OutlineInputBorder(), isDense: true),
                      ),
                      const SizedBox(height: 10),
                      TextField(
                        controller: authorsCtrl,
                        decoration: const InputDecoration(labelText: 'Authors (e.g. Ibrahim, H., & Ahmad, S.) *', border: OutlineInputBorder(), isDense: true),
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(
                            flex: 3,
                            child: DropdownButtonFormField<PublicationType>(
                              initialValue: selectedType,
                              decoration: const InputDecoration(labelText: 'Publication Type', border: OutlineInputBorder(), isDense: true),
                              items: PublicationType.values
                                  .map((t) => DropdownMenuItem(value: t, child: Text(t.label)))
                                  .toList(),
                              onChanged: (v) {
                                if (v != null) setDialogState(() => selectedType = v);
                              },
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            flex: 2,
                            child: TextField(
                              controller: yearCtrl,
                              keyboardType: TextInputType.number,
                              decoration: const InputDecoration(labelText: 'Year *', border: OutlineInputBorder(), isDense: true),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      TextField(
                        controller: venueCtrl,
                        decoration: const InputDecoration(labelText: 'Venue / Journal / Publisher Name *', border: OutlineInputBorder(), isDense: true),
                      ),
                      const SizedBox(height: 10),
                      TextField(
                        controller: doiCtrl,
                        decoration: const InputDecoration(labelText: 'DOI / URL Reference', border: OutlineInputBorder(), isDense: true),
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(
                            child: DropdownButtonFormField<PublicationIndexingSource>(
                              initialValue: selectedIndexing,
                              decoration: const InputDecoration(labelText: 'Indexing Source', border: OutlineInputBorder(), isDense: true),
                              items: const [
                                DropdownMenuItem(value: PublicationIndexingSource.scopus, child: Text('Scopus')),
                                DropdownMenuItem(value: PublicationIndexingSource.wos, child: Text('Web of Science (WoS)')),
                                DropdownMenuItem(value: PublicationIndexingSource.mycite, child: Text('MyCite')),
                                DropdownMenuItem(value: PublicationIndexingSource.other, child: Text('Other Indexing Source')),
                                DropdownMenuItem(value: PublicationIndexingSource.notIndexed, child: Text('Not Indexed')),
                              ],
                              onChanged: (v) {
                                if (v != null) setDialogState(() => selectedIndexing = v);
                              },
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: DropdownButtonFormField<PublicationQuartile>(
                              initialValue: selectedQuartile,
                              decoration: const InputDecoration(labelText: 'Quartile', border: OutlineInputBorder(), isDense: true),
                              items: PublicationQuartile.values
                                  .map((q) => DropdownMenuItem(value: q, child: Text(q.label)))
                                  .toList(),
                              onChanged: (v) {
                                if (v != null) setDialogState(() => selectedQuartile = v);
                              },
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              actions: [
                TextButton(onPressed: () => Navigator.of(ctx).pop(), child: const Text('Cancel')),
                ElevatedButton(
                  onPressed: () {
                    final title = titleCtrl.text.trim();
                    final authors = authorsCtrl.text.trim();
                    final venue = venueCtrl.text.trim();
                    final year = int.tryParse(yearCtrl.text.trim()) ?? DateTime.now().year;

                    if (title.isEmpty || venue.isEmpty) return;

                    final rec = AcademicPublicationRecord(
                      id: existing?.id ?? 'PUB-${DateTime.now().millisecondsSinceEpoch}',
                      title: title,
                      authors: authors.isNotEmpty ? authors : _fullNameController.text.trim(),
                      publicationType: selectedType,
                      venueName: venue,
                      publicationYear: year,
                      doiOrUrl: doiCtrl.text.trim().isNotEmpty ? doiCtrl.text.trim() : null,
                      indexingSource: selectedIndexing,
                      quartile: selectedQuartile,
                      verificationStatus: selectedStatus,
                    );

                    setState(() {
                      if (isEditing && index != null) {
                        _publications[index] = rec;
                      } else {
                        _publications.add(rec);
                      }
                    });
                    Navigator.of(ctx).pop();
                  },
                  style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF0F2A4A), foregroundColor: Colors.white),
                  child: Text(isEditing ? 'Update Publication' : 'Add Publication'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  Widget _buildExternalSupervisionManagementSection() {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        borderRadius: OrbitSpacing.borderRadiusMd,
        border: Border.all(color: OrbitColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Row(
                  children: [
                    const Icon(Icons.history_edu_outlined, size: 20, color: Color(0xFF0F2A4A)),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Text(
                        'External / Previous Institution Supervision Experience (${_externalSupervisionRecords.length})',
                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Color(0xFF0F2A4A)),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ),
              ElevatedButton.icon(
                onPressed: () => _openExternalSupervisionForm(),
                icon: const Icon(Icons.add, size: 14),
                label: const Text('Add Experience'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF0F2A4A),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  textStyle: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          if (_externalSupervisionRecords.isEmpty)
            const Center(
              child: Padding(
                padding: EdgeInsets.symmetric(vertical: 16),
                child: Text('No external supervision experience declared. Click "+ Add Experience" to record prior experience.',
                    style: TextStyle(fontSize: 12, color: OrbitColors.textMuted)),
              ),
            )
          else
            ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: _externalSupervisionRecords.length,
              separatorBuilder: (_, _) => const SizedBox(height: 8),
              itemBuilder: (context, idx) {
                final rec = _externalSupervisionRecords[idx];
                return Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(color: OrbitColors.border),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('${rec.institutionName} (${rec.country})',
                                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12.5)),
                            const SizedBox(height: 2),
                            Text(
                              '${rec.programmeLevel.label} · ${rec.effectiveRoleLabel} · ${rec.candidateCount} Candidate(s) (${rec.status.label}) · ${rec.periodOrYear}',
                              style: const TextStyle(fontSize: 11.5, color: OrbitColors.textSecondary),
                            ),
                            if (rec.supportingEvidenceUrl != null && rec.supportingEvidenceUrl!.isNotEmpty)
                              Padding(
                                padding: const EdgeInsets.only(top: 2),
                                child: Text('Evidence: ${rec.supportingEvidenceUrl}',
                                    style: const TextStyle(fontSize: 11, color: OrbitColors.blueHorizon)),
                              ),
                            const SizedBox(height: 4),
                            OrbitBadge(
                              label: rec.verificationStatus.label,
                              variant: rec.isVerified ? OrbitBadgeVariant.success : OrbitBadgeVariant.warning,
                            ),
                          ],
                        ),
                      ),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton(
                            icon: const Icon(Icons.edit_outlined, size: 16, color: Color(0xFF0F2A4A)),
                            onPressed: () => _openExternalSupervisionForm(existing: rec, index: idx),
                            tooltip: 'Edit Experience',
                          ),
                          IconButton(
                            icon: const Icon(Icons.delete_outline, size: 16, color: OrbitColors.critical),
                            onPressed: () => setState(() => _externalSupervisionRecords.removeAt(idx)),
                            tooltip: 'Remove Experience',
                          ),
                        ],
                      ),
                    ],
                  ),
                );
              },
            ),
        ],
      ),
    );
  }

  void _openExternalSupervisionForm({ExternalSupervisionRecord? existing, int? index}) {
    final isEditing = existing != null;
    final instCtrl = TextEditingController(text: existing?.institutionName ?? '');
    final countryCtrl = TextEditingController(text: existing?.country ?? 'Malaysia');
    final countCtrl = TextEditingController(text: (existing?.candidateCount ?? 1).toString());
    final periodCtrl = TextEditingController(text: existing?.periodOrYear ?? '2020 - 2024');
    final evidenceCtrl = TextEditingController(text: existing?.supportingEvidenceUrl ?? '');
    final remarksCtrl = TextEditingController(text: existing?.remarks ?? '');
    final customRoleCtrl = TextEditingController(text: existing?.customRoleDescription ?? '');
    SupervisionProgrammeLevel selectedLevel = existing?.programmeLevel ?? SupervisionProgrammeLevel.doctoral;
    ExternalSupervisionRole selectedRole = existing?.role ?? ExternalSupervisionRole.mainSupervisor;
    SupervisionCandidatureStatus selectedStatus = existing?.status ?? SupervisionCandidatureStatus.completed;

    showDialog(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: Text(isEditing ? 'Edit External Supervision Experience' : 'Add External Supervision Experience',
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
              content: SizedBox(
                width: 650,
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            flex: 3,
                            child: TextField(
                              controller: instCtrl,
                              decoration: const InputDecoration(labelText: 'Institution Name *', border: OutlineInputBorder(), isDense: true),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            flex: 2,
                            child: TextField(
                              controller: countryCtrl,
                              decoration: const InputDecoration(labelText: 'Country *', border: OutlineInputBorder(), isDense: true),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(
                            child: DropdownButtonFormField<SupervisionProgrammeLevel>(
                              initialValue: selectedLevel,
                              decoration: const InputDecoration(labelText: 'Programme Level', border: OutlineInputBorder(), isDense: true),
                              items: SupervisionProgrammeLevel.values
                                  .map((l) => DropdownMenuItem(value: l, child: Text(l.label)))
                                  .toList(),
                              onChanged: (v) {
                                if (v != null) setDialogState(() => selectedLevel = v);
                              },
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: DropdownButtonFormField<ExternalSupervisionRole>(
                              initialValue: selectedRole,
                              decoration: const InputDecoration(labelText: 'Supervision Role', border: OutlineInputBorder(), isDense: true),
                              items: ExternalSupervisionRole.values
                                  .map((r) => DropdownMenuItem(value: r, child: Text(r.label)))
                                  .toList(),
                              onChanged: (v) {
                                if (v != null) setDialogState(() => selectedRole = v);
                              },
                            ),
                          ),
                        ],
                      ),
                      if (selectedRole == ExternalSupervisionRole.other) ...[
                        const SizedBox(height: 10),
                        TextField(
                          controller: customRoleCtrl,
                          decoration: const InputDecoration(labelText: 'Custom Role Description *', border: OutlineInputBorder(), isDense: true),
                        ),
                      ],
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(
                            child: DropdownButtonFormField<SupervisionCandidatureStatus>(
                              initialValue: selectedStatus,
                              decoration: const InputDecoration(labelText: 'Candidature Status', border: OutlineInputBorder(), isDense: true),
                              items: SupervisionCandidatureStatus.values
                                  .map((s) => DropdownMenuItem(value: s, child: Text(s.label)))
                                  .toList(),
                              onChanged: (v) {
                                if (v != null) setDialogState(() => selectedStatus = v);
                              },
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: TextField(
                              controller: countCtrl,
                              keyboardType: TextInputType.number,
                              decoration: const InputDecoration(labelText: 'Candidate Count *', border: OutlineInputBorder(), isDense: true),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: TextField(
                              controller: periodCtrl,
                              decoration: const InputDecoration(labelText: 'Period / Year (e.g. 2018-2023) *', border: OutlineInputBorder(), isDense: true),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      TextField(
                        controller: evidenceCtrl,
                        decoration: const InputDecoration(labelText: 'Supporting Evidence URL / Thesis Repository Link', border: OutlineInputBorder(), isDense: true),
                      ),
                      const SizedBox(height: 10),
                      TextField(
                        controller: remarksCtrl,
                        decoration: const InputDecoration(labelText: 'Remarks / Field of Research', border: OutlineInputBorder(), isDense: true),
                      ),
                    ],
                  ),
                ),
              ),
              actions: [
                TextButton(onPressed: () => Navigator.of(ctx).pop(), child: const Text('Cancel')),
                ElevatedButton(
                  onPressed: () {
                    final inst = instCtrl.text.trim();
                    final country = countryCtrl.text.trim();
                    final count = int.tryParse(countCtrl.text.trim()) ?? 1;
                    final period = periodCtrl.text.trim();

                    if (inst.isEmpty) return;

                    final rec = ExternalSupervisionRecord(
                      id: existing?.id ?? 'EXT-SUP-${DateTime.now().millisecondsSinceEpoch}',
                      institutionName: inst,
                      country: country.isNotEmpty ? country : 'Malaysia',
                      programmeLevel: selectedLevel,
                      role: selectedRole,
                      customRoleDescription: selectedRole == ExternalSupervisionRole.other ? customRoleCtrl.text.trim() : null,
                      status: selectedStatus,
                      candidateCount: count,
                      periodOrYear: period.isNotEmpty ? period : 'Completed',
                      supportingEvidenceUrl: evidenceCtrl.text.trim().isNotEmpty ? evidenceCtrl.text.trim() : null,
                      remarks: remarksCtrl.text.trim().isNotEmpty ? remarksCtrl.text.trim() : null,
                      verificationStatus: existing?.verificationStatus ?? SupervisionVerificationStatus.declared,
                      verifiedBy: existing?.verifiedBy,
                      verifiedAt: existing?.verifiedAt,
                    );

                    setState(() {
                      if (isEditing && index != null) {
                        _externalSupervisionRecords[index] = rec;
                      } else {
                        _externalSupervisionRecords.add(rec);
                      }
                    });
                    Navigator.of(ctx).pop();
                  },
                  style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF0F2A4A), foregroundColor: Colors.white),
                  child: Text(isEditing ? 'Update Experience' : 'Add Experience'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  Widget _buildAboutMeSection() {
    return Container(
      padding: const EdgeInsets.all(14),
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
                children: const [
                  Icon(Icons.person_pin_outlined, size: 20, color: Color(0xFF0F2A4A)),
                  SizedBox(width: 8),
                  Text(
                    'About Me / Professional Profile',
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Color(0xFF0F2A4A)),
                  ),
                ],
              ),
              OrbitBadge(
                label: _verificationStatus == ProfileVerificationStatus.verified
                    ? 'Verified & Discovery Visible'
                    : 'Pending Verification',
                variant: _verificationStatus == ProfileVerificationStatus.verified
                    ? OrbitBadgeVariant.success
                    : OrbitBadgeVariant.warning,
              ),
            ],
          ),
          const SizedBox(height: 6),
          const Text(
            'Describe your academic background, research interests, supervision strengths, and areas in which you can support postgraduate candidates.',
            style: TextStyle(fontSize: 12, color: Color(0xFF64748B)),
          ),
          const SizedBox(height: 10),
          TextField(
            key: const Key('academic_profile_about_me_field'),
            controller: _aboutMeController,
            maxLines: 5,
            maxLength: 1500,
            enableInteractiveSelection: true,
            onChanged: (_) => setState(() {}),
            style: const TextStyle(fontSize: 13, height: 1.4),
            decoration: InputDecoration(
              hintText: 'Enter your professional profile summary...',
              helperText: 'This pitch is visible to postgraduate candidates during supervisor discovery once verified.',
              contentPadding: const EdgeInsets.all(12),
              border: OutlineInputBorder(borderRadius: OrbitSpacing.borderRadiusSm),
              focusedBorder: const OutlineInputBorder(
                borderSide: BorderSide(color: OrbitColors.blueHorizon, width: 1.5),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildQualificationsSection(bool isNarrow) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        borderRadius: OrbitSpacing.borderRadiusMd,
        border: Border.all(color: OrbitColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.school_outlined, size: 20, color: Color(0xFF0F2A4A)),
              const SizedBox(width: 8),
              const Expanded(
                child: Text(
                  'Academic Qualifications',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Color(0xFF0F2A4A)),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          const Text(
            'Provide structured records for your Doctoral and Master’s qualifications. Fields may be left blank if no record exists.',
            style: TextStyle(fontSize: 11.5, color: Color(0xFF64748B)),
          ),
          const SizedBox(height: 14),

          // A. Doctoral Qualification
          Container(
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
                  children: [
                    const Icon(Icons.workspace_premium_outlined, size: 16, color: OrbitColors.blueHorizon),
                    const SizedBox(width: 6),
                    const Text('A. Doctoral Qualification', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12.5, color: Color(0xFF0F2A4A))),
                  ],
                ),
                const SizedBox(height: 10),
                if (isNarrow) ...[
                  _buildTextField('Qualification / Degree', _phdDegreeController),
                  const SizedBox(height: 8),
                  _buildTextField('Specialisation / Field', _phdFieldController),
                  const SizedBox(height: 8),
                  _buildTextField('Awarding Institution', _phdInstitutionController),
                  const SizedBox(height: 8),
                  _buildTextField('Year Awarded', _phdYearController),
                ] else ...[
                  Row(
                    children: [
                      Expanded(flex: 3, child: _buildTextField('Qualification / Degree', _phdDegreeController)),
                      const SizedBox(width: 10),
                      Expanded(flex: 3, child: _buildTextField('Specialisation / Field', _phdFieldController)),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(flex: 4, child: _buildTextField('Awarding Institution', _phdInstitutionController)),
                      const SizedBox(width: 10),
                      Expanded(flex: 2, child: _buildTextField('Year Awarded', _phdYearController)),
                    ],
                  ),
                ],
              ],
            ),
          ),

          const SizedBox(height: 12),

          // B. Master’s Qualification
          Container(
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
                  children: [
                    const Icon(Icons.school, size: 16, color: OrbitColors.blueHorizon),
                    const SizedBox(width: 6),
                    const Text('B. Master’s Qualification', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12.5, color: Color(0xFF0F2A4A))),
                  ],
                ),
                const SizedBox(height: 10),
                if (isNarrow) ...[
                  _buildTextField('Qualification / Degree', _masterDegreeController),
                  const SizedBox(height: 8),
                  _buildTextField('Specialisation / Field', _masterFieldController),
                  const SizedBox(height: 8),
                  _buildTextField('Awarding Institution', _masterInstitutionController),
                  const SizedBox(height: 8),
                  _buildTextField('Year Awarded', _masterYearController),
                ] else ...[
                  Row(
                    children: [
                      Expanded(flex: 3, child: _buildTextField('Qualification / Degree', _masterDegreeController)),
                      const SizedBox(width: 10),
                      Expanded(flex: 3, child: _buildTextField('Specialisation / Field', _masterFieldController)),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(flex: 4, child: _buildTextField('Awarding Institution', _masterInstitutionController)),
                      const SizedBox(width: 10),
                      Expanded(flex: 2, child: _buildTextField('Year Awarded', _masterYearController)),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAffiliateInstitutionsSection(bool isNarrow) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        borderRadius: OrbitSpacing.borderRadiusMd,
        border: Border.all(color: OrbitColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Row(
                  children: [
                    const Icon(Icons.account_balance_outlined, size: 20, color: Color(0xFF0F2A4A)),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Text(
                        'Affiliate Institutions (${_affiliateInstitutions.length})',
                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Color(0xFF0F2A4A)),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ),
              ElevatedButton.icon(
                onPressed: () => _openAffiliateInstitutionDialog(),
                icon: const Icon(Icons.add, size: 14),
                label: const Text('Add Affiliate Institution'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF0F2A4A),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  textStyle: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          const Text(
            'Primary affiliation: Open University Malaysia. External affiliate institutions with formal academic roles can be added below.',
            style: TextStyle(fontSize: 11.5, color: Color(0xFF64748B)),
          ),
          const SizedBox(height: 12),
          if (_affiliateInstitutions.isEmpty)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 12),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(6),
                border: Border.all(color: OrbitColors.border),
              ),
              child: const Center(
                child: Text(
                  'No verified affiliate institutions recorded.',
                  style: TextStyle(fontSize: 12, color: OrbitColors.textMuted, fontStyle: FontStyle.italic),
                ),
              ),
            )
          else
            ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: _affiliateInstitutions.length,
              separatorBuilder: (context, index) => const SizedBox(height: 8),
              itemBuilder: (context, idx) {
                final item = _affiliateInstitutions[idx];
                return Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(color: OrbitColors.border),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.business_outlined, size: 18, color: OrbitColors.blueHorizon),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(item.institutionName, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12.5)),
                            const SizedBox(height: 2),
                            Text(
                              item.periodOrYear != null && item.periodOrYear!.isNotEmpty
                                  ? '${item.relationshipOrRole} · ${item.periodOrYear}'
                                  : item.relationshipOrRole,
                              style: const TextStyle(fontSize: 11.5, color: Color(0xFF64748B)),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.edit_outlined, size: 16, color: Color(0xFF0F2A4A)),
                        tooltip: 'Edit Affiliate Institution',
                        onPressed: () => _openAffiliateInstitutionDialog(existing: item, index: idx),
                      ),
                      IconButton(
                        icon: const Icon(Icons.delete_outline, size: 16, color: OrbitColors.critical),
                        tooltip: 'Remove',
                        onPressed: () => setState(() => _affiliateInstitutions.removeAt(idx)),
                      ),
                    ],
                  ),
                );
              },
            ),
        ],
      ),
    );
  }

  void _openAffiliateInstitutionDialog({AffiliateInstitution? existing, int? index}) {
    final isEditing = existing != null;
    final nameCtrl = TextEditingController(text: existing?.institutionName ?? '');
    final roleCtrl = TextEditingController(text: existing?.relationshipOrRole ?? '');
    final periodCtrl = TextEditingController(text: existing?.periodOrYear ?? '');

    showDialog(
      context: context,
      builder: (ctx) {
        return AlertDialog(
          title: Text(isEditing ? 'Edit Affiliate Institution' : 'Add Affiliate Institution',
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
          content: SizedBox(
            width: 480,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: nameCtrl,
                  enableInteractiveSelection: true,
                  decoration: const InputDecoration(
                    labelText: 'Institution Name *',
                    hintText: 'e.g. Universiti Malaya',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: roleCtrl,
                  enableInteractiveSelection: true,
                  decoration: const InputDecoration(
                    labelText: 'Relationship / Role *',
                    hintText: 'e.g. Adjunct Professor, Visiting Fellow',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: periodCtrl,
                  enableInteractiveSelection: true,
                  decoration: const InputDecoration(
                    labelText: 'Start Year or Period (Optional)',
                    hintText: 'e.g. 2021 - Present or 2023',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () {
                final name = nameCtrl.text.trim();
                final role = roleCtrl.text.trim();
                if (name.isEmpty) return;

                final rec = AffiliateInstitution(
                  institutionName: name,
                  relationshipOrRole: role.isNotEmpty ? role : 'Affiliated Academic',
                  periodOrYear: periodCtrl.text.trim().isNotEmpty ? periodCtrl.text.trim() : null,
                  isVerified: existing?.isVerified ?? (_verificationStatus == ProfileVerificationStatus.verified),
                );

                setState(() {
                  if (isEditing && index != null) {
                    _affiliateInstitutions[index] = rec;
                  } else {
                    _affiliateInstitutions.add(rec);
                  }
                });
                Navigator.of(ctx).pop();
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF0F2A4A),
                foregroundColor: Colors.white,
              ),
              child: Text(isEditing ? 'Update Institution' : 'Add Institution'),
            ),
          ],
        );
      },
    );
  }
}
