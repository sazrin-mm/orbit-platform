import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../../design_system/orbit_colors.dart';
import '../../../../design_system/orbit_spacing.dart';
import '../../../../design_system/orbit_typography.dart';
import '../../../../shared/services/file_service/orbit_file_preview_modal.dart';
import '../../../../shared/services/file_service/orbit_file_service.dart';
import '../../../../shared/widgets/orbit_badge.dart';
import '../../../../shared/widgets/orbit_card.dart';
import '../../../../shared/widgets/orbit_ai_word_count_card.dart';
import '../../../../shared/widgets/orbit_window_modal.dart';
import '../../../applications/models/application_models.dart';
import '../../../applications/view_models/applications_view_model.dart';
import '../../../supervision/models/academic_report_forms.dart';
import '../../../supervision/views/widgets/pgr12_1_proposal_viewer_modal.dart';
import '../../../../canonical/services/proposal_payload_repository.dart';
import '../../models/candidate_models.dart' show ResearchWritingProgress;

/// Modal for Candidate submitting PGR12-1 - Proposal Defence Application.
///
/// LOCKED BUSINESS RULE:
/// TURNITIN IS NOT REQUIRED FOR PROPOSAL DEFENCE / PGR12-1.
class Pgr121SubmissionModal extends StatefulWidget {
  const Pgr121SubmissionModal({
    super.key,
    required this.viewModel,
    required this.candidateId,
    required this.candidateName,
    required this.candidateEmail,
    required this.programme,
    required this.faculty,
    required this.researchTitle,
    required this.supervisors,
    this.intake,
    this.initialActualWordCount,
    this.isReadOnly,
    this.resubmissionVersion = 1,
    this.applicationId,
  });

  final ApplicationsViewModel viewModel;
  final String candidateId;
  final String candidateName;
  final String candidateEmail;
  final String programme;
  final String faculty;
  final String researchTitle;
  final List<AcademicSupervisor> supervisors;
  final String? intake;
  final int? initialActualWordCount;
  final bool? isReadOnly;
  final int resubmissionVersion;
  final String? applicationId;

  static Future<void> show(
    BuildContext context, {
    required ApplicationsViewModel viewModel,
    required String candidateId,
    required String candidateName,
    required String candidateEmail,
    required String programme,
    required String faculty,
    required String researchTitle,
    required List<AcademicSupervisor> supervisors,
    String? intake,
    int? initialActualWordCount,
    bool? isReadOnly,
    int resubmissionVersion = 1,
    String? applicationId,
  }) {
    return showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => Pgr121SubmissionModal(
        viewModel: viewModel,
        candidateId: candidateId,
        candidateName: candidateName,
        candidateEmail: candidateEmail,
        programme: programme,
        faculty: faculty,
        researchTitle: researchTitle,
        supervisors: supervisors,
        intake: intake,
        initialActualWordCount: initialActualWordCount,
        isReadOnly: isReadOnly,
        resubmissionVersion: resubmissionVersion,
        applicationId: applicationId,
      ),
    );
  }

  @override
  State<Pgr121SubmissionModal> createState() => _Pgr121SubmissionModalState();
}

class _Pgr121SubmissionModalState extends State<Pgr121SubmissionModal> {
  late final TextEditingController _titleController;
  late final TextEditingController _actualWordCountController;

  OrbitPlatformFile? _proposalFile;
  String? _proposalLinkUrl;

  OrbitPlatformFile? _checklistFile;

  late List<ProposalFormattingChecklistItem> _checklistItems;

  bool _candidateDeclared = false;
  String? _errorMessage;

  bool get isReadOnly {
    if (widget.isReadOnly != null) return widget.isReadOnly!;
    if (_existingApp?.stage == ApplicationStage.supervisorVerification ||
        _existingApp?.stage == ApplicationStage.facultyReview ||
        _existingApp?.stage == ApplicationStage.oumgcVerification ||
        _existingApp?.stage == ApplicationStage.readyForPgc ||
        _existingApp?.stage == ApplicationStage.submittedToPgc) {
      return true;
    }
    return widget.viewModel.isPgr12_1CandidateReadOnly(
      widget.candidateId,
      applicationId: widget.applicationId,
    );
  }

  bool get _isSazrin =>
      widget.candidateId == 'CGS-2026-PROP' ||
      widget.candidateId == 'candidate_sazrin' ||
      widget.candidateId == 'CAND-SAZRIN-MOHD' ||
      widget.candidateName.toLowerCase().contains('sazrin') ||
      widget.applicationId == 'APP-2026-SAZRIN-PGR12-1';

  bool get _isAhmadRazak =>
      widget.candidateId == 'CGS-2023-8819' ||
      widget.candidateId == 'CGS-2021-4412' ||
      widget.candidateId == 'candidate_ahmad' ||
      widget.candidateName.toLowerCase().contains('ahmad razak') ||
      widget.applicationId == 'APP-2026-AHMAD-PGR12-1';

  String get _appId => _isSazrin
      ? 'APP-2026-SAZRIN-PGR12-1'
      : _isAhmadRazak
          ? (widget.applicationId ?? 'APP-2026-AHMAD-PGR12-1')
          : (widget.applicationId ?? 'APP-${widget.candidateId}-PGR12-1');

  String get _candId => _isSazrin
      ? 'CGS-2026-PROP'
      : _isAhmadRazak
          ? 'CGS-2023-8819'
          : widget.candidateId;

  ApplicationCase? get _existingApp {
    return widget.viewModel.applications.where(
          (a) =>
              (a.id == _appId || a.candidateId == _candId) &&
              a.applicationType == ApplicationType.pgr12_1ProposalDefence &&
              (widget.resubmissionVersion > 1
                  ? a.resubmissionVersion == widget.resubmissionVersion
                  : !a.isReturnedResubmission),
        ).firstOrNull ??
        widget.viewModel.applications.where(
          (a) =>
              (a.id == _appId || a.candidateId == _candId) &&
              a.applicationType == ApplicationType.pgr12_1ProposalDefence,
        ).firstOrNull;
  }

