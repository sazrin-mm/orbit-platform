import '../../auth/doctoral_workspace.dart';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import '../../supervision/views/widgets/synthetic_supervision_panel.dart';
import '../../../design_system/orbit_colors.dart';
import '../../../design_system/orbit_spacing.dart';
import '../../../design_system/orbit_typography.dart';
import '../../../shared/services/file_service/orbit_file_service.dart';
import '../../../shared/widgets/orbit_badge.dart';
import '../../../shared/widgets/orbit_card.dart';
import '../../applications/view_models/applications_view_model.dart';
import '../models/candidate_models.dart';
import 'widgets/group_discussion_modal.dart';
import 'widgets/group_thread_modal.dart';
import 'widgets/individual_discussion_modal.dart';
import 'widgets/individual_thread_modal.dart';
import 'widgets/meeting_calendar_modal.dart';
import 'widgets/orbit_emoji_widgets.dart';
import 'widgets/pgr01_submission_modal.dart';
import 'widgets/progress_update_modal.dart';
import 'widgets/supervisor_discovery_modal.dart';
import '../../supervision/views/widgets/supervision_video_call_modal.dart';

/// Candidate Supervision Workspace for ORBIT V1.
///
/// Houses two distinct collaboration environments for candidates with approved supervisory committees:
/// 1. Individual Supervision Workspace (Candidate + Main Supervisor + Co-Supervisor)
///    - PGR03 Structured Research Writing Progress Card (30/30/30/10 Breakdown)
///    - Private Discussion Feed with [Start New Discussion], WhatsApp-style Reply & Emoji Reactions
///    - Draft Submission Tray (Proposal/Thesis drafts & feedback)
///    - Link Sharing (Google Drive / Docs)
///    - Interactive Supervision Meeting Calendar & Scheduling
/// 2. Supervisor Group (Main Supervisor — Supervision Group cohort)
///    - Stage-aware supervisee docket (Proposal Development Stage vs Thesis / Viva Stage)
///    - Common Discussion Forum with [Start New Discussion], Thread cards, [View Thread], [Reply], and Reactions
///
/// For Pre-Research / Unassigned Candidates (e.g. Nur Aisyah):
/// Renders a lifecycle-aware Pre-Supervision state indicating that the supervisory committee is not yet appointed,
/// providing direct action to submit PGR01 Supervisor Nomination or Browse Academic Directory, while suppressing
/// all active supervision workspace features.
class CandidateSupervisionView extends StatefulWidget {
  const CandidateSupervisionView({
    super.key,
    required this.viewModel,
    this.syntheticSupervision,
    this.candidateName = 'Ahmad Razak Bin Ismail',
    this.candidateId = 'CGS-2023-8819',
    this.candidateStage = 'Proposal Development Stage',
    this.hasSupervisoryCommittee,
    this.mainSupervisor = 'Prof. Dr. Hamzah Ibrahim',
    this.coSupervisor = 'Assoc. Prof. Dr. Noraini Ahmad',
    this.onNavigateToRoute,
  });

  final ApplicationsViewModel viewModel;
  final SyntheticSupervisionSession? syntheticSupervision;
  final String candidateName;
  final String candidateId;
  final String candidateStage;
  final bool? hasSupervisoryCommittee;
  final String? mainSupervisor;
  final String? coSupervisor;
  final ValueChanged<String>? onNavigateToRoute;

  @override
  State<CandidateSupervisionView> createState() => _CandidateSupervisionViewState();
}

