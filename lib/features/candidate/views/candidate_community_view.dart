import 'dart:typed_data';
import 'package:flutter/material.dart';
import '../../../design_system/orbit_colors.dart';
import '../../../design_system/orbit_spacing.dart';
import '../../../design_system/orbit_typography.dart';
import '../../../shared/services/file_service/orbit_file_preview_modal.dart';
import '../../../shared/services/file_service/orbit_file_service.dart';
import '../../../shared/widgets/orbit_badge.dart';
import '../../../shared/widgets/orbit_card.dart';
import '../../../shared/widgets/orbit_window_modal.dart';
import '../models/candidate_models.dart';
import 'widgets/doctoral_community_thread_modal.dart';
import 'widgets/orbit_emoji_widgets.dart';

/// Doctoral Community View for ORBIT V1.
///
/// A dedicated academic forum for doctoral scholars covering all 10 authoritative doctoral programmes.
/// Master's programmes remain strictly excluded from V1 scope.
/// Safe environment: excludes candidate private PII and administrative data.
class CandidateCommunityView extends StatefulWidget {
  const CandidateCommunityView({
    super.key,
    this.candidateName = 'Ahmad Razak Bin Ismail',
    this.candidateProgramme = 'Doctor of Philosophy (Education)',
    this.onNavigateToRoute,
  });

  final String candidateName;
  final String candidateProgramme;
  final ValueChanged<String>? onNavigateToRoute;

  @override
  State<CandidateCommunityView> createState() => _CandidateCommunityViewState();
}

class _CandidateCommunityViewState extends State<CandidateCommunityView> {
  String _selectedCategory = 'All Topics';
  final TextEditingController _newTopicTitleController = TextEditingController();
  final TextEditingController _newTopicContentController = TextEditingController();
  final TextEditingController _newTopicAttachmentController = TextEditingController();
  final TextEditingController _newTopicLinkController = TextEditingController();
  final TextEditingController _replyController = TextEditingController();
  final FocusNode _replyFocusNode = FocusNode();
  String? _expandedPostId;

  // Active reply target in Community
  String? _replyTargetId;
  String? _replyTargetAuthor;
  String? _replyTargetContent;
  OrbitPlatformFile? _inlineAttachedFile;

  @override
  void dispose() {
    _newTopicTitleController.dispose();
    _newTopicContentController.dispose();
    _newTopicAttachmentController.dispose();
    _newTopicLinkController.dispose();
    _replyController.dispose();
    _replyFocusNode.dispose();
    super.dispose();
  }

  final List<String> _categories = [
    'All Topics',
    'Research Methodology',
    'Proposal Preparation',
    'Viva Voce Tips',
    'Data Analysis Tools',
    'Academic Writing',
  ];