  @override
  void initState() {
    super.initState();
    final existingApp = _existingApp;
    final propDoc = existingApp?.documents
            .where((d) => d.name.toLowerCase().contains('proposal'))
            .firstOrNull ??
        existingApp?.documents.firstOrNull;
    final chkDoc = existingApp?.documents
        .where((d) =>
            d.name.toLowerCase().contains('checklist') ||
            d.name.toLowerCase().contains('format'))
        .firstOrNull;

    final isSazrin = widget.candidateId == 'CGS-2026-PROP' ||
        widget.candidateName.toLowerCase().contains('sazrin') ||
        widget.applicationId == 'APP-2026-SAZRIN-PGR12-1';
    final appId = isSazrin ? 'APP-2026-SAZRIN-PGR12-1' : (widget.applicationId ?? 'APP-${widget.candidateId}-PGR12-1');
    final candId = isSazrin ? 'CGS-2026-PROP' : widget.candidateId;
    final ver = widget.resubmissionVersion > 1 ? 'v${widget.resubmissionVersion}.0' : 'v1.0';

    // 1. Authoritative check: Check if genuine proposal file exists in ProposalPayloadRepository
    final storedResolution = ProposalPayloadRepository.resolveProposalDocument(
      applicationId: appId,
      candidateId: candId,
      documentVersion: ver,
    );
    if (storedResolution.file.bytes != null && storedResolution.file.bytes!.isNotEmpty) {
      _proposalFile = storedResolution.file;
    } else {
      // 2. Check draft documents in ViewModel
      final draftDocs = widget.viewModel.getCandidateDraftDocuments(candId, applicationId: appId);
      final draftProp = draftDocs?.where((d) => d.name.toLowerCase().contains('proposal')).firstOrNull ??
          draftDocs?.firstOrNull;
      if (draftProp != null) {
        final res = ProposalPayloadRepository.getProposalFileForCandidate(
          candId,
          applicationId: appId,
          documentVersion: ver,
          documentName: draftProp.name,
        );
        if (res.bytes != null && res.bytes!.isNotEmpty) {
          _proposalFile = res;
        } else if (res.name.isNotEmpty) {
          _proposalFile = res;
        }
      } else if (propDoc != null) {
        final res = ProposalPayloadRepository.getProposalFileForCandidate(
          candId,
          applicationId: existingApp?.id ?? appId,
          documentVersion: ver,
          documentName: propDoc.name,
        );
        if (res.bytes != null && res.bytes!.isNotEmpty) {
          _proposalFile = res;
        } else if (res.name.isNotEmpty) {
          _proposalFile = res;
        }
      }
      if (_proposalFile == null && propDoc != null) {
        _proposalFile = OrbitPlatformFile(
          name: propDoc.name,
          size: 1003170,
          extension: propDoc.fileType.toLowerCase(),
          mimeType: 'application/pdf',
        );
      }
    }

    if ((_proposalFile == null || _proposalFile!.bytes == null || _proposalFile!.bytes!.isEmpty) && isSazrin) {
      ProposalPayloadRepository.loadAuthoritativeProposalFromAsset(
        applicationId: appId,
        candidateId: candId,
        documentVersion: ver,
      ).then((loaded) {
        if (mounted && loaded != null && loaded.bytes != null && loaded.bytes!.isNotEmpty) {
          setState(() {
            _proposalFile = loaded;
          });
        }
      });
    }

    if (chkDoc != null) {
      _checklistFile = OrbitPlatformFile(
        name: chkDoc.name,
        size: 552960,
        extension: chkDoc.fileType.toLowerCase(),
      );
    }

    _titleController = TextEditingController(text: widget.researchTitle);

    final initialChecklist = existingApp?.proposalChecklist ??
        widget.viewModel.getProposalChecklist(_candId, applicationId: _appId);
    final bool isSubmittedApplication = isReadOnly ||
        (existingApp != null && existingApp.stage != ApplicationStage.draft);
    _checklistItems = initialChecklist
        .map((i) => i.copyWith(
              isCandidateCompliant: isSubmittedApplication ? true : i.isCandidateCompliant,
            ))
        .toList();

    _candidateDeclared = isSubmittedApplication
        ? true
        : (existingApp?.isCandidateDeclared ??
            widget.viewModel.getCandidatePgr12_1Declaration(_candId, applicationId: _appId));

    final draftCount = widget.viewModel.getCandidateDraftWordCount(_candId, ApplicationType.pgr12_1ProposalDefence);
    final initialCount = widget.initialActualWordCount ?? existingApp?.actualWordCount ?? draftCount;
    _actualWordCountController = TextEditingController(
      text: initialCount != null ? initialCount.toString() : '',
    );
    _actualWordCountController.addListener(() {
      final text = _actualWordCountController.text.trim();
      final count = int.tryParse(text);
      if (count == null || count <= 0) {
        final idx = _checklistItems.indexWhere((i) => i.number == 13);
        if (idx != -1 && _checklistItems[idx].isCandidateCompliant) {
          setState(() {
            _checklistItems[idx] = _checklistItems[idx].copyWith(isCandidateCompliant: false);
          });
          widget.viewModel.saveCandidateProposalChecklist(
            _candId,
            _checklistItems,
            applicationId: _appId,
          );
        }
      } else {
        final req = ResearchLengthPolicy.getRequirement(
          programme: widget.programme,
          stage: AcademicStage.proposal,
          intake: widget.intake,
        );
        final assessment = req.assess(count);
        if (assessment.isNonCompliant) {
          final idx = _checklistItems.indexWhere((i) => i.number == 13);
          if (idx != -1 && _checklistItems[idx].isCandidateCompliant) {
            setState(() {
              _checklistItems[idx] = _checklistItems[idx].copyWith(isCandidateCompliant: false);
            });
            widget.viewModel.saveCandidateProposalChecklist(
              _candId,
              _checklistItems,
              applicationId: _appId,
            );
          }
        }
      }
      if (mounted) setState(() {});
    });
  }

  void _toggleChecklistItem(int index, bool? val) {
    if (isReadOnly) return;
    final item = _checklistItems[index];
    final targetVal = val ?? false;
    if (item.number == 13 && targetVal) {
      final rawCount = _actualWordCountController.text.trim();
      final count = int.tryParse(rawCount);
      if (count == null || count <= 0) {
        setState(() {
          _checklistItems[index] = _checklistItems[index].copyWith(isCandidateCompliant: false);
          _errorMessage = 'Actual proposal word count must be entered before declaring Research Length compliance.';
        });
        return;
      }
      final req = ResearchLengthPolicy.getRequirement(
        programme: widget.programme,
        stage: AcademicStage.proposal,
        intake: widget.intake,
      );
      final assessment = req.assess(count);
      if (assessment.isNonCompliant) {
        setState(() {
          _checklistItems[index] = _checklistItems[index].copyWith(isCandidateCompliant: false);
          _errorMessage = 'Word count ($count words) is outside the required range (${req.formattedRange}). Correction warning displayed.';
        });
        return;
      }
    }
    setState(() {
      _checklistItems[index] = _checklistItems[index].copyWith(
        isCandidateCompliant: targetVal,
      );
      _errorMessage = null;
    });
    widget.viewModel.saveCandidateProposalChecklist(
      _candId,
      _checklistItems,
      applicationId: _appId,
    );
  }

  String _formatAssessmentLabel(ResearchLengthAssessment assessment) {
    switch (assessment) {
      case ResearchLengthAssessment.belowMinimum:
        return 'Below Prescribed Minimum';
      case ResearchLengthAssessment.aboveMaximum:
        return 'Above Prescribed Maximum';
      default:
        return assessment.label;
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _actualWordCountController.dispose();
    super.dispose();
  }

  int get _wordCount {
    final t = _titleController.text.trim();
    if (t.isEmpty) return 0;
    return t.split(RegExp(r'\s+')).length;
  }

  bool get _hasProposalManuscript =>
      _proposalFile != null || (_proposalLinkUrl != null && _proposalLinkUrl!.isNotEmpty);

  Future<void> _pickProposalFile() async {
    if (isReadOnly) return;
    final res = await OrbitFileService.pickDocument(
      allowedExtensions: ['pdf'],
    );
    if (res.isSuccess && res.file != null) {
      final picked = res.file!;
      if (picked.cleanExtension != 'pdf') {
        setState(() {
          _errorMessage = 'Research Proposal Manuscript must be a PDF document (.pdf). DOCX/DOC files are not accepted for PGR12-1.';
        });
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Research Proposal Manuscript must be a PDF document (.pdf).'),
              backgroundColor: OrbitColors.critical,
            ),
          );
        }
        return;
      }
      final appId = _appId;
      final candId = _candId;
      final ver = widget.resubmissionVersion > 1 ? 'v${widget.resubmissionVersion}.0' : 'v1.0';