class _CandidateSupervisionViewState extends State<CandidateSupervisionView>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;

  late bool _hasCommittee;
  late String _effectiveMainSupervisor;
  late String _effectiveCoSupervisor;
  late String _effectiveGroupName;
  ResearchWritingProgress? _effectiveProgress;

  late List<IndividualSupervisionThread> _individualThreads;
  late List<SupervisorGroupPost> _groupPosts;
  late List<SupervisionDraftSubmission> _drafts;
  late List<SupervisionMeetingProposal> _meetings;
  late List<Map<String, String>> _sharedLinks;

  void _initSupervisionState() {
    final ctx = CandidateSupervisionContext.contextForCandidate(
      candidateId: widget.candidateId,
      candidateName: widget.candidateName,
      candidateStage: widget.candidateStage,
      hasSupervisoryCommittee: widget.hasSupervisoryCommittee,
      mainSupervisor: widget.mainSupervisor,
      coSupervisor: widget.coSupervisor,
    );
    _hasCommittee = ctx.hasSupervisoryCommittee;
    _effectiveMainSupervisor = ctx.mainSupervisor ?? (widget.mainSupervisor ?? '');
    _effectiveCoSupervisor = ctx.coSupervisor ?? (widget.coSupervisor ?? '');
    _effectiveGroupName = ctx.supervisorGroupName ?? '$_effectiveMainSupervisor — Supervision Group';
    _effectiveProgress = ctx.progress;
    _individualThreads = ctx.individualThreads;
    _groupPosts = ctx.groupPosts;
    _drafts = ctx.drafts;
    _meetings = ctx.meetings;
    _sharedLinks = ctx.sharedLinks;
  }

  @override
  void initState() {
    super.initState();
    _initSupervisionState();
    _tabController = TabController(length: 2, vsync: this);
    _tabController.addListener(() {
      if (mounted) setState(() {});
    });
  }

  @override
  void didUpdateWidget(covariant CandidateSupervisionView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.candidateId != widget.candidateId ||
        oldWidget.candidateName != widget.candidateName ||
        oldWidget.candidateStage != widget.candidateStage ||
        oldWidget.hasSupervisoryCommittee != widget.hasSupervisoryCommittee ||
        oldWidget.mainSupervisor != widget.mainSupervisor ||
        oldWidget.coSupervisor != widget.coSupervisor) {
      _initSupervisionState();
      if (mounted) setState(() {});
    }
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  void _openStartNewIndividualDiscussionModal() {
    IndividualDiscussionModal.show(
      context,
      mainSupervisor: _effectiveMainSupervisor,
      coSupervisor: _effectiveCoSupervisor,
      candidateName: widget.candidateName,
      onThreadCreated: (newThread) {
        setState(() {
          _individualThreads.insert(0, newThread);
        });
      },
    );
  }

  void _openIndividualThreadModal(IndividualSupervisionThread thread) {
    IndividualThreadModal.show(
      context,
      thread: thread,
      candidateName: widget.candidateName,
      mainSupervisor: _effectiveMainSupervisor,
      coSupervisor: _effectiveCoSupervisor,
      onThreadUpdated: (updatedThread) {
        setState(() {
          final idx = _individualThreads.indexWhere((t) => t.id == updatedThread.id);
          if (idx != -1) {
            _individualThreads[idx] = updatedThread;
          }
        });
      },
    );
  }

  void _toggleIndividualThreadReaction(IndividualSupervisionThread thread, String emoji) {
    setState(() {
      final idx = _individualThreads.indexWhere((t) => t.id == thread.id);
      if (idx != -1 && thread.messages.isNotEmpty) {
        final firstMsg = thread.messages.first;
        final currentReactions = Map<String, int>.from(firstMsg.reactions);
        final count = currentReactions[emoji] ?? 0;
        currentReactions[emoji] = count + 1;
        final updatedMessages = [
          firstMsg.copyWith(reactions: currentReactions),
          ...thread.messages.skip(1),
        ];
        _individualThreads[idx] = thread.copyWith(messages: updatedMessages);
      }
    });
  }

  void _openRequestMeetingModal() {
    MeetingCalendarModal.show(
      context,
      mainSupervisor: _effectiveMainSupervisor,
      coSupervisor: _effectiveCoSupervisor,
      candidateName: widget.candidateName,
      existingMeetings: _meetings,
      onMeetingRequested: (newMeeting) {
        setState(() {
          _meetings.insert(0, newMeeting);
        });
      },
    );
  }

  void _openNewDiscussionModal() {
    GroupDiscussionModal.show(
      context,
      mainSupervisor: _effectiveMainSupervisor,
      candidateName: widget.candidateName,
      candidateStage: widget.candidateStage,
      onPostCreated: (newPost) {
        setState(() {
          _groupPosts.insert(0, newPost);
        });
      },
    );
  }

  void _openThreadModal(SupervisorGroupPost post) {
    GroupThreadModal.show(
      context,
      post: post,
      candidateName: widget.candidateName,
      onReplyAdded: (newReply) {
        setState(() {
          final idx = _groupPosts.indexWhere((p) => p.id == post.id);
          if (idx != -1) {
            final existing = _groupPosts[idx];
            _groupPosts[idx] = existing.copyWith(
              replies: [...existing.replies, newReply],
            );
          }
        });
      },
      onPostUpdated: (updatedPost) {
        setState(() {
          final idx = _groupPosts.indexWhere((p) => p.id == updatedPost.id);
          if (idx != -1) {
            _groupPosts[idx] = updatedPost;
          }
        });
      },
    );
  }

  void _toggleGroupPostReaction(SupervisorGroupPost post, String emoji) {
    setState(() {
      final idx = _groupPosts.indexWhere((p) => p.id == post.id);
      if (idx != -1) {
        final existing = _groupPosts[idx];
        final currentReactions = Map<String, int>.from(existing.reactions);
        final current = currentReactions[emoji] ?? 0;
        currentReactions[emoji] = current + 1;
        _groupPosts[idx] = existing.copyWith(reactions: currentReactions);
      }
    });
  }

  void _openPgr01NominationModal() {
    Pgr01SubmissionModal.show(
      context,
      viewModel: widget.viewModel,
      candidateId: widget.candidateId,
      candidateName: widget.candidateName,
      candidateEmail: '${widget.candidateId.toLowerCase()}@oum.edu.my',
      programme: 'Doctor of Philosophy (Business Administration)',
      faculty: 'Faculty of Business and Management',
    );
  }

  void _openSupervisorDiscoveryModal() {
    SupervisorDiscoveryModal.show(
      context,
      onSupervisorSelected: (profile, role) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Selected ${profile.name} for nomination consideration.'),
            backgroundColor: OrbitColors.blueHorizon,
          ),
        );
      },
    );
  }

  void _uploadDraftDialog() {
    final titleCtrl = TextEditingController(text: 'Research Proposal Chapters 1-3 (Draft)');
    OrbitPlatformFile? pickedDraftFile;
    String? uploadError;

    showDialog(
      context: context,
      builder: (dialogCtx) => StatefulBuilder(
        builder: (context, setModalState) {
          final bool canUpload = pickedDraftFile != null && titleCtrl.text.trim().isNotEmpty;

          return Dialog(
            backgroundColor: Colors.transparent,
            child: Container(
              width: 540,
              padding: const EdgeInsets.all(OrbitSpacing.lg),
              decoration: BoxDecoration(
                color: OrbitColors.surface,
                borderRadius: OrbitSpacing.borderRadiusLg,
                border: Border.all(color: OrbitColors.border),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.12),
                    blurRadius: 20,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.upload_file_rounded, color: OrbitColors.blueHorizon, size: 22),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Upload Draft into Submission Tray',
                          style: OrbitTypography.sectionTitle(),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.close_rounded),
                        onPressed: () => Navigator.of(dialogCtx).pop(),
                      ),
                    ],
                  ),
                  const Divider(),
                  const SizedBox(height: 8),

                  if (uploadError != null) ...[
                    Container(
                      padding: const EdgeInsets.all(10),
                      margin: const EdgeInsets.only(bottom: 12),
                      decoration: BoxDecoration(
                        color: OrbitColors.critical.withValues(alpha: 0.1),
                        borderRadius: OrbitSpacing.borderRadiusSm,
                        border: Border.all(color: OrbitColors.critical.withValues(alpha: 0.3)),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.error_outline_rounded, color: OrbitColors.critical, size: 18),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              uploadError!,
                              style: const TextStyle(color: OrbitColors.critical, fontSize: 12),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],

                  Text('DRAFT TITLE / DESCRIPTION', style: OrbitTypography.tableHeader()),
                  const SizedBox(height: 4),
                  TextField(
                    controller: titleCtrl,
                    onChanged: (_) => setModalState(() {}),
                    decoration: const InputDecoration(
                      hintText: 'e.g., Research Proposal Chapters 1-3 (Draft)',
                      isDense: true,
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: OrbitSpacing.md),

                  Text('DOCUMENT FILE ATTACHMENT', style: OrbitTypography.tableHeader()),
                  const SizedBox(height: 6),

                  if (pickedDraftFile == null) ...[
                    // Empty unselected drop/browse zone
                    InkWell(
                      onTap: () async {
                        final res = await OrbitFileService.pickDocument(
                          allowedExtensions: ['pdf', 'doc', 'docx'],
                        );
                        if (res.isSuccess && res.file != null) {
                          setModalState(() {
                            pickedDraftFile = res.file;
                            uploadError = null;
                            if (titleCtrl.text.trim().isEmpty) {
                              titleCtrl.text = res.file!.name.replaceAll(RegExp(r'\.[a-zA-Z0-9]+$'), '');
                            }
                          });
                        } else if (res.errorMessage != null) {
                          setModalState(() {
                            uploadError = res.errorMessage;
                          });
                        }
                      },
                      borderRadius: OrbitSpacing.borderRadiusMd,
                      child: Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(OrbitSpacing.xl),
                        decoration: BoxDecoration(
                          color: OrbitColors.surfaceSubdued,
                          borderRadius: OrbitSpacing.borderRadiusMd,
                          border: Border.all(color: OrbitColors.border, style: BorderStyle.solid),
                        ),
                        child: Column(
                          children: [
                            const Icon(Icons.cloud_upload_outlined, size: 40, color: OrbitColors.blueHorizon),
                            const SizedBox(height: 8),
                            const Text(
                              'Select Proposal or Thesis Draft',
                              style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Supported formats: PDF, DOC, DOCX · Max 25 MB',
                              style: OrbitTypography.bodySmall(color: OrbitColors.textMuted),
                            ),
                            const SizedBox(height: 12),
                            ElevatedButton.icon(
                              key: const Key('draft_tray_browse_file_button'),
                              onPressed: () async {
                                final res = await OrbitFileService.pickDocument(
                                  allowedExtensions: ['pdf', 'doc', 'docx'],
                                );
                                if (res.isSuccess && res.file != null) {
                                  setModalState(() {
                                    pickedDraftFile = res.file;
                                    uploadError = null;
                                    if (titleCtrl.text.trim().isEmpty) {
                                      titleCtrl.text = res.file!.name.replaceAll(RegExp(r'\.[a-zA-Z0-9]+$'), '');
                                    }
                                  });
                                } else if (res.errorMessage != null) {
                                  setModalState(() {
                                    uploadError = res.errorMessage;
                                  });
                                }
                              },
                              icon: const Icon(Icons.folder_open_rounded, size: 16),
                              label: const Text('Browse File'),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: OrbitColors.blueHorizon,
                                foregroundColor: Colors.white,
                                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ] else ...[
                    // Genuine selected file card with Replace and Remove controls
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(OrbitSpacing.md),
                      decoration: BoxDecoration(
                        color: OrbitColors.surfaceSubdued,
                        borderRadius: OrbitSpacing.borderRadiusMd,
                        border: Border.all(color: OrbitColors.blueHorizon.withValues(alpha: 0.5)),
                      ),
                      child: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: OrbitColors.blueHorizon.withValues(alpha: 0.1),
                              borderRadius: OrbitSpacing.borderRadiusSm,
                            ),
                            child: const Icon(Icons.picture_as_pdf_rounded, color: OrbitColors.blueHorizon, size: 24),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  pickedDraftFile!.name,
                                  style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
                                  overflow: TextOverflow.ellipsis,
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  '${pickedDraftFile!.formattedSize} · Ready to upload',
                                  style: OrbitTypography.bodySmall(color: OrbitColors.success),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          TextButton(
                            onPressed: () async {
                              final res = await OrbitFileService.pickDocument(
                                allowedExtensions: ['pdf', 'doc', 'docx'],
                              );
                              if (res.isSuccess && res.file != null) {
                                setModalState(() {
                                  pickedDraftFile = res.file;
                                  uploadError = null;
                                });
                              }
                            },
                            child: const Text('Replace'),
                          ),
                          IconButton(
                            icon: const Icon(Icons.delete_outline_rounded, color: OrbitColors.critical, size: 20),
                            tooltip: 'Remove file',
                            onPressed: () {
                              setModalState(() {
                                pickedDraftFile = null;
                              });
                            },
                          ),
                        ],
                      ),
                    ),
                  ],

                  const SizedBox(height: OrbitSpacing.lg),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      TextButton(
                        onPressed: () => Navigator.of(dialogCtx).pop(),
                        child: const Text('Cancel'),
                      ),
                      const SizedBox(width: OrbitSpacing.md),
                      ElevatedButton(
                        key: const Key('draft_tray_upload_to_tray_button'),
                        onPressed: canUpload
                            ? () {
                                final newDraft = SupervisionDraftSubmission(
                                  id: 'draft_${DateTime.now().millisecondsSinceEpoch}',
                                  title: titleCtrl.text.trim(),
                                  stage: widget.candidateStage.contains('Thesis') ? 'Thesis Stage' : 'Proposal Stage',
                                  fileName: pickedDraftFile!.name,
                                  fileSize: pickedDraftFile!.formattedSize,
                                  uploadedAt: DateTime.now(),
                                  status: 'Submitted',
                                  supervisorComments: null,
                                  returnedFileName: null,
                                  platformFile: pickedDraftFile,
                                );
                                setState(() {
                                  CandidateSupervisionContext.addDraftForCandidate(widget.candidateId, newDraft);
                                });
                                Navigator.of(dialogCtx).pop();
                                ScaffoldMessenger.of(context).hideCurrentSnackBar();
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text('Draft "${pickedDraftFile!.name}" successfully uploaded to Draft Submission Tray.'),
                                    backgroundColor: OrbitColors.success,
                                  ),
                                );
                              }
                            : null,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: OrbitColors.blueHorizon,
                          foregroundColor: Colors.white,
                          disabledBackgroundColor: OrbitColors.border,
                        ),
                        child: const Text('Upload to Tray'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  void _addLinkDialog() {
    final titleCtrl = TextEditingController();
    final urlCtrl = TextEditingController(text: 'https://docs.google.com/document/d/');

    showDialog(
      context: context,
      builder: (context) => Dialog(
        backgroundColor: Colors.transparent,
        child: Container(
          width: 500,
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
              Text('Share Research Document Link', style: OrbitTypography.sectionTitle()),
              const Divider(),
              const SizedBox(height: 8),
              Text('DOCUMENT TITLE', style: OrbitTypography.tableHeader()),
              const SizedBox(height: 4),
              TextField(
                controller: titleCtrl,
                decoration: const InputDecoration(
                  hintText: 'e.g., Google Doc — Pilot Data Analysis & Tables',
                  isDense: true,
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: OrbitSpacing.md),
              Text('LINK URL (Google Drive / Doc / Cloud)', style: OrbitTypography.tableHeader()),
              const SizedBox(height: 4),
              TextField(
                controller: urlCtrl,
                decoration: const InputDecoration(
                  isDense: true,
                  border: OutlineInputBorder(),
                ),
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
                      if (titleCtrl.text.trim().isEmpty || urlCtrl.text.trim().isEmpty) return;
                      setState(() {
                        _sharedLinks.add({
                          'title': titleCtrl.text.trim(),
                          'url': urlCtrl.text.trim(),
                          'addedAt': 'Today',
                        });
                      });
                      Navigator.of(context).pop();
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: OrbitColors.blueHorizon,
                      foregroundColor: Colors.white,
                    ),
                    child: const Text('Share Link'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final verified = DoctoralWorkspaceScope.maybeOf(context);
    if (verified != null) return DoctoralWorkspaceRecords(scope: verified);
    if (widget.syntheticSupervision case final session?) {
      return SingleChildScrollView(
        padding: const EdgeInsets.all(OrbitSpacing.lg),
        child: SyntheticSupervisionPanel(
          session: session,
          surface: SupervisionSurface.candidate,
          title: 'Candidate Supervision',
        ),
      );
    }
    if (!_hasCommittee) {
      return _buildPreSupervisionState();
    }
    return _buildActiveSupervisionWorkspace();
  }

  Widget _buildPreSupervisionState() {
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header Banner
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: OrbitSpacing.lg, vertical: OrbitSpacing.md),
            decoration: const BoxDecoration(
              color: OrbitColors.surface,
              border: Border(bottom: BorderSide(color: OrbitColors.border)),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Flexible(
                            child: Text('SUPERVISION WORKSPACE', style: OrbitTypography.pageTitle()),
                          ),
                          const SizedBox(width: 8),
                          const OrbitBadge(label: 'Doctoral Candidature', variant: OrbitBadgeVariant.primary),
                          const SizedBox(width: 6),
                          OrbitBadge(
                            label: widget.candidateStage,
                            variant: OrbitBadgeVariant.secondary,
                          ),
                        ],
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Candidate ID: ${widget.candidateId} · ${widget.candidateName}',
                        style: OrbitTypography.bodySmall(color: OrbitColors.textMuted),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // Main Pre-Supervision Content Card
          Padding(
            padding: const EdgeInsets.all(OrbitSpacing.xl),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 860),
                child: Column(
                  children: [
                    OrbitCard(
                      padding: const EdgeInsets.all(OrbitSpacing.xxl),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            padding: const EdgeInsets.all(20),
                            decoration: BoxDecoration(
                              color: OrbitColors.blueHorizon.withValues(alpha: 0.08),
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(
                              Icons.supervisor_account_outlined,
                              size: 52,
                              color: OrbitColors.blueHorizon,
                            ),
                          ),
                          const SizedBox(height: OrbitSpacing.lg),
                          Text(
                            'Supervision Workspace Not Yet Available',
                            style: OrbitTypography.sectionTitle(color: OrbitColors.textPrimary),
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: OrbitSpacing.sm),
                          ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 620),
                            child: Text(
                              'Your supervisory committee has not yet been appointed. Complete the PGR01 Supervisor Nomination process before supervision activities become available.',
                              style: OrbitTypography.bodySmall(color: OrbitColors.textSecondary),
                              textAlign: TextAlign.center,
                            ),
                          ),
                          const SizedBox(height: OrbitSpacing.xl),
                          Wrap(
                            spacing: OrbitSpacing.md,
                            runSpacing: OrbitSpacing.sm,
                            alignment: WrapAlignment.center,
                            children: [
                              ElevatedButton.icon(
                                key: const Key('supervision_nominate_supervisor_pgr01_button'),
                                onPressed: _openPgr01NominationModal,
                                icon: const Icon(Icons.assignment_turned_in_outlined, size: 18),
                                label: const Text('Nominate Supervisor (PGR01)'),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: OrbitColors.blueHorizon,
                                  foregroundColor: Colors.white,
                                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                                  shape: RoundedRectangleBorder(borderRadius: OrbitSpacing.borderRadiusSm),
                                ),
                              ),
                              OutlinedButton.icon(
                                key: const Key('supervision_browse_academic_directory_button'),
                                onPressed: _openSupervisorDiscoveryModal,
                                icon: const Icon(Icons.search_rounded, size: 18),
                                label: const Text('Browse Academic Directory'),
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: OrbitColors.blueHorizon,
                                  side: const BorderSide(color: OrbitColors.blueHorizon),
                                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                                  shape: RoundedRectangleBorder(borderRadius: OrbitSpacing.borderRadiusSm),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: OrbitSpacing.lg),
                    // Pre-Supervision Guidance Card
                    OrbitCard(
                      padding: const EdgeInsets.all(OrbitSpacing.lg),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              const Icon(Icons.info_outline_rounded, size: 18, color: OrbitColors.blueHorizon),
                              const SizedBox(width: 8),
                              Text(
                                'SUPERVISORY APPOINTMENT LIFECYCLE',
                                style: OrbitTypography.tableHeader(color: OrbitColors.textPrimary),
                              ),
                            ],
                          ),
                          const Divider(height: OrbitSpacing.lg),
                          _buildGuidanceStep(
                            step: '1',
                            title: 'Supervisor Discovery',
                            description: 'Explore faculty expertise, publications, and supervision capacity in the Academic Directory.',
                          ),
                          const SizedBox(height: 12),
                          _buildGuidanceStep(
                            step: '2',
                            title: 'PGR01 Nomination Submission',
                            description: 'Submit your nomination for 1 Main Supervisor and optional Co-Supervisor(s) with CVs and research proposal summary.',
                          ),
                          const SizedBox(height: 12),
                          _buildGuidanceStep(
                            step: '3',
                            title: 'Faculty & PGC Endorsement',
                            description: 'Upon verification and Postgraduate Committee approval, your private committee workspace, meeting scheduler, and draft submission tray will activate.',
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildGuidanceStep({
    required String step,
    required String title,
    required String description,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 26,
          height: 26,
          decoration: BoxDecoration(
            color: OrbitColors.blueHorizon.withValues(alpha: 0.1),
            shape: BoxShape.circle,
            border: Border.all(color: OrbitColors.blueHorizon.withValues(alpha: 0.3)),
          ),
          alignment: Alignment.center,
          child: Text(
            step,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: OrbitColors.blueHorizon,
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: OrbitColors.textPrimary,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                description,
                style: OrbitTypography.bodySmall(color: OrbitColors.textSecondary),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildActiveSupervisionWorkspace() {
    return Column(
      children: [
        // Workspace Header Banner
        Container(
          padding: const EdgeInsets.symmetric(horizontal: OrbitSpacing.lg, vertical: OrbitSpacing.md),
          decoration: const BoxDecoration(
            color: OrbitColors.surface,
            border: Border(bottom: BorderSide(color: OrbitColors.border)),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text('SUPERVISION WORKSPACE', style: OrbitTypography.pageTitle()),
                        ),
                        const SizedBox(width: 8),
                        const OrbitBadge(label: 'Doctoral Collaboration', variant: OrbitBadgeVariant.primary),
                        const SizedBox(width: 6),
                        OrbitBadge(
                          label: widget.candidateStage,
                          variant: OrbitBadgeVariant.secondary,
                        ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Main Supervisor: $_effectiveMainSupervisor · Co-Supervisor: $_effectiveCoSupervisor',
                      style: OrbitTypography.bodySmall(color: OrbitColors.textMuted),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 16),
              ElevatedButton.icon(
                onPressed: () {
                  if (_tabController.index == 1) {
                    SupervisionVideoCallModal.showGroupSupervisionCall(
                      context,
                      supervisorName: _effectiveMainSupervisor,
                      coSupervisors: const [],
                      superviseeNames: [
                        widget.candidateName,
                        'Kavitha a/p Rajan',
                        'Siti Sarah binti Wan',
                      ],
                      activeUserName: widget.candidateName,
                      activeUserRole: 'Doctoral Candidate',
                    );
                  } else {
                    SupervisionVideoCallModal.showPrivateSupervisionCall(
                      context,
                      candidateName: widget.candidateName,
                      candidateId: widget.candidateId,
                      mainSupervisorName: _effectiveMainSupervisor,
                      coSupervisorName: _effectiveCoSupervisor,
                      activeUserName: widget.candidateName,
                      activeUserRole: 'Doctoral Candidate',
                    );
                  }
                },
                icon: const Icon(Icons.videocam_rounded, size: 18),
                label: const Text('Start Video Call / Online Meeting'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF059669),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                ),
              ),
              const SizedBox(width: 10),
              ElevatedButton.icon(
                onPressed: _openRequestMeetingModal,
                icon: const Icon(Icons.calendar_month_outlined, size: 18),
                label: const Text('Supervision Meeting Calendar'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: OrbitColors.blueHorizon,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                ),
              ),
            ],
          ),
        ),

        // Tab Navigation (Individual Workspace vs Supervisor Group)
        Container(
          color: OrbitColors.surface,
          child: TabBar(
            controller: _tabController,
            labelColor: OrbitColors.blueHorizon,
            unselectedLabelColor: OrbitColors.textMuted,
            indicatorColor: OrbitColors.blueHorizon,
            indicatorWeight: 3,
            tabs: [
              const Tab(
                icon: Icon(Icons.person_outline_rounded, size: 18),
                text: 'Individual Supervision Workspace',
              ),
              Tab(
                icon: const Icon(Icons.groups_outlined, size: 18),
                text: _effectiveGroupName,
              ),
            ],
          ),
        ),

        // Workspace Tab Views
        Expanded(
          child: TabBarView(
            controller: _tabController,
            children: [
              _buildIndividualWorkspace(),
              _buildGroupSupervisionSpace(),
            ],
          ),
        ),
      ],
    );
  }

  // ---------------------------------------------------------------------------
  // Tab 1: Individual Supervision Workspace
  // ---------------------------------------------------------------------------
  Widget _buildIndividualWorkspace() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(OrbitSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 1. PGR03 Stage-Aware Research Writing Progress Card
          _buildWritingProgressCard(),

          const SizedBox(height: OrbitSpacing.lg),

          // 2. Private Discussion & Guidance Threads
          OrbitCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(Icons.forum_outlined, size: 20, color: OrbitColors.blueHorizon),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('SUPERVISION DISCUSSION THREADS', style: OrbitTypography.sectionTitle()),
                          const SizedBox(height: 2),
                          Text(
                            'Private committee discussion threads for ${widget.candidateName}, $_effectiveMainSupervisor and $_effectiveCoSupervisor',
                            style: OrbitTypography.bodySmall(color: OrbitColors.textMuted),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    ElevatedButton.icon(
                      onPressed: _openStartNewIndividualDiscussionModal,
                      icon: const Icon(Icons.add_comment_rounded, size: 16),
                      label: const Text('Start New Discussion'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: OrbitColors.blueHorizon,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                      ),
                    ),
                  ],
                ),
                const Divider(height: OrbitSpacing.lg),

                // Thread Cards List
                ..._individualThreads.map((thread) => _buildIndividualThreadCard(thread)),
              ],
            ),
          ),

          const SizedBox(height: OrbitSpacing.lg),

          // 3. Draft Submission Tray
          OrbitCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.inventory_2_outlined, size: 18, color: OrbitColors.blueHorizon),
                        const SizedBox(width: 8),
                        Text('Draft Submission Tray', style: OrbitTypography.subsectionTitle()),
                      ],
                    ),
                    ElevatedButton.icon(
                      onPressed: _uploadDraftDialog,
                      icon: const Icon(Icons.upload_file_rounded, size: 16),
                      label: const Text('Upload Draft'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: OrbitColors.blueHorizon,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  'Upload proposal & thesis drafts for supervisor review and download annotated feedback.',
                  style: OrbitTypography.bodySmall(color: OrbitColors.textMuted),
                ),
                const Divider(height: OrbitSpacing.lg),

                // Draft Items
                ..._drafts.map((d) => Container(
                      margin: const EdgeInsets.only(bottom: 10),
                      padding: const EdgeInsets.all(OrbitSpacing.md),
                      decoration: BoxDecoration(
                        color: OrbitColors.surfaceSubdued,
                        borderRadius: OrbitSpacing.borderRadiusMd,
                        border: Border.all(color: OrbitColors.border),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: OrbitColors.blueHorizon.withValues(alpha: 0.1),
                              borderRadius: OrbitSpacing.borderRadiusSm,
                            ),
                            child: const Icon(Icons.picture_as_pdf_rounded, color: OrbitColors.blueHorizon, size: 22),
                          ),
                          const SizedBox(width: OrbitSpacing.md),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        d.title,
                                        style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5),
                                      ),
                                    ),
                                    OrbitBadge(
                                      label: d.status,
                                      variant: d.status.contains('Reviewed')
                                          ? OrbitBadgeVariant.success
                                          : OrbitBadgeVariant.warning,
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  'File: ${d.fileName} (${d.fileSize}) · Uploaded: ${d.uploadedAt.day}/${d.uploadedAt.month}/${d.uploadedAt.year}',
                                  style: OrbitTypography.bodySmall(color: OrbitColors.textMuted),
                                ),
                                if (d.supervisorComments != null) ...[
                                  const SizedBox(height: 4),
                                  Text(
                                    'Supervisor Feedback: ${d.supervisorComments}',
                                    style: const TextStyle(fontSize: 12, color: OrbitColors.textSecondary, fontStyle: FontStyle.italic),
                                  ),
                                ],
                                if (d.returnedFileName != null) ...[
                                  const SizedBox(height: 4),
                                  Row(
                                    children: [
                                      const Icon(Icons.attach_file_rounded, size: 14, color: OrbitColors.blueHorizon),
                                      const SizedBox(width: 4),
                                      Text(
                                        'Annotated File: ${d.returnedFileName}',
                                        style: const TextStyle(fontSize: 12, color: OrbitColors.blueHorizon, fontWeight: FontWeight.w600),
                                      ),
                                    ],
                                  ),
                                ],
                              ],
                            ),
                          ),
                          const SizedBox(width: OrbitSpacing.md),
                          OutlinedButton.icon(
                            onPressed: () {
                              if (d.platformFile != null) {
                                OrbitFileService.viewOrDownload(d.platformFile!);
                              } else {
                                final fallbackFile = OrbitPlatformFile(
                                  name: d.fileName,
                                  size: 3500000,
                                  bytes: Uint8List.fromList('PDF Mock Content'.codeUnits),
                                  extension: 'pdf',
                                );
                                OrbitFileService.viewOrDownload(fallbackFile);
                              }
                              ScaffoldMessenger.of(context).hideCurrentSnackBar();
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text('Downloading ${d.fileName}...'),
                                  backgroundColor: OrbitColors.blueHorizon,
                                ),
                              );
                            },
                            icon: const Icon(Icons.download_rounded, size: 14),
                            label: const Text('Download'),
                          ),
                        ],
                      ),
                    )),
              ],
            ),
          ),

          const SizedBox(height: OrbitSpacing.lg),

          // 4. Link Sharing & Meeting Schedule Grid
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Link Sharing Card
              Expanded(
                child: OrbitCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Row(
                            children: [
                              const Icon(Icons.link_rounded, size: 18, color: OrbitColors.blueHorizon),
                              const SizedBox(width: 6),
                              Text('RESEARCH LINK SHARING', style: OrbitTypography.subsectionTitle()),
                            ],
                          ),
                          IconButton(
                            icon: const Icon(Icons.add_link_rounded, color: OrbitColors.blueHorizon),
                            onPressed: _addLinkDialog,
                            tooltip: 'Add Link',
                          ),
                        ],
                      ),
                      const Divider(height: OrbitSpacing.md),
                      ..._sharedLinks.map((link) => Container(
                            margin: const EdgeInsets.only(bottom: 8),
                            padding: const EdgeInsets.all(OrbitSpacing.sm),
                            decoration: BoxDecoration(
                              color: OrbitColors.surfaceSubdued,
                              borderRadius: OrbitSpacing.borderRadiusSm,
                              border: Border.all(color: OrbitColors.border),
                            ),
                            child: Row(
                              children: [
                                const Icon(Icons.cloud_queue_rounded, size: 18, color: OrbitColors.blueHorizon),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(link['title']!, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                                      Text(link['url']!, style: const TextStyle(fontSize: 11, color: OrbitColors.blueHorizon), overflow: TextOverflow.ellipsis),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          )),
                    ],
                  ),
                ),
              ),

              const SizedBox(width: OrbitSpacing.lg),

              // Supervision Meetings & Calendar Card
              Expanded(
                child: OrbitCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Row(
                            children: [
                              const Icon(Icons.event_available_outlined, size: 18, color: OrbitColors.blueHorizon),
                              const SizedBox(width: 6),
                              Text('SUPERVISION MEETINGS', style: OrbitTypography.subsectionTitle()),
                            ],
                          ),
                          TextButton.icon(
                            onPressed: _openRequestMeetingModal,
                            icon: const Icon(Icons.calendar_month_outlined, size: 14),
                            label: const Text('Open Calendar', style: TextStyle(fontSize: 11)),
                          ),
                        ],
                      ),
                      const Divider(height: OrbitSpacing.md),
                      ..._meetings.map((m) => Container(
                            margin: const EdgeInsets.only(bottom: 8),
                            padding: const EdgeInsets.all(OrbitSpacing.sm),
                            decoration: BoxDecoration(
                              color: OrbitColors.surfaceSubdued,
                              borderRadius: OrbitSpacing.borderRadiusSm,
                              border: Border.all(color: OrbitColors.border),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Expanded(
                                      child: Text(m.title, style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700)),
                                    ),
                                    OrbitBadge(
                                      label: m.status,
                                      variant: m.status == 'Confirmed'
                                          ? OrbitBadgeVariant.success
                                          : (m.status == 'Requested' ? OrbitBadgeVariant.warning : OrbitBadgeVariant.secondary),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 4),
                                Row(
                                  children: [
                                    const Icon(Icons.calendar_today_outlined, size: 12, color: OrbitColors.textMuted),
                                    const SizedBox(width: 4),
                                    Expanded(
                                      child: Text(
                                        '${m.date} · ${m.time}',
                                        style: OrbitTypography.bodySmall(color: OrbitColors.textMuted),
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                  ],
                                ),
                                if (m.meetUrl != null) ...[
                                  const SizedBox(height: 4),
                                  Row(
                                    children: [
                                      const Icon(Icons.videocam_outlined, size: 14, color: OrbitColors.blueHorizon),
                                      const SizedBox(width: 4),
                                      Expanded(
                                        child: Text(
                                          m.meetUrl!,
                                          style: const TextStyle(fontSize: 11.5, color: OrbitColors.blueHorizon, fontWeight: FontWeight.w600),
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ],
                            ),
                          )),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  /// PGR03 Writing Progress Card in Individual Workspace (Structured 30/30/30/10)
  Widget _buildWritingProgressCard() {
    final progress = _effectiveProgress ?? ResearchWritingProgress.progressForCandidate(widget.candidateId);
    final isProposal = progress.stageTitle.contains('PROPOSAL');

    return OrbitCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: OrbitColors.blueHorizon.withValues(alpha: 0.1),
                  borderRadius: OrbitSpacing.borderRadiusMd,
                ),
                child: const Icon(Icons.auto_stories_outlined, size: 20, color: OrbitColors.blueHorizon),
              ),
              const SizedBox(width: OrbitSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(
                          progress.stageTitle,
                          style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: OrbitColors.blueHorizon),
                        ),
                        const SizedBox(width: 8),
                        OrbitBadge(
                          label: progress.supervisorVerificationStatus,
                          variant: progress.isSupervisorVerified ? OrbitBadgeVariant.success : OrbitBadgeVariant.warning,
                        ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'PGR03 Candidate Research Progress Reporting · ${isProposal ? "Proposal Development Stage (Weighted 30/30/30/10)" : "Thesis / Viva Stage"}',
                      style: OrbitTypography.bodySmall(color: OrbitColors.textMuted),
                    ),
                  ],
                ),
              ),
              ElevatedButton.icon(
                onPressed: () {
                  ProgressUpdateModal.show(
                    context,
                    currentProgress: progress,
                    onProgressUpdated: (updated) => setState(() => _effectiveProgress = updated),
                  );
                },
                icon: const Icon(Icons.edit_note_rounded, size: 16),
                label: const Text('Update Progress'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: OrbitColors.blueHorizon,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                ),
              ),
            ],
          ),
          const SizedBox(height: OrbitSpacing.md),
          Row(
            children: [
              Expanded(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: LinearProgressIndicator(
                    value: progress.progressPercent / 100.0,
                    minHeight: 12,
                    backgroundColor: OrbitColors.border,
                    valueColor: const AlwaysStoppedAnimation<Color>(OrbitColors.blueHorizon),
                  ),
                ),
              ),
              const SizedBox(width: 14),
              Text(
                '${progress.progressPercent}%',
                style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: OrbitColors.blueHorizon),
              ),
            ],
          ),
          if (isProposal) ...[
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: [
                _buildProgressMiniChip('Ch1 (30%)', '${progress.chapter1Contribution.toStringAsFixed(1)}% / 30%'),
                _buildProgressMiniChip('Ch2 (30%)', '${progress.chapter2Contribution.toStringAsFixed(1)}% / 30%'),
                _buildProgressMiniChip('Ch3 (30%)', '${progress.chapter3Contribution.toStringAsFixed(1)}% / 30%'),
                _buildProgressMiniChip('Formatting (10%)', '${progress.formattingReferenceContribution.toStringAsFixed(1)}% / 10%'),
              ],
            ),
          ],
          const SizedBox(height: 8),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(
                  'Progress Note: ${progress.progressNote}',
                  style: const TextStyle(fontSize: 12.5, color: OrbitColors.textSecondary, fontStyle: FontStyle.italic),
                ),
              ),
              const SizedBox(width: 12),
              Text(
                'Last Updated: ${progress.updatedAt.day}/${progress.updatedAt.month}/${progress.updatedAt.year}',
                style: OrbitTypography.bodySmall(color: OrbitColors.textMuted),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildProgressMiniChip(String label, String value) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: OrbitColors.surfaceSubdued,
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: OrbitColors.border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            '$label: ',
            style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: OrbitColors.textSecondary),
          ),
          Text(
            value,
            style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: OrbitColors.blueHorizon),
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Tab 2: Supervisor Group Space (Common Discussion Forum)
  // ---------------------------------------------------------------------------
  Widget _buildGroupSupervisionSpace() {
    final isProposalStage = widget.candidateStage == 'Proposal Development Stage';

    // Stage-Filtered Posts:
    // If Proposal Development Stage -> only show Proposal Stage posts & supervisor announcements
    // Hide Thesis / Viva Stage posts
    final visiblePosts = _groupPosts.where((post) {
      if (post.authorRole.contains('Supervisor') || post.authorStage.contains('Supervisor')) {
        return true; // General supervisor announcements
      }
      if (isProposalStage) {
        return post.authorStage == 'Proposal Development Stage';
      } else {
        return post.authorStage == 'Thesis / Viva Stage';
      }
    }).toList();

    return SingleChildScrollView(
      padding: const EdgeInsets.all(OrbitSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 1. Group Forum Header & Actions
          OrbitCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Row(
                        children: [
                          CircleAvatar(
                            radius: 18,
                            backgroundColor: OrbitColors.blueHorizon,
                            child: const Text('HI', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 12)),
                          ),
                          const SizedBox(width: OrbitSpacing.md),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Flexible(
                                      child: Text(
                                        'Prof. Dr. Hamzah Ibrahim — Supervision Group Forum',
                                        style: OrbitTypography.sectionTitle(),
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    OrbitBadge(
                                      label: isProposalStage ? 'Proposal Stage Discussions' : 'Thesis / Viva Stage Discussions',
                                      variant: OrbitBadgeVariant.primary,
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  'Shared academic guidance and peer discussion forum for Prof. Hamzah’s doctoral candidates',
                                  style: OrbitTypography.bodySmall(color: OrbitColors.textMuted),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),
                    ElevatedButton.icon(
                      onPressed: _openNewDiscussionModal,
                      icon: const Icon(Icons.add_comment_outlined, size: 16),
                      label: const Text('Start New Discussion'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: OrbitColors.blueHorizon,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                      ),
                    ),
                  ],
                ),
                const Divider(height: OrbitSpacing.lg),

                // List of Discussion Threads
                ...visiblePosts.map((post) => _buildDiscussionPostCard(post)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDiscussionPostCard(SupervisorGroupPost post) {
    return Container(
      margin: const EdgeInsets.only(bottom: OrbitSpacing.md),
      padding: const EdgeInsets.all(OrbitSpacing.md),
      decoration: BoxDecoration(
        color: post.isPinned
            ? OrbitColors.blueHorizon.withValues(alpha: 0.03)
            : OrbitColors.surfaceSubdued,
        borderRadius: OrbitSpacing.borderRadiusMd,
        border: Border.all(
          color: post.isPinned
              ? OrbitColors.blueHorizon.withValues(alpha: 0.3)
              : OrbitColors.border,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              if (post.isPinned) ...[
                const Icon(Icons.push_pin_rounded, size: 14, color: OrbitColors.blueHorizon),
                const SizedBox(width: 4),
              ],
              OrbitBadge(label: post.category, variant: OrbitBadgeVariant.primary),
              const SizedBox(width: 6),
              OrbitBadge(label: post.authorStage, variant: OrbitBadgeVariant.secondary),
              const Spacer(),
              Text(
                '${post.createdAt.day}/${post.createdAt.month}/${post.createdAt.year}',
                style: OrbitTypography.bodySmall(color: OrbitColors.textMuted).copyWith(fontSize: 11),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            post.title,
            style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14, color: OrbitColors.textPrimary),
          ),
          const SizedBox(height: 4),
          Text(
            post.content,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 12.5, color: OrbitColors.textSecondary, height: 1.3),
          ),
          if (post.attachmentName != null || post.linkUrl != null) ...[
            const SizedBox(height: 8),
            Row(
              children: [
                if (post.attachmentName != null) ...[
                  const Icon(Icons.attach_file_rounded, size: 14, color: OrbitColors.blueHorizon),
                  const SizedBox(width: 4),
                  Text(
                    post.attachmentName!,
                    style: const TextStyle(fontSize: 11.5, color: OrbitColors.blueHorizon, fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(width: 12),
                ],
                if (post.linkUrl != null) ...[
                  const Icon(Icons.link_rounded, size: 14, color: OrbitColors.blueHorizon),
                  const SizedBox(width: 4),
                  Flexible(
                    child: Text(
                      post.linkUrl!,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 11.5, color: OrbitColors.blueHorizon, decoration: TextDecoration.underline),
                    ),
                  ),
                ],
              ],
            ),
          ],
          const SizedBox(height: OrbitSpacing.md),
          Row(
            children: [
              CircleAvatar(
                radius: 12,
                backgroundColor: post.authorRole.contains('Supervisor') ? OrbitColors.blueHorizon : OrbitColors.muniraViolet,
                child: Text(post.authorInitials, style: const TextStyle(color: Colors.white, fontSize: 9, fontWeight: FontWeight.w700)),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  '${post.authorName} · ${post.authorRole}',
                  style: OrbitTypography.bodySmall(color: OrbitColors.textMuted).copyWith(fontSize: 11.5),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: OrbitColors.surface,
                  borderRadius: OrbitSpacing.borderRadiusSm,
                  border: Border.all(color: OrbitColors.border),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.chat_bubble_outline_rounded, size: 12, color: OrbitColors.textMuted),
                    const SizedBox(width: 4),
                    Text(
                      '${post.replies.length} ${post.replies.length == 1 ? "Reply" : "Replies"}',
                      style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              OutlinedButton.icon(
                onPressed: () => _openThreadModal(post),
                icon: const Icon(Icons.forum_outlined, size: 14),
                label: const Text('View Thread / Reply'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: OrbitColors.blueHorizon,
                  side: const BorderSide(color: OrbitColors.border),
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          OrbitReactionRow(
            reactions: post.reactions,
            onReactionToggled: (emoji) => _toggleGroupPostReaction(post, emoji),
            onReplyClicked: () => _openThreadModal(post),
          ),
        ],
      ),
    );
  }

  Widget _buildIndividualThreadCard(IndividualSupervisionThread thread) {
    final firstMsg = thread.messages.isNotEmpty ? thread.messages.first : null;
    final excerpt = firstMsg?.content ?? '';
    final starterReactions = firstMsg?.reactions ?? const {};

    return Container(
      margin: const EdgeInsets.only(bottom: OrbitSpacing.md),
      padding: const EdgeInsets.all(OrbitSpacing.md),
      decoration: BoxDecoration(
        color: thread.isPinned
            ? OrbitColors.blueHorizon.withValues(alpha: 0.03)
            : OrbitColors.surfaceSubdued,
        borderRadius: OrbitSpacing.borderRadiusMd,
        border: Border.all(
          color: thread.isPinned
              ? OrbitColors.blueHorizon.withValues(alpha: 0.3)
              : OrbitColors.border,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              if (thread.isPinned) ...[
                const Icon(Icons.push_pin_rounded, size: 14, color: OrbitColors.blueHorizon),
                const SizedBox(width: 4),
              ],
              OrbitBadge(
                label: thread.starterRole,
                variant: thread.starterRole.contains('Supervisor')
                    ? OrbitBadgeVariant.primary
                    : OrbitBadgeVariant.secondary,
              ),
              const Spacer(),
              Text(
                '${thread.createdAt.day}/${thread.createdAt.month}/${thread.createdAt.year} ${thread.createdAt.hour.toString().padLeft(2, '0')}:${thread.createdAt.minute.toString().padLeft(2, '0')}',
                style: OrbitTypography.bodySmall(color: OrbitColors.textMuted).copyWith(fontSize: 11),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            thread.title,
            style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14, color: OrbitColors.textPrimary),
          ),
          const SizedBox(height: 4),
          Text(
            excerpt,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 12.5, color: OrbitColors.textSecondary, height: 1.3),
          ),
          if (thread.attachmentName != null || thread.linkUrl != null) ...[
            const SizedBox(height: 8),
            Row(
              children: [
                if (thread.attachmentName != null) ...[
                  const Icon(Icons.attach_file_rounded, size: 14, color: OrbitColors.blueHorizon),
                  const SizedBox(width: 4),
                  Text(
                    thread.attachmentName!,
                    style: const TextStyle(fontSize: 11.5, color: OrbitColors.blueHorizon, fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(width: 12),
                ],
                if (thread.linkUrl != null) ...[
                  const Icon(Icons.link_rounded, size: 14, color: OrbitColors.blueHorizon),
                  const SizedBox(width: 4),
                  Flexible(
                    child: Text(
                      thread.linkUrl!,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 11.5, color: OrbitColors.blueHorizon, decoration: TextDecoration.underline),
                    ),
                  ),
                ],
              ],
            ),
          ],
          const SizedBox(height: OrbitSpacing.md),
          Row(
            children: [
              CircleAvatar(
                radius: 12,
                backgroundColor: thread.starterRole.contains('Supervisor') ? OrbitColors.blueHorizon : OrbitColors.muniraViolet,
                child: Text(thread.starterInitials, style: const TextStyle(color: Colors.white, fontSize: 9, fontWeight: FontWeight.w700)),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  '${thread.starterName} · ${thread.starterRole}',
                  style: OrbitTypography.bodySmall(color: OrbitColors.textMuted).copyWith(fontSize: 11.5),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: OrbitColors.surface,
                  borderRadius: OrbitSpacing.borderRadiusSm,
                  border: Border.all(color: OrbitColors.border),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.forum_outlined, size: 12, color: OrbitColors.textMuted),
                    const SizedBox(width: 4),
                    Text(
                      '${thread.replyCount} ${thread.replyCount == 1 ? "Reply" : "Replies"}',
                      style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              OutlinedButton.icon(
                onPressed: () => _openIndividualThreadModal(thread),
                icon: const Icon(Icons.forum_outlined, size: 14),
                label: const Text('View Thread / Reply'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: OrbitColors.blueHorizon,
                  side: const BorderSide(color: OrbitColors.border),
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          OrbitReactionRow(
            reactions: starterReactions,
            onReactionToggled: (emoji) => _toggleIndividualThreadReaction(thread, emoji),
            onReplyClicked: () => _openIndividualThreadModal(thread),
          ),
        ],
      ),
    );
  }
}