  final List<DoctoralCommunityPost> _posts = [
    DoctoralCommunityPost(
      id: 'cp-pin-1',
      authorName: 'OUM Graduate Centre (OUMGC)',
      authorProgramme: 'Dean / Academic Secretariat',
      authorInitials: 'GC',
      title: 'Doctoral Colloquium & Research Methodology Workshop Series (Q4 2026)',
      content:
          'OUMGC invites all PhD, DBA, EdD, and DN candidates to attend the upcoming hybrid research colloquium focusing on Structural Equation Modeling (SmartPLS & AMOS) and Mixed Methods Research Designs.\n\nDate: 24 October 2026 (Saturday)\nPlatform: Zoom & Main Campus Auditorium.\nRegistration is open through OUMGC Knowledge Centre.',
      category: 'Research Methodology',
      createdAt: DateTime(2026, 9, 10, 10, 0),
      likesCount: 28,
      isPinned: true,
      reactions: {'👍': 14, '📌': 8, '👏': 6},
      replies: [
        DoctoralCommunityReply(
          id: 'cr-1',
          authorName: 'Dr. Nor Aziah',
          authorProgramme: 'Faculty of Education',
          authorInitials: 'NA',
          content: 'Strongly encouraged for all Education and Business doctoral scholars currently preparing Chapter 3.',
          createdAt: DateTime(2026, 9, 10, 14, 20),
          isSupervisor: true,
          reactions: {'👍': 4, '💡': 2},
        ),
      ],
    ),
    DoctoralCommunityPost(
      id: 'cp-2',
      authorName: 'Zainab Binti Kassim',
      authorProgramme: 'PhD (Education)',
      authorInitials: 'ZK',
      title: 'Recommended pilot sample size for exploratory factor analysis in doctoral proposals?',
      content:
          'Hi everyone, for those conducting quantitative educational survey research, what pilot sample size did your Proposal Defence panel recommend before full instrument administration? I am targeting 50 respondents for EFA.',
      category: 'Research Methodology',
      createdAt: DateTime(2026, 9, 12, 11, 30),
      likesCount: 9,
      isPinned: false,
      reactions: {'💡': 5, '👍': 4},
      replies: [
        DoctoralCommunityReply(
          id: 'cr-2',
          authorName: 'David Tan',
          authorProgramme: 'Doctor of Business Administration (DBA)',
          authorInitials: 'DT',
          content: 'Rule of thumb from Hair et al. (2021) is 5 to 10 respondents per survey item. 50 respondents should be sufficient for initial reliability and factor loadings.',
          createdAt: DateTime(2026, 9, 12, 15, 10),
          reactions: {'👍': 3, '💡': 2},
        ),
        DoctoralCommunityReply(
          id: 'cr-3',
          authorName: 'Ahmad Razak Bin Ismail',
          authorProgramme: 'PhD (Education)',
          authorInitials: 'AR',
          content: 'My Main Supervisor (Prof. Hamzah) confirmed 30-50 samples is standard for proposal stage in OUM Faculty of Education.',
          createdAt: DateTime(2026, 9, 13, 9, 0),
          repliedToAuthor: 'David Tan',
          repliedToContent: 'Rule of thumb from Hair et al. (2021) is 5 to 10 respondents per survey item...',
          reactions: {'👏': 2, '✅': 1},
        ),
      ],
    ),
    DoctoralCommunityPost(
      id: 'cp-3',
      authorName: 'Siti Sarah Binti Abdullah',
      authorProgramme: 'PhD (Education)',
      authorInitials: 'SS',
      title: 'Oral Defence Presentation Tips for Proposal Defence (PGR12-1)',
      content:
          'Sharing key takeaways from my recent proposal defence preparation:\n1. Keep slide count under 20 slides (15-minute presentation window).\n2. Focus heavily on Problem Statement, Research Questions, and Theoretical Framework.\n3. Be prepared to justify your sampling methodology and instrument validity.',
      category: 'Proposal Preparation',
      createdAt: DateTime(2026, 9, 14, 16, 45),
      likesCount: 16,
      isPinned: false,
      reactions: {'💡': 8, '👏': 5, '👍': 3},
      replies: [],
    ),
    DoctoralCommunityPost(
      id: 'cp-4',
      authorName: 'Priya Subramaniam',
      authorProgramme: 'PhD (Information Technology)',
      authorInitials: 'PS',
      title: 'Managing Turnitin similarity exclusions on references and appendices for Viva (PGR12-2)',
      content:
          'Reminder to all candidates preparing full thesis for Viva: ensure your supervisor verifies Turnitin with bibliography and small matches (<=1%) excluded to meet the mandatory <30% index requirement.',
      category: 'Viva Voce Tips',
      createdAt: DateTime(2026, 9, 15, 8, 20),
      likesCount: 12,
      isPinned: false,
      reactions: {'✅': 7, '💡': 5},
      replies: [],
    ),
  ];