      final hash = (picked.sha256Hash != null && picked.sha256Hash!.isNotEmpty)
          ? picked.sha256Hash!
          : (picked.bytes != null && picked.bytes!.isNotEmpty
              ? ProposalPayloadRepository.computeSha256(picked.bytes!)
              : '');
      final mime = picked.mimeType ?? 'application/pdf';

      final effectiveFile = picked.copyWith(
        mimeType: mime,
        sha256Hash: hash.isNotEmpty ? hash : null,
        candidateUploadSha256: hash.isNotEmpty ? hash : null,
        isSha256ParityVerified: hash.isNotEmpty,
      );

      // Persist to durable persistent storage under strict scoping:
      // APP-2026-SAZRIN-PGR12-1::CGS-2026-PROP::v1.0
      final persistSuccess = await ProposalPayloadRepository.persistScopedProposal(
        applicationId: appId,
        candidateId: candId,
        documentVersion: ver,
        file: effectiveFile,
        provenance: 'candidate_upload',
      );

      if (!persistSuccess) {
        setState(() {
          _errorMessage = 'Storage failure: Unable to persist proposal document to persistent storage (quota or write error). Upload was not saved.';
        });
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Storage error: Failed to save proposal file to persistent storage.'),
              backgroundColor: OrbitColors.critical,
            ),
          );
        }
        return;
      }
      ProposalPayloadRepository.storeProposalFile(candId, effectiveFile);
      ProposalPayloadRepository.storeProposalFile(effectiveFile.name, effectiveFile);

      setState(() {
        _proposalFile = effectiveFile;
        _proposalLinkUrl = null;
        _errorMessage = null;
      });

      // Update attachments in ViewModel immediately
      widget.viewModel.updateCandidatePgr12_1Attachments(
        candId,
        _buildDocuments(),
        applicationId: appId,
      );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Research Proposal attached: ${effectiveFile.name} (${effectiveFile.formattedSize})'),
            backgroundColor: OrbitColors.success,
          ),
        );
      }
    }
  }

  Future<void> _pickChecklistFile() async {
    final res = await OrbitFileService.pickDocument(
      allowedExtensions: ['pdf', 'doc', 'docx'],
    );
    if (res.isSuccess && res.file != null) {
      setState(() {
        _checklistFile = res.file;
        _errorMessage = null;
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Formatting Checklist attached: ${res.file!.name} (${res.file!.formattedSize})'),
            backgroundColor: OrbitColors.success,
          ),
        );
      }
    }
  }

  void _addGoogleDriveLinkDialog() {
    final urlCtrl = TextEditingController(text: 'https://drive.google.com/file/d/oum-proposal-manuscript-2026');
    showDialog(
      context: context,
      builder: (context) => Dialog(
        backgroundColor: Colors.transparent,
        child: Container(
          width: 480,
          padding: const EdgeInsets.all(OrbitSpacing.lg),
          decoration: BoxDecoration(
            color: OrbitColors.surface,
            borderRadius: OrbitSpacing.borderRadiusLg,
            border: Border.all(color: OrbitColors.border),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Add Google Drive / Document Link', style: OrbitTypography.sectionTitle()),
              const Divider(),
              const SizedBox(height: 8),
              Text('DOCUMENT LINK URL', style: OrbitTypography.tableHeader()),
              const SizedBox(height: 4),
              TextField(
                controller: urlCtrl,
                decoration: const InputDecoration(isDense: true, border: OutlineInputBorder()),
              ),
              const SizedBox(height: OrbitSpacing.lg),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: const Text('Cancel'),
                  ),
                  const SizedBox(width: OrbitSpacing.md),
                  ElevatedButton(
                    onPressed: () {
                      if (urlCtrl.text.trim().isNotEmpty) {
                        setState(() {
                          _proposalLinkUrl = urlCtrl.text.trim();
                          _proposalFile = OrbitPlatformFile(
                            name: 'Google Drive Proposal Document',
                            size: 0,
                            extension: 'gdoc',
                          );
                          _errorMessage = null;
                        });
                      }
                      Navigator.of(context).pop();
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: OrbitColors.blueHorizon,
                      foregroundColor: Colors.white,
                    ),
                    child: const Text('Attach Link'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  List<VersionedDocument> _buildDocuments() {
    final docs = <VersionedDocument>[];
    if (_proposalFile != null) {
      docs.add(
        VersionedDocument(
          id: 'DOC-${widget.candidateId}-PROP-01',
          name: _proposalFile!.name,
          version: widget.resubmissionVersion > 1 ? 'v${widget.resubmissionVersion}.0' : 'v1.0',
          fileType: (_proposalFile!.extension ?? 'pdf').toUpperCase(),
          uploadedBy: '${widget.candidateName} (Candidate)',
          uploadedDate: '10 Oct 2026',
          sizeBytesString: _proposalFile!.formattedSize,
          status: DocumentStatus.verified,
        ),
      );
    }
    if (_checklistFile != null) {
      docs.add(
        VersionedDocument(
          id: 'DOC-${widget.candidateId}-CHK-01',
          name: _checklistFile!.name,
          version: widget.resubmissionVersion > 1 ? 'v${widget.resubmissionVersion}.0' : 'v1.0',
          fileType: (_checklistFile!.extension ?? 'pdf').toUpperCase(),
          uploadedBy: '${widget.candidateName} (Candidate)',
          uploadedDate: '10 Oct 2026',
          sizeBytesString: _checklistFile!.formattedSize,
          status: DocumentStatus.verified,
        ),
      );
    }
    return docs;
  }

  void _saveDraft() {
    if (isReadOnly) return;
    final appId = _appId;
    final candId = _candId;
    final ver = widget.resubmissionVersion > 1 ? 'v${widget.resubmissionVersion}.0' : 'v1.0';

    if (_proposalFile != null) {
      final persistSuccess = ProposalPayloadRepository.persistScopedProposalSync(
        applicationId: appId,
        candidateId: candId,
        documentVersion: ver,
        file: _proposalFile!,
        provenance: 'candidate_upload',
      );
      if (!persistSuccess) {
        setState(() => _errorMessage = 'Storage failure: Unable to persist proposal document draft.');
        return;
      }
      widget.viewModel.updateCandidatePgr12_1Attachments(
        candId,
        _buildDocuments(),
        applicationId: appId,
      );
    }

    final rawText = _actualWordCountController.text.trim();
    final count = rawText.isNotEmpty ? int.tryParse(rawText) : null;
    try {
      widget.viewModel.saveCandidatePgr12_1Draft(
        candidateId: _candId,
        candidateName: widget.candidateName,
        candidateEmail: widget.candidateEmail,
        faculty: widget.faculty,
        programme: widget.programme,
        researchTitle: _titleController.text.trim().isNotEmpty
            ? _titleController.text.trim()
            : widget.researchTitle,
        supervisors: widget.supervisors,
        actualWordCount: count,
        isCandidateDeclared: _candidateDeclared,
        proposalChecklist: _checklistItems,
        documents: _buildDocuments(),
        resubmissionVersion: widget.resubmissionVersion,
        applicationId: _appId,
      );
      if (mounted) {
        Navigator.of(context).pop();
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Proposal Defence draft saved successfully.'),
            backgroundColor: OrbitColors.success,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() => _errorMessage = e.toString());
      }
    }
  }

  void _submit() {
    if (isReadOnly) return;
    final appId = _appId;
    final candId = _candId;

    // Prerequisite: Candidate must complete proposal writing progress to 100%
    final writingProgress = ResearchWritingProgress.progressForCandidate(candId);
    if (writingProgress.progressPercent < 100) {
      setState(() => _errorMessage = 'PGR12-1 Application Restricted: Candidate must complete and update proposal writing progress to 100% across Chapters 1–3 and formatting before submitting PGR12-1 (Current progress: ${writingProgress.progressPercent}%).');
      return;
    }

    final ver = widget.resubmissionVersion > 1 ? 'v${widget.resubmissionVersion}.0' : 'v1.0';

    // 1. Save attachment to authoritative storage BEFORE validation runs!
    if (_proposalFile != null) {
      final persistSuccess = ProposalPayloadRepository.persistScopedProposalSync(
        applicationId: appId,
        candidateId: candId,
        documentVersion: ver,
        file: _proposalFile!,
        provenance: 'candidate_upload',
      );
      if (!persistSuccess) {
        setState(() => _errorMessage = 'Storage failure: Unable to persist proposal document before submission.');
        return;
      }
      widget.viewModel.updateCandidatePgr12_1Attachments(
        candId,
        _buildDocuments(),
        applicationId: appId,
      );
    } else {
      // Re-hydrate from authoritative storage if present
      final storedResolution = ProposalPayloadRepository.resolveProposalDocument(
        applicationId: appId,
        candidateId: candId,
        documentVersion: ver,
      );
      if (storedResolution.file.bytes != null && storedResolution.file.bytes!.isNotEmpty) {
        _proposalFile = storedResolution.file;
        widget.viewModel.updateCandidatePgr12_1Attachments(
          candId,
          _buildDocuments(),
          applicationId: appId,
        );
      }
    }

    final title = _titleController.text.trim();
    if (title.isEmpty) {
      setState(() => _errorMessage = 'Research proposal title is required.');
      return;
    }
    if (_wordCount > 16) {
      setState(() => _errorMessage = 'Research title exceeds 16 words limit (currently $_wordCount words).');
      return;
    }
    final rawWordCount = _actualWordCountController.text.trim();
    if (rawWordCount.isEmpty) {
      setState(() => _errorMessage = 'Actual proposal word count is compulsory before submission.');
      return;
    }
    final actualWordCount = int.tryParse(rawWordCount);
    if (actualWordCount == null || actualWordCount <= 0) {
      setState(() => _errorMessage = 'Please enter a valid numeric Actual Word Count greater than zero.');
      return;
    }
    final req = ResearchLengthPolicy.getRequirement(
      programme: widget.programme,
      stage: AcademicStage.proposal,
      intake: widget.intake,
    );
    final assessment = req.assess(actualWordCount);
    if (assessment.isNonCompliant) {
      setState(() => _errorMessage = 'Word count ($actualWordCount words) is below compulsory minimum (30,000 words; reference range: ${req.formattedRange}).');
      return;
    }

    final hasPersistedAttachment = ProposalPayloadRepository.hasProposalBytes(
      candId,
      applicationId: appId,
      documentVersion: ver,
    );
    final hasManuscript = _proposalFile != null ||
        hasPersistedAttachment ||
        (_proposalLinkUrl != null && _proposalLinkUrl!.isNotEmpty);

    if (!hasManuscript) {
      setState(() => _errorMessage = 'Research Proposal Manuscript must be uploaded or linked.');
      return;
    }
    final incompleteMandatory = _checklistItems.where((i) => !i.isOptional && !i.isCandidateCompliant).toList();
    if (incompleteMandatory.isNotEmpty) {
      setState(() => _errorMessage = 'Please declare compliance for all mandatory formatting items (${incompleteMandatory.length} remaining).');
      return;
    }
    if (!_candidateDeclared) {
      setState(() => _errorMessage = 'Please complete the candidate declaration before submitting.');
      return;
    }

    final isFormattingAmendment = _existingApp?.stage == ApplicationStage.returnedForAction &&
        (_existingApp?.blockerReason?.toLowerCase().contains('formatting') == true ||
         _existingApp?.blockerReason?.toLowerCase().contains('amend') == true ||
         _existingApp?.blockerReason?.toLowerCase().contains('criteria') == true);

    if (isFormattingAmendment && _proposalFile != null) {
      try {
        widget.viewModel.submitAmendedManuscriptDirectToOumgc(
          _candId,
          applicationId: _appId,
          newFile: _proposalFile!,
        );
      } catch (e) {
        setState(() => _errorMessage = e.toString());
        return;
      }
      Navigator.of(context).pop();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Amended proposal manuscript submitted directly to OUMGC Admin for formatting verification. Supervisor and PD academic endorsements retained.',
          ),
          backgroundColor: OrbitColors.success,
        ),
      );
      return;
    }

    try {
      widget.viewModel.submitPgr12_1ProposalDefence(
        candidateId: _candId,
        candidateName: widget.candidateName,
        candidateEmail: widget.candidateEmail,
        faculty: widget.faculty,
        programme: widget.programme,
        researchTitle: title,
        supervisors: widget.supervisors,
        actualWordCount: actualWordCount,
        proposalChecklist: _checklistItems,
        documents: _buildDocuments(),
        resubmissionVersion: widget.resubmissionVersion,
        applicationId: _appId,
      );
    } catch (e) {
      setState(() => _errorMessage = e.toString());
      return;
    }

    Navigator.of(context).pop();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          widget.resubmissionVersion > 1
              ? 'Re-PD Application — Revision ${widget.resubmissionVersion} successfully submitted to Main Supervisor for readiness verification.'
              : 'PGR12-1 Proposal Defence Application successfully submitted to Main Supervisor for readiness endorsement.',
        ),
        backgroundColor: OrbitColors.success,
      ),
    );
  }

  String _getPgr12_1StatusDescription(ApplicationCase? app) {
    if (app == null) return 'PGR12-1 submitted — awaiting supervisor verification. Read-only.';
    switch (app.stage) {
      case ApplicationStage.readyForPgc:
        return 'PGR12-1 verified & Ready for PGC review. Read-only record.';
      case ApplicationStage.oumgcVerification:
        return 'PGR12-1 endorsed by Programme Director — awaiting OUMGC verification. Read-only.';
      case ApplicationStage.facultyReview:
        return 'PGR12-1 endorsed by Supervisor — awaiting Programme Director review. Read-only.';
      case ApplicationStage.supervisorVerification:
        return 'PGR12-1 submitted — awaiting supervisor verification. Read-only.';
      case ApplicationStage.approved:
        return 'PGR12-1 approved by PGC. Read-only record.';
      default:
        if (widget.viewModel.isPgr12_1PostEndorsement(app)) {
          return 'PGR12-1 endorsed by Programme Director — read-only.';
        }
        return 'PGR12-1 submitted. Read-only record.';
    }
  }

  @override
  Widget build(BuildContext context) {
    final isReadyForPgc = _existingApp?.stage == ApplicationStage.readyForPgc;
    final isFormattingAmendment = _existingApp?.stage == ApplicationStage.returnedForAction &&
        (_existingApp?.blockerReason?.toLowerCase().contains('formatting') == true ||
         _existingApp?.blockerReason?.toLowerCase().contains('amend') == true ||
         _existingApp?.blockerReason?.toLowerCase().contains('criteria') == true);
    return OrbitWindowModal(
      title: isReadOnly
          ? 'PGR12-1 — Submitted Proposal Defence Application (Read-Only)'
          : (widget.resubmissionVersion > 1
              ? 'PGR12-1 — Re-PD Application — Revision ${widget.resubmissionVersion}'
              : 'PGR12-1 — Proposal Defence Application'),
      subtitle: '${widget.candidateName} (${widget.candidateId}) · ${widget.programme}',
      titleIcon: Icons.assignment_outlined,
      versionBadge: widget.resubmissionVersion > 1
          ? 'Revision ${widget.resubmissionVersion}'
          : 'Doctoral V1',
      statusBadge: isReadOnly
          ? (_existingApp?.stage.label ?? 'Read-Only Record')
          : 'Proposal Stage',
      statusBadgeVariant: isReadyForPgc
          ? OrbitBadgeVariant.success
          : (isReadOnly ? OrbitBadgeVariant.neutral : OrbitBadgeVariant.info),
      normalMaxWidth: 880,
      normalMaxHeight: 860,
      body: ListView(
        padding: const EdgeInsets.all(OrbitSpacing.lg),
        children: [
          if (isReadOnly) ...[
            Container(
              key: const ValueKey('pgr12_1_post_pd_readonly_banner'),
              margin: const EdgeInsets.only(bottom: OrbitSpacing.md),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                color: const Color(0xFFF0FDF4),
                borderRadius: OrbitSpacing.borderRadiusMd,
                border: Border.all(color: const Color(0xFF16A34A).withValues(alpha: 0.4)),
              ),
              child: Row(
                children: [
                  const Icon(Icons.lock_rounded, color: Color(0xFF16A34A), size: 20),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      _getPgr12_1StatusDescription(_existingApp),
                      style: const TextStyle(
                        color: Color(0xFF14532D),
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  const OrbitBadge(
                    label: 'Read-Only Record',
                    variant: OrbitBadgeVariant.success,
                  ),
                ],
              ),
            ),
          ],
          if (!isReadOnly && isFormattingAmendment) ...[
            Container(
              margin: const EdgeInsets.only(bottom: OrbitSpacing.md),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFFEFF6FF),
                borderRadius: OrbitSpacing.borderRadiusMd,
                border: Border.all(color: const Color(0xFF93C5FD)),
              ),
              child: Row(
                children: [
                  const Icon(Icons.info_outline_rounded, color: Color(0xFF1D4ED8), size: 22),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Direct OUMGC Admin Re-Submission Protocol',
                          style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13, color: Color(0xFF1E40AF)),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Academic readiness has already been endorsed by your Main Supervisor and Programme Director. Deposit your amended manuscript meeting OUM formatting standards; your submission will route directly to OUMGC Admin for immediate clearance without repeating supervisor/PD approvals.',
                          style: const TextStyle(fontSize: 11.5, color: Color(0xFF1E3A8A)),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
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

          // 1. Research Proposal Title
          OrbitCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text('1. RESEARCH PROPOSAL TITLE', style: OrbitTypography.subsectionTitle()),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                      decoration: BoxDecoration(
                        color: _wordCount <= 16
                            ? OrbitColors.success.withValues(alpha: 0.1)
                            : OrbitColors.warning.withValues(alpha: 0.1),
                        borderRadius: OrbitSpacing.borderRadiusSm,
                      ),
                      child: Text(
                        'Word Count: $_wordCount words (Max 16)',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: _wordCount <= 16 ? OrbitColors.success : OrbitColors.warning,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: OrbitSpacing.sm),
                TextField(
                  controller: _titleController,
                  enabled: !isReadOnly,
                  readOnly: isReadOnly,
                  maxLines: 2,
                  onChanged: isReadOnly ? null : (_) => setState(() {}),
                  decoration: InputDecoration(
                    border: const OutlineInputBorder(),
                    isDense: true,
                    filled: isReadOnly,
                    fillColor: isReadOnly ? OrbitColors.surfaceSubdued : null,
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: OrbitSpacing.md),

          // 2. Supervisory Committee
          OrbitCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('2. SUPERVISORY COMMITTEE', style: OrbitTypography.subsectionTitle()),
                const SizedBox(height: OrbitSpacing.sm),
                ...widget.supervisors.map((s) => Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: Row(
                        children: [
                          OrbitBadge(
                            label: s.role,
                            variant: s.role.contains('Main')
                                ? OrbitBadgeVariant.primary
                                : OrbitBadgeVariant.secondary,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              '${s.name} (${s.displayInstitutionName})',
                              style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    )),
              ],
            ),
          ),

          const SizedBox(height: OrbitSpacing.md),

          // 3. Required Evidence Dossier
          OrbitCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text('3. PROPOSAL EVIDENCE DOSSIER', style: OrbitTypography.subsectionTitle()),
                    ),
                    const SizedBox(width: 8),
                    const OrbitBadge(
                      label: 'Proposal Stage',
                      variant: OrbitBadgeVariant.secondary,
                    ),
                  ],
                ),
                const SizedBox(height: OrbitSpacing.sm),

                // File 1: Research Proposal Manuscript
                Container(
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
                          const Icon(Icons.picture_as_pdf_rounded, color: OrbitColors.critical, size: 20),
                          const SizedBox(width: 8),
                          const Expanded(
                            child: Text(
                              'Research Proposal Manuscript (PDF)',
                              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
                            ),
                          ),
                          const SizedBox(width: 8),
                          if (_hasProposalManuscript)
                            if (_proposalFile?.bytes != null && _proposalFile!.bytes!.isNotEmpty)
                              const OrbitBadge(label: 'Attached', variant: OrbitBadgeVariant.success)
                            else
                              const OrbitBadge(label: 'Content Unavailable', variant: OrbitBadgeVariant.warning)
                          else
                            const OrbitBadge(label: 'Required', variant: OrbitBadgeVariant.critical),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Complete Chapters 1-3 with References formatted to APA 7th edition.',
                        style: OrbitTypography.bodySmall(color: OrbitColors.textMuted),
                      ),
                      const SizedBox(height: 8),
                      if (_hasProposalManuscript) ...[
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                          decoration: BoxDecoration(
                            color: OrbitColors.surface,
                            borderRadius: OrbitSpacing.borderRadiusSm,
                            border: Border.all(color: OrbitColors.border),
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      _proposalFile?.name ?? 'Proposal_Manuscript.pdf',
                                      style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 12.5),
                                    ),
                                    Text(
                                      _proposalLinkUrl != null
                                          ? _proposalLinkUrl!
                                          : (_proposalFile?.bytes != null && _proposalFile!.bytes!.isNotEmpty
                                              ? '${_proposalFile!.formattedSize} · PDF Document'
                                              : 'The submitted proposal file content is unavailable.'),
                                      style: TextStyle(
                                        fontSize: 11,
                                        color: (_proposalFile?.bytes != null && _proposalFile!.bytes!.isNotEmpty)
                                            ? OrbitColors.textMuted
                                            : OrbitColors.critical,
                                        fontWeight: (_proposalFile?.bytes != null && _proposalFile!.bytes!.isNotEmpty)
                                            ? FontWeight.normal
                                            : FontWeight.w600,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              if (_proposalFile != null)
                                TextButton.icon(
                                  onPressed: (_proposalFile?.bytes == null || _proposalFile!.bytes!.isEmpty)
                                      ? null
                                      : () => Pgr12_1ProposalViewerModal.show(
                                    context,
                                    candidateName: widget.candidateName,
                                    candidateId: _candId,
                                    applicationId: _appId,
                                    programme: widget.programme,
                                    faculty: widget.faculty,
                                    researchTitle: _titleController.text.trim().isNotEmpty
                                        ? _titleController.text.trim()
                                        : widget.researchTitle,
                                    documentName: _proposalFile!.name,
                                    documentSize: _proposalFile!.formattedSize,
                                    proposalFile: _proposalFile,
                                    applicationStage: _existingApp?.stage ?? ApplicationStage.draft,
                                    isReturnedResubmission: _existingApp?.isReturnedResubmission ?? (widget.resubmissionVersion > 1),
                                  ),
                                  icon: const Icon(Icons.visibility_outlined, size: 16),
                                  label: const Text('View'),
                                ),
                              if (!isReadOnly) ...[
                                TextButton.icon(
                                  onPressed: _pickProposalFile,
                                  icon: Icon(
                                    (_proposalFile?.bytes == null || _proposalFile!.bytes!.isEmpty)
                                        ? Icons.upload_file_rounded
                                        : Icons.change_circle_outlined,
                                    size: 16,
                                  ),
                                  label: Text(
                                    (_proposalFile?.bytes == null || _proposalFile!.bytes!.isEmpty)
                                        ? 'Upload File'
                                        : 'Replace',
                                  ),
                                ),
                                IconButton(
                                  icon: const Icon(Icons.delete_outline_rounded, size: 18, color: OrbitColors.critical),
                                  tooltip: 'Remove file',
                                  onPressed: () {
                                      final isSazrin = widget.candidateId == 'CGS-2026-PROP' ||
                                          widget.candidateName.toUpperCase().contains('SAZRIN');
                                      final appId = isSazrin ? 'APP-2026-SAZRIN-PGR12-1' : (widget.applicationId ?? 'APP-${widget.candidateId}-PGR12-1');
                                      final candId = isSazrin ? 'CGS-2026-PROP' : widget.candidateId;
                                      final ver = widget.resubmissionVersion > 1 ? 'v${widget.resubmissionVersion}.0' : 'v1.0';
                                      ProposalPayloadRepository.removeScopedProposal(
                                        applicationId: appId,
                                        candidateId: candId,
                                        documentVersion: ver,
                                      );
                                      setState(() {
                                        _proposalFile = null;
                                        _proposalLinkUrl = null;
                                      });
                                      widget.viewModel.updateCandidatePgr12_1Attachments(
                                        candId,
                                        _buildDocuments(),
                                        applicationId: appId,
                                      );
                                    },
                                  ),
                              ],
                            ],
                          ),
                        ),
                      ] else ...[
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                          decoration: BoxDecoration(
                            color: OrbitColors.surface,
                            borderRadius: OrbitSpacing.borderRadiusSm,
                            border: Border.all(color: OrbitColors.border),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'No proposal file uploaded',
                                style: TextStyle(fontSize: 12.5, color: OrbitColors.textMuted, fontStyle: FontStyle.italic),
                              ),
                              if (!isReadOnly) ...[
                                const SizedBox(height: 8),
                                Wrap(
                                  spacing: OrbitSpacing.sm,
                                  runSpacing: OrbitSpacing.xs,
                                  children: [
                                    ElevatedButton.icon(
                                      onPressed: _pickProposalFile,
                                      icon: const Icon(Icons.upload_file_rounded, size: 16),
                                      label: const Text('Upload Proposal (PDF)'),
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: OrbitColors.blueHorizon,
                                        foregroundColor: Colors.white,
                                      ),
                                    ),
                                    OutlinedButton.icon(
                                      onPressed: _addGoogleDriveLinkDialog,
                                      icon: const Icon(Icons.add_link_rounded, size: 16),
                                      label: const Text('Add Google Drive / Document Link'),
                                    ),
                                  ],
                                ),
                              ],
                            ],
                          ),
                        ),
                      ],
                    ],
                  ),
                ),

                const SizedBox(height: OrbitSpacing.md),

                // 2. Authoritative Digital Proposal Formatting Checklist (13 Items)
                Container(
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
                          const Icon(Icons.fact_check_outlined, color: OrbitColors.blueHorizon, size: 20),
                          const SizedBox(width: 8),
                          const Expanded(
                            child: Text(
                              'Digital Proposal Formatting Checklist (13 Authoritative Items)',
                              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
                            ),
                          ),
                          OrbitBadge(
                            label: '${_checklistItems.where((i) => i.isCandidateCompliant).length} / 13 Declared',
                            variant: _checklistItems.every((i) => i.isOptional || i.isCandidateCompliant)
                                ? OrbitBadgeVariant.success
                                : OrbitBadgeVariant.warning,
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Digitally verify compliance with OUM Proposal Guidelines (Chapters 1–3). Abstract and Appendices are recommended and non-blocking.',
                        style: OrbitTypography.bodySmall(color: OrbitColors.textMuted),
                      ),
                      const SizedBox(height: 12),
                      ..._checklistItems.asMap().entries.map((entry) {
                        final idx = entry.key;
                        final item = entry.value;
                        final isResearchLength = item.number == 13 || item.number == 10 || item.item.toLowerCase().contains('word count') || item.item.toLowerCase().contains('research length');
                        const academicStage = AcademicStage.proposal;
                        final policy = ResearchLengthPolicy.getRequirement(programme: widget.programme, stage: academicStage);
                        final rawCount = _actualWordCountController.text.trim();

                        return Container(
                          margin: const EdgeInsets.only(bottom: 8),
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: item.isCandidateCompliant ? OrbitColors.surface : Colors.grey.shade50,
                            borderRadius: OrbitSpacing.borderRadiusSm,
                            border: Border.all(
                              color: item.isCandidateCompliant ? OrbitColors.blueHorizon.withValues(alpha: 0.3) : OrbitColors.border,
                            ),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Checkbox(
                                    value: item.isCandidateCompliant,
                                    activeColor: OrbitColors.blueHorizon,
                                    onChanged: isReadOnly ? null : (val) => _toggleChecklistItem(idx, val),
                                    materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                                    visualDensity: VisualDensity.compact,
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Wrap(
                                          spacing: 8,
                                          crossAxisAlignment: WrapCrossAlignment.center,
                                          children: [
                                            Text(
                                              '${item.number}. ${item.item}',
                                              style: TextStyle(
                                                fontSize: 12.5,
                                                fontWeight: FontWeight.w700,
                                                color: item.isCandidateCompliant ? const Color(0xFF0F2A4A) : Colors.black87,
                                              ),
                                            ),
                                            if (isResearchLength)
                                              OrbitBadge(
                                                label: (rawCount.isEmpty || int.tryParse(rawCount) == null || int.tryParse(rawCount)! <= 0)
                                                    ? 'Pending Candidate Word Count'
                                                    : (policy.assess(int.tryParse(rawCount)).isCompliant
                                                        ? 'Compliant (Declared)'
                                                        : 'Correction Warning: ${_formatAssessmentLabel(policy.assess(int.tryParse(rawCount)))}'),
                                                variant: (rawCount.isEmpty || int.tryParse(rawCount) == null || int.tryParse(rawCount)! <= 0)
                                                    ? OrbitBadgeVariant.warning
                                                    : (policy.assess(int.tryParse(rawCount)).isCompliant
                                                        ? OrbitBadgeVariant.success
                                                        : OrbitBadgeVariant.warning),
                                              )
                                            else if (item.isOptional)
                                              const OrbitBadge(label: 'Recommended / Non-blocking', variant: OrbitBadgeVariant.neutral),
                                          ],
                                        ),
                                        const SizedBox(height: 3),
                                        Text(
                                          isResearchLength
                                              ? 'Complies with the specified word count limit for ${academicStage == AcademicStage.thesis ? "doctoral thesis" : "doctoral proposal defence"} as stipulated in OUM Research Guide (Policy Limit: ${policy.formattedRange}).'
                                              : item.specification,
                                          style: const TextStyle(fontSize: 11.5, color: OrbitColors.textSecondary),
                                        ),
                                        if (isResearchLength) ...[
                                          const SizedBox(height: 6),
                                          Container(
                                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                                            decoration: BoxDecoration(
                                              color: (rawCount.isEmpty || int.tryParse(rawCount) == null || int.tryParse(rawCount)! <= 0)
                                                  ? OrbitColors.warning.withValues(alpha: 0.08)
                                                  : (policy.assess(int.tryParse(rawCount)).isCompliant
                                                      ? OrbitColors.blueHorizon.withValues(alpha: 0.08)
                                                      : OrbitColors.warning.withValues(alpha: 0.08)),
                                              borderRadius: BorderRadius.circular(4),
                                              border: Border.all(
                                                color: (rawCount.isEmpty || int.tryParse(rawCount) == null || int.tryParse(rawCount)! <= 0)
                                                    ? OrbitColors.warning.withValues(alpha: 0.3)
                                                    : (policy.assess(int.tryParse(rawCount)).isCompliant
                                                        ? OrbitColors.blueHorizon.withValues(alpha: 0.3)
                                                        : OrbitColors.warning.withValues(alpha: 0.3)),
                                              ),
                                            ),
                                            child: Row(
                                              children: [
                                                Icon(
                                                  (rawCount.isEmpty || int.tryParse(rawCount) == null || int.tryParse(rawCount)! <= 0)
                                                      ? Icons.hourglass_empty_rounded
                                                      : (policy.assess(int.tryParse(rawCount)).isCompliant ? Icons.speed_rounded : Icons.warning_amber_rounded),
                                                  size: 14,
                                                  color: (rawCount.isEmpty || int.tryParse(rawCount) == null || int.tryParse(rawCount)! <= 0)
                                                      ? OrbitColors.warning
                                                      : (policy.assess(int.tryParse(rawCount)).isCompliant ? OrbitColors.blueHorizon : OrbitColors.warning),
                                                ),
                                                const SizedBox(width: 6),
                                                Expanded(
                                                  child: Text(
                                                    (rawCount.isEmpty || int.tryParse(rawCount) == null || int.tryParse(rawCount)! <= 0)
                                                        ? 'Pending Candidate Word Count · Policy Limit: ${policy.formattedRange}'
                                                        : (policy.assess(int.tryParse(rawCount)).isCompliant
                                                            ? 'Candidate Actual Word Count: $rawCount words · Policy Limit: ${policy.formattedRange}'
                                                            : 'Correction Warning: $rawCount words (${_formatAssessmentLabel(policy.assess(int.tryParse(rawCount)))} — Policy Limit: ${policy.formattedRange})'),
                                                    style: TextStyle(
                                                      fontSize: 11,
                                                      fontWeight: FontWeight.w600,
                                                      color: (rawCount.isEmpty || int.tryParse(rawCount) == null || int.tryParse(rawCount)! <= 0)
                                                          ? OrbitColors.warning
                                                          : (policy.assess(int.tryParse(rawCount)).isCompliant ? OrbitColors.blueHorizon : OrbitColors.warning),
                                                    ),
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                        ],
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        );
                      }),
                      const SizedBox(height: 8),
                      // Optional Supplemental Document (Legacy Attachment Support)
                      if (_checklistFile != null) ...[
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                          decoration: BoxDecoration(
                            color: OrbitColors.surface,
                            borderRadius: OrbitSpacing.borderRadiusSm,
                            border: Border.all(color: OrbitColors.border),
                          ),
                          child: Row(
                            children: [
                              const Icon(Icons.attach_file_rounded, size: 16, color: OrbitColors.textMuted),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text('Supplemental Checklist: ${_checklistFile!.name}', style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 12)),
                                    Text('${_checklistFile!.formattedSize} · Legacy / Optional Attachment', style: const TextStyle(fontSize: 10.5, color: OrbitColors.textMuted)),
                                  ],
                                ),
                              ),
                              TextButton(
                                onPressed: () => OrbitFilePreviewModal.show(context, file: _checklistFile!),
                                child: const Text('View', style: TextStyle(fontSize: 12)),
                              ),
                              if (!isReadOnly)
                                IconButton(
                                  icon: const Icon(Icons.delete_outline_rounded, size: 16, color: OrbitColors.critical),
                                  tooltip: 'Remove supplemental file',
                                  onPressed: () => setState(() => _checklistFile = null),
                                ),
                            ],
                          ),
                        ),
                      ] else if (!isReadOnly) ...[
                        OutlinedButton.icon(
                          onPressed: _pickChecklistFile,
                          icon: const Icon(Icons.attach_file_rounded, size: 14),
                          label: const Text('Attach Supplemental Checklist File (Optional)', style: TextStyle(fontSize: 11.5)),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: OrbitColors.textSecondary,
                            side: const BorderSide(color: OrbitColors.border),
                            visualDensity: VisualDensity.compact,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: OrbitSpacing.md),

          // 4. Manuscript Research Length & Actual Word Count
          Builder(
            builder: (context) {
              final req = ResearchLengthPolicy.getRequirement(
                programme: widget.programme,
                stage: AcademicStage.proposal,
                intake: widget.intake,
              );
              final rawCount = _actualWordCountController.text.trim();
              final enteredVal = rawCount.isNotEmpty ? int.tryParse(rawCount) : null;
              final assessment = req.assess(enteredVal);

              return OrbitCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text('4. PROPOSAL MANUSCRIPT WORD COUNT', style: OrbitTypography.subsectionTitle()),
                        ),
                        if (enteredVal != null && enteredVal > 0)
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                            decoration: BoxDecoration(
                              color: assessment.isCompliant
                                  ? OrbitColors.success.withValues(alpha: 0.1)
                                  : OrbitColors.warning.withValues(alpha: 0.1),
                              borderRadius: OrbitSpacing.borderRadiusSm,
                            ),
                            child: Text(
                              assessment.isCompliant
                                  ? 'Within Required Range'
                                  : 'Policy Mismatch: ${_formatAssessmentLabel(assessment)}',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                color: assessment.isCompliant ? OrbitColors.success : OrbitColors.warning,
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: OrbitSpacing.sm),
                    OrbitAiWordCountCard(
                      isProposal: true,
                      initialWordCount: enteredVal ?? 34400,
                      programme: widget.programme,
                      showApplyButton: !isReadOnly,
                      applyButtonLabel: 'Use AI Word Count (Chapters 1â€“3)',
                      onApplyWordCount: (count) {
                        setState(() {
                          _actualWordCountController.text = count.toString();
                        });
                      },
                    ),
                    Container(
                      padding: const EdgeInsets.all(OrbitSpacing.sm),
                      decoration: BoxDecoration(
                        color: OrbitColors.surfaceSubdued,
                        borderRadius: OrbitSpacing.borderRadiusSm,
                        border: Border.all(color: OrbitColors.border),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.info_outline, size: 18, color: OrbitColors.blueHorizon),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Required research length: ${req.formattedRange} (Compulsory minimum: 30,000 words; values above 35,000 allowed)',
                                  style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12.5),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  req.inclusionExclusionBasis,
                                  style: const TextStyle(color: OrbitColors.textMuted, fontSize: 11),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: OrbitSpacing.sm),
                    Text('Actual Word Count *', style: OrbitTypography.tableHeader()),
                    const SizedBox(height: 4),
                    TextField(
                      controller: _actualWordCountController,
                      keyboardType: TextInputType.number,
                      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                      enabled: !isReadOnly,
                      readOnly: isReadOnly,
                      onChanged: isReadOnly ? null : (_) => setState(() {}),
                      decoration: InputDecoration(
                        border: const OutlineInputBorder(),
                        isDense: true,
                        filled: isReadOnly,
                        fillColor: isReadOnly ? OrbitColors.surfaceSubdued : null,
                        hintText: 'Enter actual proposal manuscript word count (e.g. 35000)',
                        suffixText: 'words',
                      ),
                    ),
                    if (enteredVal != null && enteredVal > 0 && assessment.isNonCompliant) ...[
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          const Icon(Icons.warning_amber_rounded, size: 16, color: OrbitColors.warning),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              'Policy Mismatch: Manuscript length is ${assessment.label.toLowerCase()} (${req.formattedRange}). Factual value will be preserved and flagged for supervisor review.',
                              style: const TextStyle(color: OrbitColors.warning, fontSize: 11.5, fontWeight: FontWeight.w600),
                            ),
                          ),
                        ],
                      ),
                    ] else if (enteredVal != null && enteredVal > 0 && assessment.isCompliant) ...[
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          const Icon(Icons.check_circle_outline, size: 16, color: OrbitColors.success),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              enteredVal > req.max
                                  ? 'Compliant: Actual word count ($enteredVal words) meets compulsory minimum (30,000 words; reference range: ${req.formattedRange}).'
                                  : 'Compliant: Actual word count is within required research length (${req.formattedRange}).',
                              style: const TextStyle(color: OrbitColors.success, fontSize: 11.5, fontWeight: FontWeight.w600),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              );
            },
          ),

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
                  key: const ValueKey('pgr12_1_candidate_declaration_checkbox'),
                  value: _candidateDeclared,
                  onChanged: isReadOnly
                      ? null
                      : (v) {
                          final declared = v ?? false;
                          setState(() => _candidateDeclared = declared);
                          widget.viewModel.saveCandidatePgr12_1Declaration(
                            _candId,
                            declared,
                            applicationId: _appId,
                          );
                        },
                ),
                const SizedBox(width: 8),
                const Expanded(
                  child: Text(
                    'I hereby declare that the research proposal manuscript is my original work and submitted to my Main Supervisor for Proposal Defence readiness verification.',
                    style: TextStyle(fontSize: 12, height: 1.3),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
      footer: Padding(
        padding: const EdgeInsets.all(12),
        child: SizedBox(
          width: double.infinity,
          child: Wrap(
            alignment: WrapAlignment.end,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 8,
            runSpacing: 8,
            children: [
              if (isReadOnly) ...[
                OutlinedButton.icon(
                  key: const ValueKey('view_submitted_proposal_button'),
                  onPressed: () {
                    final propName = _proposalFile?.name ?? 'Proposal for PD_Sazrin Bin Mohd.pdf';
                    final propSize = _proposalFile?.formattedSize;
                    Pgr12_1ProposalViewerModal.show(
                      context,
                      candidateName: widget.candidateName,
                      candidateId: _candId,
                      applicationId: _appId,
                      programme: widget.programme,
                      faculty: widget.faculty,
                      researchTitle: _titleController.text.trim().isNotEmpty
                          ? _titleController.text.trim()
                          : widget.researchTitle,
                      documentName: propName,
                      documentSize: propSize,
                      proposalFile: _proposalFile,
                      applicationStage: _existingApp?.stage ?? ApplicationStage.supervisorVerification,
                      isReturnedResubmission: _existingApp?.isReturnedResubmission ?? (widget.resubmissionVersion > 1),
                    );
                  },
                  icon: const Icon(Icons.picture_as_pdf_outlined, size: 16),
                  label: const Text('View Submitted Proposal'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: OrbitColors.blueHorizon,
                    side: const BorderSide(color: OrbitColors.blueHorizon),
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  ),
                ),
                const SizedBox(width: 8),
                ElevatedButton(
                  key: const ValueKey('view_submitted_pgr12_1_close_button'),
                  onPressed: () => Navigator.of(context).pop(),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: OrbitColors.blueHorizon,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                  ),
                  child: const Text('Close'),
                ),
              ] else ...[
                TextButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: const Text('Cancel'),
                ),
                OutlinedButton.icon(
                  onPressed: _saveDraft,
                  icon: const Icon(Icons.save_outlined, size: 16),
                  label: const Text('Save Draft'),
                ),
                ElevatedButton.icon(
                  onPressed: _submit,
                  icon: const Icon(Icons.send_rounded, size: 16),
                  label: Text(
                    isFormattingAmendment
                        ? 'Submit Amended Manuscript Directly to OUMGC Admin'
                        : 'Submit for Supervisor Endorsement',
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: isFormattingAmendment ? const Color(0xFF16A34A) : OrbitColors.blueHorizon,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