  void _showDoctoralProgrammesDialog() {
    showDialog(
      context: context,
      builder: (context) => Dialog(
        backgroundColor: Colors.transparent,
        child: Container(
          width: 580,
          padding: const EdgeInsets.all(OrbitSpacing.lg),
          decoration: BoxDecoration(
            color: OrbitColors.surface,
            borderRadius: OrbitSpacing.borderRadiusLg,
            border: Border.all(color: OrbitColors.border),
            boxShadow: OrbitSpacing.popoverShadow,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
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
                    child: const Icon(Icons.school_rounded, color: OrbitColors.blueHorizon, size: 22),
                  ),
                  const SizedBox(width: OrbitSpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('DOCTORAL PROGRAMMES IN ORBIT V1', style: OrbitTypography.sectionTitle()),
                        Text('Authoritative V1 Doctoral Programme Scope (10 Programmes)', style: OrbitTypography.bodySmall(color: OrbitColors.textMuted)),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close_rounded),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
              const Divider(height: OrbitSpacing.lg),
              Container(
                padding: const EdgeInsets.all(OrbitSpacing.sm),
                decoration: BoxDecoration(
                  color: OrbitColors.surfaceSubdued,
                  borderRadius: OrbitSpacing.borderRadiusMd,
                  border: Border.all(color: OrbitColors.border),
                ),
                child: Column(
                  children: DoctoralProgrammeList.allProgrammes.asMap().entries.map((entry) {
                    final index = entry.key + 1;
                    final prog = entry.value;
                    return Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 6),
                      child: Row(
                        children: [
                          Container(
                            width: 24,
                            alignment: Alignment.center,
                            child: Text('$index.', style: const TextStyle(fontWeight: FontWeight.w700, color: OrbitColors.blueHorizon, fontSize: 12)),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                            decoration: BoxDecoration(
                              color: OrbitColors.surface,
                              borderRadius: BorderRadius.circular(4),
                              border: Border.all(color: OrbitColors.border),
                            ),
                            child: Text(
                              prog.code,
                              style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 11.5, color: OrbitColors.blueHorizon),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(prog.title, style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600)),
                          ),
                        ],
                      ),
                    );
                  }).toList(),
                ),
              ),
              const SizedBox(height: OrbitSpacing.md),
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: OrbitColors.blueHorizon.withValues(alpha: 0.05),
                  borderRadius: OrbitSpacing.borderRadiusSm,
                  border: Border.all(color: OrbitColors.blueHorizon.withValues(alpha: 0.2)),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.info_outline_rounded, size: 16, color: OrbitColors.blueHorizon),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Master’s programmes remain excluded from ORBIT V1. Doctoral Community is strictly dedicated to doctoral peer collaboration.',
                        style: OrbitTypography.bodySmall(color: OrbitColors.textSecondary),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: OrbitSpacing.lg),
              Align(
                alignment: Alignment.centerRight,
                child: ElevatedButton(
                  onPressed: () => Navigator.of(context).pop(),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: OrbitColors.blueHorizon,
                    foregroundColor: Colors.white,
                  ),
                  child: const Text('Close'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _openNewTopicModal() {
    String category = 'Research Methodology';
    String? errorMessage;
    OrbitPlatformFile? newTopicAttachedFile;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => StatefulBuilder(
        builder: (context, setModalState) {
          return OrbitWindowModal(
            title: 'Start New Community Discussion',
            subtitle: 'Publish an academic question, methodology inquiry, or resource for doctoral scholars',
            titleIcon: Icons.add_comment_rounded,
            statusBadge: 'Doctoral Community',
            statusBadgeVariant: OrbitBadgeVariant.primary,
            normalMaxWidth: 860,
            normalMaxHeight: 740,
            body: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (errorMessage != null)
                  Container(
                    width: double.infinity,
                    margin: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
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
                            errorMessage!,
                            style: const TextStyle(fontSize: 12.5, color: OrbitColors.critical, fontWeight: FontWeight.w600),
                          ),
                        ),
                      ],
                    ),
                  ),
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(OrbitSpacing.lg),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('CATEGORY', style: OrbitTypography.tableHeader()),
                        const SizedBox(height: 4),
                        DropdownButtonFormField<String>(
                          initialValue: category,
                          decoration: const InputDecoration(isDense: true, border: OutlineInputBorder()),
                          items: _categories.where((c) => c != 'All Topics').map((c) {
                            return DropdownMenuItem(value: c, child: Text(c, style: const TextStyle(fontSize: 13)));
                          }).toList(),
                          onChanged: (v) => setModalState(() => category = v ?? category),
                        ),
                        const SizedBox(height: OrbitSpacing.md),
                        Text('TOPIC TITLE', style: OrbitTypography.tableHeader()),
                        const SizedBox(height: 4),
                        TextField(
                          controller: _newTopicTitleController,
                          decoration: const InputDecoration(
                            hintText: 'e.g., Best practices for structural equation modeling in SmartPLS 4...',
                            isDense: true,
                            border: OutlineInputBorder(),
                          ),
                        ),
                        const SizedBox(height: OrbitSpacing.md),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text('DISCUSSION CONTENT', style: OrbitTypography.tableHeader()),
                            IconButton(
                              icon: const Icon(Icons.sentiment_satisfied_alt_outlined, color: OrbitColors.blueHorizon, size: 18),
                              tooltip: 'Insert Emoji',
                              padding: EdgeInsets.zero,
                              constraints: const BoxConstraints(),
                              onPressed: () {
                                OrbitEmojiPicker.show(
                                  context: context,
                                  onEmojiSelected: (emoji) {
                                    final text = _newTopicContentController.text;
                                    final sel = _newTopicContentController.selection;
                                    if (sel.isValid && sel.start >= 0) {
                                      final newText = text.replaceRange(sel.start, sel.end, emoji);
                                      _newTopicContentController.value = TextEditingValue(
                                        text: newText,
                                        selection: TextSelection.collapsed(offset: sel.start + emoji.length),
                                      );
                                    } else {
                                      _newTopicContentController.text = '$text$emoji';
                                    }
                                  },
                                );
                              },
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        TextField(
                          controller: _newTopicContentController,
                          maxLines: 5,
                          decoration: const InputDecoration(
                            hintText: 'Share your question, experience, or academic insight...',
                            isDense: true,
                            border: OutlineInputBorder(),
                          ),
                        ),
                        const SizedBox(height: OrbitSpacing.md),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text('ATTACHMENT FILE / DATASET (OPTIONAL)', style: OrbitTypography.tableHeader()),
                                  const SizedBox(height: 4),
                                  if (newTopicAttachedFile != null)
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                                      decoration: BoxDecoration(
                                        color: OrbitColors.surfaceSubdued,
                                        borderRadius: OrbitSpacing.borderRadiusSm,
                                        border: Border.all(color: OrbitColors.border),
                                      ),
                                      child: Row(
                                        children: [
                                          const Icon(Icons.attach_file_rounded, size: 16, color: OrbitColors.blueHorizon),
                                          const SizedBox(width: 6),
                                          Expanded(
                                            child: Column(
                                              crossAxisAlignment: CrossAxisAlignment.start,
                                              children: [
                                                Text(
                                                  newTopicAttachedFile!.name,
                                                  style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                                                  overflow: TextOverflow.ellipsis,
                                                ),
                                                Text(
                                                  newTopicAttachedFile!.formattedSize,
                                                  style: const TextStyle(fontSize: 10.5, color: OrbitColors.textMuted),
                                                ),
                                              ],
                                            ),
                                          ),
                                          TextButton(
                                            onPressed: () => OrbitFilePreviewModal.show(context, file: newTopicAttachedFile!),
                                            child: const Text('View', style: TextStyle(fontSize: 11)),
                                          ),
                                          OutlinedButton.icon(
                                            onPressed: () async {
                                              final res = await OrbitFileService.pickDocument();
                                              if (res.isSuccess && res.file != null) {
                                                setModalState(() => newTopicAttachedFile = res.file);
                                              }
                                            },
                                            icon: const Icon(Icons.sync_rounded, size: 12),
                                            label: const Text('Replace', style: TextStyle(fontSize: 11)),
                                            style: OutlinedButton.styleFrom(
                                              foregroundColor: OrbitColors.blueHorizon,
                                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                              visualDensity: VisualDensity.compact,
                                            ),
                                          ),
                                          IconButton(
                                            icon: const Icon(Icons.close_rounded, size: 16, color: OrbitColors.critical),
                                            tooltip: 'Remove Attachment',
                                            onPressed: () => setModalState(() => newTopicAttachedFile = null),
                                          ),
                                        ],
                                      ),
                                    )
                                  else
                                    OutlinedButton.icon(
                                      key: const Key('community_attach_document_button'),
                                      onPressed: () async {
                                        final res = await OrbitFileService.pickDocument();
                                        if (res.isSuccess && res.file != null) {
                                          setModalState(() => newTopicAttachedFile = res.file);
                                        }
                                      },
                                      icon: const Icon(Icons.upload_file_rounded, size: 16),
                                      label: const Text('Attach Document / Dataset'),
                                      style: OutlinedButton.styleFrom(
                                        foregroundColor: OrbitColors.blueHorizon,
                                        side: const BorderSide(color: OrbitColors.blueHorizon),
                                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                                      ),
                                    ),
                                ],
                              ),
                            ),
                            const SizedBox(width: OrbitSpacing.md),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text('EXTERNAL LINK / DOI (OPTIONAL)', style: OrbitTypography.tableHeader()),
                                  const SizedBox(height: 4),
                                  TextField(
                                    controller: _newTopicLinkController,
                                    decoration: const InputDecoration(
                                      hintText: 'https://doi.org/... or Resource URL',
                                      prefixIcon: Icon(Icons.link_rounded, size: 18, color: OrbitColors.textMuted),
                                      isDense: true,
                                      border: OutlineInputBorder(),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            footer: Container(
              padding: const EdgeInsets.symmetric(horizontal: OrbitSpacing.lg, vertical: OrbitSpacing.md),
              decoration: const BoxDecoration(
                color: OrbitColors.surfaceSubdued,
                borderRadius: BorderRadius.vertical(bottom: Radius.circular(12)),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: const Text('Cancel'),
                  ),
                  const SizedBox(width: OrbitSpacing.md),
                  ElevatedButton.icon(
                    onPressed: () {
                      final title = _newTopicTitleController.text.trim();
                      final content = _newTopicContentController.text.trim();
                      if (title.isEmpty) {
                        setModalState(() => errorMessage = 'Please enter a topic title.');
                        return;
                      }
                      if (content.isEmpty) {
                        setModalState(() => errorMessage = 'Please enter the discussion content.');
                        return;
                      }
                      setState(() {
                        _posts.insert(
                          1,
                          DoctoralCommunityPost(
                            id: 'cp_${DateTime.now().millisecondsSinceEpoch}',
                            authorName: widget.candidateName,
                            authorProgramme: widget.candidateProgramme,
                            authorInitials: widget.candidateName.split(' ').map((s) => s.isNotEmpty ? s[0] : '').take(2).join(),
                            title: title,
                            content: content,
                            category: category,
                            createdAt: DateTime.now(),
                            attachmentName: newTopicAttachedFile?.name,
                            linkUrl: _newTopicLinkController.text.trim().isNotEmpty
                                ? _newTopicLinkController.text.trim()
                                : null,
                            reactions: {'👍': 1},
                          ),
                        );
                      });
                      _newTopicTitleController.clear();
                      _newTopicContentController.clear();
                      _newTopicAttachmentController.clear();
                      _newTopicLinkController.clear();
                      Navigator.of(context).pop();
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Topic published to Doctoral Community.'),
                          backgroundColor: OrbitColors.success,
                        ),
                      );
                    },
                    icon: const Icon(Icons.send_rounded, size: 16),
                    label: const Text('Publish Topic'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: OrbitColors.blueHorizon,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Future<void> _pickInlineAttachment() async {
    final res = await OrbitFileService.pickDocument();
    if (res.isSuccess && res.file != null) {
      setState(() => _inlineAttachedFile = res.file);
    }
  }

  void _removeInlineAttachment() {
    setState(() => _inlineAttachedFile = null);
  }

  void _openInlineAttachmentPreview(String fileName, {Uint8List? bytes, int? sizeBytes}) {
    final previewFile = _inlineAttachedFile ??
        OrbitPlatformFile(
          name: fileName,
          bytes: bytes ??
              Uint8List.fromList(
                  'Doctoral Community Academic Attachment Document ($fileName)\nShared across postgraduate candidate forum.'
                      .codeUnits),
          size: sizeBytes ?? 210000,
        );
    OrbitFilePreviewModal.show(context, file: previewFile);
  }

  void _setReplyTarget(String messageId, String author, String content, {String? postId}) {
    setState(() {
      _expandedPostId = postId ?? messageId;
      _replyTargetId = messageId;
      _replyTargetAuthor = author;
      _replyTargetContent = content;
    });
    _replyFocusNode.requestFocus();
  }

  void _clearReplyTarget() {
    setState(() {
      _replyTargetId = null;
      _replyTargetAuthor = null;
      _replyTargetContent = null;
    });
  }

  void _addReply(String postId) {
    final text = _replyController.text.trim();
    if (text.isEmpty && _inlineAttachedFile == null) return;

    final postIdx = _posts.indexWhere((p) => p.id == postId);
    if (postIdx == -1) return;

    final post = _posts[postIdx];
    final newReply = DoctoralCommunityReply(
      id: 'cr_${DateTime.now().millisecondsSinceEpoch}',
      authorName: widget.candidateName,
      authorProgramme: widget.candidateProgramme,
      authorInitials: widget.candidateName.split(' ').map((s) => s.isNotEmpty ? s[0] : '').take(2).join(),
      content: text.isNotEmpty ? text : 'Attached document: ${_inlineAttachedFile!.name}',
      createdAt: DateTime.now(),
      attachmentName: _inlineAttachedFile?.name,
      repliedToMessageId: _replyTargetId,
      repliedToAuthor: _replyTargetAuthor,
      repliedToContent: _replyTargetContent,
      reactions: {'👍': 1},
    );

    setState(() {
      _posts[postIdx] = post.copyWith(
        replies: [...post.replies, newReply],
      );
      _replyController.clear();
      _inlineAttachedFile = null;
      _clearReplyTarget();
    });

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Reply posted to Doctoral Community topic.'),
        backgroundColor: OrbitColors.success,
      ),
    );
  }

  void _togglePostReaction(int postIndex, String emoji) {
    setState(() {
      final post = _posts[postIndex];
      final currentReactions = Map<String, int>.from(post.reactions);
      final count = currentReactions[emoji] ?? 0;
      currentReactions[emoji] = count + 1;
      _posts[postIndex] = post.copyWith(reactions: currentReactions);
    });
  }

  void _toggleReplyReaction(int postIndex, int replyIndex, String emoji) {
    setState(() {
      final post = _posts[postIndex];
      final replies = List<DoctoralCommunityReply>.from(post.replies);
      final reply = replies[replyIndex];
      final currentReactions = Map<String, int>.from(reply.reactions);
      final count = currentReactions[emoji] ?? 0;
      currentReactions[emoji] = count + 1;
      replies[replyIndex] = reply.copyWith(reactions: currentReactions);
      _posts[postIndex] = post.copyWith(replies: replies);
    });
  }

  void _openCommunityThreadModal(DoctoralCommunityPost post) {
    DoctoralCommunityThreadModal.show(
      context,
      post: post,
      candidateName: widget.candidateName,
      candidateProgramme: widget.candidateProgramme,
      onPostUpdated: (updatedPost) {
        setState(() {
          final idx = _posts.indexWhere((p) => p.id == updatedPost.id);
          if (idx != -1) {
            _posts[idx] = updatedPost;
          }
        });
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final filteredPosts = _selectedCategory == 'All Topics'
        ? _posts
        : _posts.where((p) => p.category == _selectedCategory).toList();

    return SingleChildScrollView(
      padding: const EdgeInsets.all(OrbitSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text('DOCTORAL COMMUNITY', style: OrbitTypography.pageTitle()),
                        ),
                        const SizedBox(width: 8),
                        ActionChip(
                          avatar: const Icon(Icons.school_rounded, size: 15, color: OrbitColors.blueHorizon),
                          label: const Text(
                            'All Doctoral Programmes (10)',
                            style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: OrbitColors.blueHorizon),
                          ),
                          backgroundColor: OrbitColors.blueHorizon.withValues(alpha: 0.1),
                          side: const BorderSide(color: OrbitColors.blueHorizon, width: 1.2),
                          onPressed: _showDoctoralProgrammesDialog,
                          tooltip: 'Click to view all 10 authoritative doctoral programmes in ORBIT V1',
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Peer collaboration, methodology exchanges, and academic guidance for doctoral researchers (Master’s excluded)',
                      style: OrbitTypography.bodySmall(color: OrbitColors.textMuted),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              ElevatedButton.icon(
                key: const Key('community_start_new_topic_button'),
                onPressed: _openNewTopicModal,
                icon: const Icon(Icons.add_comment_outlined, size: 16),
                label: const Text('Start New Topic'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: OrbitColors.blueHorizon,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                ),
              ),
            ],
          ),

          const SizedBox(height: OrbitSpacing.lg),

          // Categories Filter Chips
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: _categories.map((cat) {
                final isSelected = _selectedCategory == cat;
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: FilterChip(
                    label: Text(cat),
                    selected: isSelected,
                    onSelected: (_) => setState(() => _selectedCategory = cat),
                    selectedColor: OrbitColors.blueHorizon.withValues(alpha: 0.15),
                    checkmarkColor: OrbitColors.blueHorizon,
                    labelStyle: TextStyle(
                      fontSize: 12,
                      fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                      color: isSelected ? OrbitColors.blueHorizon : OrbitColors.textPrimary,
                    ),
                  ),
                );
              }).toList(),
            ),
          ),

          const SizedBox(height: OrbitSpacing.lg),

          // Posts Feed
          ...filteredPosts.asMap().entries.map((entry) {
            final postIndex = entry.key;
            final post = entry.value;
            final isExpanded = _expandedPostId == post.id;

            return Container(
              margin: const EdgeInsets.only(bottom: OrbitSpacing.md),
              child: OrbitCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Post Author Header
                    Row(
                      children: [
                        CircleAvatar(
                          radius: 16,
                          backgroundColor: post.isPinned ? OrbitColors.blueHorizon : OrbitColors.muniraViolet,
                          child: Text(
                            post.authorInitials,
                            style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 11),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Wrap(
                                spacing: 6,
                                runSpacing: 4,
                                crossAxisAlignment: WrapCrossAlignment.center,
                                children: [
                                  Text(post.authorName, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
                                  if (post.isPinned)
                                    const OrbitBadge(label: 'Pinned Announcement', variant: OrbitBadgeVariant.primary),
                                ],
                              ),
                              Text(
                                '${post.authorProgramme} · ${post.createdAt.day}/${post.createdAt.month}/${post.createdAt.year}',
                                style: OrbitTypography.bodySmall(color: OrbitColors.textMuted).copyWith(fontSize: 11),
                              ),
                            ],
                          ),
                        ),
                        OrbitBadge(label: post.category, variant: OrbitBadgeVariant.secondary),
                      ],
                    ),

                    const SizedBox(height: OrbitSpacing.sm),

                    // Post Title & Content
                    Text(
                      post.title,
                      style: OrbitTypography.sectionTitle().copyWith(fontSize: 15, fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      post.content,
                      style: OrbitTypography.body(color: OrbitColors.textPrimary).copyWith(fontSize: 13, height: 1.45),
                    ),

                    const Divider(height: OrbitSpacing.lg),

                    // Post Footer: Reactions, Replies Toggle & [Reply] button
                    Wrap(
                      alignment: WrapAlignment.spaceBetween,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        OrbitReactionRow(
                          reactions: post.reactions,
                          onReactionToggled: (emoji) => _togglePostReaction(postIndex, emoji),
                          onReplyClicked: () => _setReplyTarget(post.id, post.authorName, post.content, postId: post.id),
                        ),
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            InkWell(
                              onTap: () => setState(() => _expandedPostId = isExpanded ? null : post.id),
                              borderRadius: OrbitSpacing.borderRadiusSm,
                              child: Padding(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                child: Row(
                                  children: [
                                    Icon(
                                      isExpanded ? Icons.expand_less_rounded : Icons.mode_comment_outlined,
                                      size: 16,
                                      color: isExpanded ? OrbitColors.blueHorizon : OrbitColors.textMuted,
                                    ),
                                    const SizedBox(width: 4),
                                    Text(
                                      '${post.replies.length} ${post.replies.length == 1 ? "Reply" : "Replies"}',
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w600,
                                        color: isExpanded ? OrbitColors.blueHorizon : OrbitColors.textMuted,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            OutlinedButton.icon(
                              onPressed: () => _openCommunityThreadModal(post),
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
                      ],
                    ),

                    // Replies Section
                    if (isExpanded) ...[
                      const Divider(height: OrbitSpacing.md),
                      ...post.replies.asMap().entries.map((rEntry) {
                        final replyIndex = rEntry.key;
                        final r = rEntry.value;

                        return Container(
                          margin: const EdgeInsets.only(bottom: 8, left: 16),
                          padding: const EdgeInsets.all(OrbitSpacing.sm),
                          decoration: BoxDecoration(
                            color: r.isSupervisor
                                ? OrbitColors.blueHorizon.withValues(alpha: 0.05)
                                : OrbitColors.surfaceSubdued,
                            borderRadius: OrbitSpacing.borderRadiusSm,
                            border: Border.all(
                              color: r.isSupervisor
                                  ? OrbitColors.blueHorizon.withValues(alpha: 0.2)
                                  : OrbitColors.border,
                            ),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Text(r.authorName, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12)),
                                  const SizedBox(width: 6),
                                  Flexible(
                                    child: Text(
                                      '(${r.authorProgramme})',
                                      style: const TextStyle(fontSize: 10.5, color: OrbitColors.textMuted),
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                  if (r.isSupervisor) ...[
                                    const SizedBox(width: 6),
                                    const OrbitBadge(label: 'Supervisor', variant: OrbitBadgeVariant.primary),
                                  ],
                                  const SizedBox(width: 8),
                                  Text(
                                    '${r.createdAt.day}/${r.createdAt.month}/${r.createdAt.year}',
                                    style: OrbitTypography.bodySmall(color: OrbitColors.textMuted).copyWith(fontSize: 10),
                                  ),
                                ],
                              ),
                              if (r.repliedToContent != null) ...[
                                const SizedBox(height: 6),
                                OrbitReplyQuotedBox(
                                  authorName: r.repliedToAuthor ?? 'Peer',
                                  content: r.repliedToContent!,
                                ),
                              ],
                              const SizedBox(height: 4),
                              Text(r.content, style: const TextStyle(fontSize: 12, height: 1.35)),
                              if (r.attachmentName != null) ...[
                                const SizedBox(height: 6),
                                InkWell(
                                  onTap: () => _openInlineAttachmentPreview(r.attachmentName!),
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                    decoration: BoxDecoration(
                                      color: OrbitColors.surfaceSubdued,
                                      borderRadius: OrbitSpacing.borderRadiusSm,
                                      border: Border.all(color: OrbitColors.border),
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        const Icon(Icons.attach_file_rounded, size: 13, color: OrbitColors.blueHorizon),
                                        const SizedBox(width: 4),
                                        Text(
                                          r.attachmentName!,
                                          style: const TextStyle(
                                            fontSize: 11,
                                            fontWeight: FontWeight.w600,
                                            color: OrbitColors.blueHorizon,
                                            decoration: TextDecoration.underline,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ],
                              const SizedBox(height: 6),
                              OrbitReactionRow(
                                reactions: r.reactions,
                                onReactionToggled: (emoji) => _toggleReplyReaction(postIndex, replyIndex, emoji),
                                onReplyClicked: () => _setReplyTarget(r.id, r.authorName, r.content, postId: post.id),
                              ),
                            ],
                          ),
                        );
                      }),

                      // Reply Input Composer with Quote preview, file preview & attachment/emoji buttons
                      Padding(
                        padding: const EdgeInsets.only(left: 16, top: 8),
                        child: Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: OrbitColors.surfaceSubdued,
                            borderRadius: OrbitSpacing.borderRadiusSm,
                            border: Border.all(color: OrbitColors.border),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              if (_replyTargetContent != null)
                                OrbitReplyQuotedBox(
                                  authorName: _replyTargetAuthor ?? 'Topic / Reply',
                                  content: _replyTargetContent!,
                                  onDismiss: _clearReplyTarget,
                                  isComposerPreview: true,
                                ),
                              if (_inlineAttachedFile != null) ...[
                                Container(
                                  margin: const EdgeInsets.only(bottom: 6),
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                  decoration: BoxDecoration(
                                    color: OrbitColors.surface,
                                    borderRadius: OrbitSpacing.borderRadiusSm,
                                    border: Border.all(color: OrbitColors.border),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      const Icon(Icons.attach_file_rounded, size: 14, color: OrbitColors.blueHorizon),
                                      const SizedBox(width: 4),
                                      Flexible(
                                        child: Text(
                                          '${_inlineAttachedFile!.name} (${_inlineAttachedFile!.formattedSize})',
                                          style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600),
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),
                                      const SizedBox(width: 4),
                                      InkWell(
                                        onTap: () => _openInlineAttachmentPreview(_inlineAttachedFile!.name),
                                        child: const Padding(
                                          padding: EdgeInsets.all(2),
                                          child: Icon(Icons.visibility_outlined, size: 14, color: OrbitColors.blueHorizon),
                                        ),
                                      ),
                                      const SizedBox(width: 4),
                                      InkWell(
                                        onTap: _removeInlineAttachment,
                                        child: const Padding(
                                          padding: EdgeInsets.all(2),
                                          child: Icon(Icons.close_rounded, size: 14, color: OrbitColors.textMuted),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                              Row(
                                children: [
                                  IconButton(
                                    icon: const Icon(Icons.attach_file_rounded, size: 18, color: OrbitColors.blueHorizon),
                                    tooltip: 'Attach Document',
                                    padding: EdgeInsets.zero,
                                    constraints: const BoxConstraints(),
                                    onPressed: _pickInlineAttachment,
                                  ),
                                  const SizedBox(width: 6),
                                  IconButton(
                                    icon: const Icon(Icons.sentiment_satisfied_alt_outlined, size: 18, color: OrbitColors.blueHorizon),
                                    tooltip: 'Insert Emoji',
                                    padding: EdgeInsets.zero,
                                    constraints: const BoxConstraints(),
                                    onPressed: () {
                                      OrbitEmojiPicker.show(
                                        context: context,
                                        onEmojiSelected: (emoji) {
                                          final text = _replyController.text;
                                          final sel = _replyController.selection;
                                          if (sel.isValid && sel.start >= 0) {
                                            final newText = text.replaceRange(sel.start, sel.end, emoji);
                                            _replyController.value = TextEditingValue(
                                              text: newText,
                                              selection: TextSelection.collapsed(offset: sel.start + emoji.length),
                                            );
                                          } else {
                                            _replyController.text = '$text$emoji';
                                          }
                                        },
                                      );
                                    },
                                  ),
                                  const SizedBox(width: 6),
                                  Expanded(
                                    child: TextField(
                                      controller: _replyController,
                                      focusNode: _replyFocusNode,
                                      keyboardType: TextInputType.multiline,
                                      minLines: 1,
                                      maxLines: 4,
                                      textInputAction: TextInputAction.newline,
                                      decoration: InputDecoration(
                                        hintText: _replyTargetAuthor != null
                                            ? 'Replying to $_replyTargetAuthor...'
                                            : 'Write an academic reply...',
                                        isDense: true,
                                        border: const OutlineInputBorder(),
                                        contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                                      ),
                                      style: const TextStyle(fontSize: 12.5),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  ElevatedButton.icon(
                                    icon: const Icon(Icons.send_rounded, size: 14),
                                    label: const Text('Post Reply', style: TextStyle(fontSize: 11.5)),
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: OrbitColors.blueHorizon,
                                      foregroundColor: Colors.white,
                                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                                    ),
                                    onPressed: () => _addReply(post.id),
                                  ),
                                  if (_replyTargetContent != null || _inlineAttachedFile != null || _replyController.text.isNotEmpty) ...[
                                    const SizedBox(width: 6),
                                    TextButton(
                                      onPressed: () {
                                        _clearReplyTarget();
                                        _replyController.clear();
                                        _removeInlineAttachment();
                                      },
                                      style: TextButton.styleFrom(
                                        foregroundColor: OrbitColors.textMuted,
                                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
                                      ),
                                      child: const Text('Cancel', style: TextStyle(fontSize: 11.5)),
                                    ),
                                  ],
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            );
          }),
        ],
      ),
    );
  }
}
