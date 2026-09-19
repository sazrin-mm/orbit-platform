import 'dart:typed_data';
import 'package:flutter/material.dart';
import '../../../../design_system/orbit_colors.dart';
import '../../../../design_system/orbit_spacing.dart';
import '../../../../design_system/orbit_typography.dart';
import '../../../../shared/services/file_service/orbit_file_preview_modal.dart';
import '../../../../shared/services/file_service/orbit_file_service.dart';
import '../../../../shared/widgets/orbit_badge.dart';
import '../../../../shared/widgets/orbit_window_modal.dart';
import '../../models/candidate_models.dart';
import 'orbit_emoji_widgets.dart';

/// Modal to view and participate in a Doctoral Community Thread.
///
/// Supports WhatsApp-like specific quote-reply, real file attachments, emoji picker, reactions, and responsive maximization.
class DoctoralCommunityThreadModal extends StatefulWidget {
  const DoctoralCommunityThreadModal({
    super.key,
    required this.post,
    required this.candidateName,
    required this.candidateProgramme,
    this.onPostUpdated,
  });

  final DoctoralCommunityPost post;
  final String candidateName;
  final String candidateProgramme;
  final ValueChanged<DoctoralCommunityPost>? onPostUpdated;

  static Future<void> show(
    BuildContext context, {
    required DoctoralCommunityPost post,
    required String candidateName,
    required String candidateProgramme,
    ValueChanged<DoctoralCommunityPost>? onPostUpdated,
  }) {
    return showDialog(
      context: context,
      barrierDismissible: true,
      builder: (context) => DoctoralCommunityThreadModal(
        post: post,
        candidateName: candidateName,
        candidateProgramme: candidateProgramme,
        onPostUpdated: onPostUpdated,
      ),
    );
  }

  @override
  State<DoctoralCommunityThreadModal> createState() => _DoctoralCommunityThreadModalState();
}

class _DoctoralCommunityThreadModalState extends State<DoctoralCommunityThreadModal> {
  late List<DoctoralCommunityReply> _replies;
  late Map<String, int> _postReactions;
  final TextEditingController _replyController = TextEditingController();
  final FocusNode _replyFocusNode = FocusNode();
  OrbitPlatformFile? _replyAttachedFile;

  // Specific reply target
  String? _replyTargetId;
  String? _replyTargetAuthor;
  String? _replyTargetContent;

  @override
  void initState() {
    super.initState();
    _replies = List<DoctoralCommunityReply>.from(widget.post.replies);
    _postReactions = Map<String, int>.from(widget.post.reactions);
  }

  @override
  void dispose() {
    _replyController.dispose();
    _replyFocusNode.dispose();
    super.dispose();
  }

  void _setReplyTarget(String messageId, String author, String content) {
    setState(() {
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

  Future<void> _pickAttachment() async {
    final res = await OrbitFileService.pickDocument();
    if (res.isSuccess && res.file != null) {
      setState(() => _replyAttachedFile = res.file);
    }
  }

  void _removeAttachment() {
    setState(() => _replyAttachedFile = null);
  }

  void _openAttachmentPreview(String fileName, {Uint8List? bytes, int? sizeBytes}) {
    final previewFile = OrbitPlatformFile(
      name: fileName,
      bytes: bytes ?? Uint8List.fromList('Doctoral Community Academic Attachment Document ($fileName)\nShared across postgraduate candidate forum.'.codeUnits),
      size: sizeBytes ?? 210000,
    );
    OrbitFilePreviewModal.show(context, file: previewFile);
  }

  void _togglePostReaction(String emoji) {
    setState(() {
      final current = _postReactions[emoji] ?? 0;
      _postReactions[emoji] = current + 1;
    });
    _notifyUpdate();
  }

  void _toggleReplyReaction(int index, String emoji) {
    setState(() {
      final r = _replies[index];
      final currentReactions = Map<String, int>.from(r.reactions);
      final current = currentReactions[emoji] ?? 0;
      currentReactions[emoji] = current + 1;
      _replies[index] = r.copyWith(reactions: currentReactions);
    });
    _notifyUpdate();
  }

  void _postReply() {
    final text = _replyController.text.trim();
    if (text.isEmpty && _replyAttachedFile == null) return;

    final newReply = DoctoralCommunityReply(
      id: 'cr_${DateTime.now().millisecondsSinceEpoch}',
      authorName: widget.candidateName,
      authorProgramme: widget.candidateProgramme,
      authorInitials: widget.candidateName.split(' ').map((s) => s.isNotEmpty ? s[0] : '').take(2).join(),
      content: text.isNotEmpty ? text : 'Attached document: ${_replyAttachedFile!.name}',
      createdAt: DateTime.now(),
      attachmentName: _replyAttachedFile?.name,
      repliedToMessageId: _replyTargetId,
      repliedToAuthor: _replyTargetAuthor,
      repliedToContent: _replyTargetContent,
      reactions: {'👍': 1},
    );

    setState(() {
      _replies.add(newReply);
      _replyController.clear();
      _replyAttachedFile = null;
      _clearReplyTarget();
    });

    _notifyUpdate();

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Reply posted to community topic.'),
        backgroundColor: OrbitColors.success,
      ),
    );
  }

  void _notifyUpdate() {
    final updated = widget.post.copyWith(
      replies: _replies,
      reactions: _postReactions,
    );
    widget.onPostUpdated?.call(updated);
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.post;

    return OrbitWindowModal(
        title: 'Doctoral Community Thread',
        subtitle: '${p.title} · ${p.authorName} (${p.authorProgramme})',
        titleIcon: Icons.forum_outlined,
        statusBadge: p.category,
        statusBadgeVariant: OrbitBadgeVariant.secondary,
        normalMaxWidth: 920,
        normalMaxHeight: 820,
        body: SelectionArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(OrbitSpacing.lg),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Original Post Card
                Container(
                  padding: const EdgeInsets.all(OrbitSpacing.lg),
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
                          CircleAvatar(
                            radius: 18,
                            backgroundColor: OrbitColors.blueHorizon,
                            child: Text(
                              p.authorInitials,
                              style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w700),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Wrap(
                                  spacing: 6,
                                  runSpacing: 4,
                                  crossAxisAlignment: WrapCrossAlignment.center,
                                  children: [
                                    Text(p.authorName, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
                                    if (p.isPinned)
                                      const OrbitBadge(label: 'Pinned Discussion', variant: OrbitBadgeVariant.primary),
                                  ],
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  '${p.authorProgramme} · ${p.createdAt.day}/${p.createdAt.month}/${p.createdAt.year}',
                                  style: OrbitTypography.bodySmall(color: OrbitColors.textMuted),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Text(p.title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
                      const SizedBox(height: 8),
                      Text(
                        p.content,
                        style: OrbitTypography.body(color: OrbitColors.textPrimary).copyWith(fontSize: 13.5, height: 1.45),
                      ),
                      if (p.attachmentName != null || p.linkUrl != null) ...[
                        const SizedBox(height: 12),
                        Wrap(
                          spacing: 8,
                          runSpacing: 6,
                          children: [
                            if (p.attachmentName != null)
                              InkWell(
                                onTap: () => _openAttachmentPreview(p.attachmentName!),
                                borderRadius: OrbitSpacing.borderRadiusSm,
                                child: Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                                  decoration: BoxDecoration(
                                    color: OrbitColors.surface,
                                    borderRadius: OrbitSpacing.borderRadiusSm,
                                    border: Border.all(color: OrbitColors.border),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      const Icon(Icons.attachment_rounded, size: 14, color: OrbitColors.blueHorizon),
                                      const SizedBox(width: 6),
                                      Text(
                                        p.attachmentName!,
                                        style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: OrbitColors.blueHorizon),
                                      ),
                                      const SizedBox(width: 6),
                                      const Icon(Icons.visibility_outlined, size: 12, color: OrbitColors.blueHorizon),
                                    ],
                                  ),
                                ),
                              ),
                            if (p.linkUrl != null)
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                                decoration: BoxDecoration(
                                  color: OrbitColors.surface,
                                  borderRadius: OrbitSpacing.borderRadiusSm,
                                  border: Border.all(color: OrbitColors.border),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const Icon(Icons.link_rounded, size: 14, color: OrbitColors.blueHorizon),
                                    const SizedBox(width: 6),
                                    Text(
                                      p.linkUrl!,
                                      style: const TextStyle(fontSize: 12, color: OrbitColors.blueHorizon, decoration: TextDecoration.underline),
                                    ),
                                  ],
                                ),
                              ),
                          ],
                        ),
                      ],
                      const SizedBox(height: 10),
                      OrbitReactionRow(
                        reactions: _postReactions,
                        onReactionToggled: _togglePostReaction,
                        onReplyClicked: () => _setReplyTarget(p.id, p.authorName, p.content),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: OrbitSpacing.lg),

                // Replies Divider & Counter
                Row(
                  children: [
                    const Icon(Icons.forum_outlined, size: 16, color: OrbitColors.blueHorizon),
                    const SizedBox(width: 6),
                    Text(
                      '${_replies.length} ${_replies.length == 1 ? "REPLY" : "REPLIES"}',
                      style: OrbitTypography.tableHeader(color: OrbitColors.blueHorizon),
                    ),
                    const Spacer(),
                    Text('Doctoral Peer Guidance', style: OrbitTypography.bodySmall(color: OrbitColors.textMuted)),
                  ],
                ),
                const Divider(height: OrbitSpacing.md),

                if (_replies.isEmpty)
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(OrbitSpacing.xl),
                    alignment: Alignment.center,
                    child: Column(
                      children: [
                        const Icon(Icons.chat_bubble_outline_rounded, size: 32, color: OrbitColors.textMuted),
                        const SizedBox(height: 8),
                        Text('No replies yet. Be the first to share your academic perspective!', style: OrbitTypography.bodySmall(color: OrbitColors.textMuted)),
                      ],
                    ),
                  )
                else
                  ..._replies.asMap().entries.map((entry) {
                    final index = entry.key;
                    final r = entry.value;

                    return Container(
                      margin: const EdgeInsets.only(bottom: 12),
                      padding: const EdgeInsets.all(OrbitSpacing.md),
                      decoration: BoxDecoration(
                        color: r.isSupervisor ? OrbitColors.blueHorizon.withValues(alpha: 0.03) : OrbitColors.surface,
                        borderRadius: OrbitSpacing.borderRadiusMd,
                        border: Border.all(
                          color: r.isSupervisor ? OrbitColors.blueHorizon.withValues(alpha: 0.25) : OrbitColors.border,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.02),
                            blurRadius: 4,
                            offset: const Offset(0, 1),
                          ),
                        ],
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              CircleAvatar(
                                radius: 13,
                                backgroundColor: r.isSupervisor ? OrbitColors.blueHorizon : OrbitColors.muniraViolet,
                                child: Text(
                                  r.authorInitials,
                                  style: const TextStyle(color: Colors.white, fontSize: 9.5, fontWeight: FontWeight.w700),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Wrap(
                                  spacing: 6,
                                  runSpacing: 4,
                                  crossAxisAlignment: WrapCrossAlignment.center,
                                  children: [
                                    Text(r.authorName, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
                                    OrbitBadge(
                                      label: r.authorProgramme,
                                      variant: r.isSupervisor ? OrbitBadgeVariant.primary : OrbitBadgeVariant.secondary,
                                    ),
                                    if (r.isSupervisor)
                                      const OrbitBadge(label: 'Supervisor', variant: OrbitBadgeVariant.primary),
                                  ],
                                ),
                              ),
                              Text(
                                '${r.createdAt.day}/${r.createdAt.month}/${r.createdAt.year}',
                                style: OrbitTypography.bodySmall(color: OrbitColors.textMuted).copyWith(fontSize: 10.5),
                              ),
                            ],
                          ),
                          if (r.repliedToContent != null) ...[
                            const SizedBox(height: 8),
                            OrbitReplyQuotedBox(
                              authorName: r.repliedToAuthor ?? 'Peer Post',
                              content: r.repliedToContent!,
                            ),
                          ],
                          const SizedBox(height: 8),
                          Text(
                            r.content,
                            style: OrbitTypography.body(color: OrbitColors.textPrimary).copyWith(fontSize: 13, height: 1.4),
                          ),
                          if (r.attachmentName != null) ...[
                            const SizedBox(height: 6),
                            InkWell(
                              onTap: () => _openAttachmentPreview(r.attachmentName!),
                              borderRadius: OrbitSpacing.borderRadiusSm,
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
                                    const Icon(Icons.attachment_rounded, size: 12, color: OrbitColors.blueHorizon),
                                    const SizedBox(width: 4),
                                    Text(
                                      r.attachmentName!,
                                      style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: OrbitColors.blueHorizon),
                                    ),
                                    const SizedBox(width: 4),
                                    const Icon(Icons.visibility_outlined, size: 11, color: OrbitColors.blueHorizon),
                                  ],
                                ),
                              ),
                            ),
                          ],
                          const SizedBox(height: 8),
                          OrbitReactionRow(
                            reactions: r.reactions,
                            onReactionToggled: (emoji) => _toggleReplyReaction(index, emoji),
                            onReplyClicked: () => _setReplyTarget(r.id, r.authorName, r.content),
                          ),
                        ],
                      ),
                    );
                  }),
              ],
            ),
          ),
        ),
        footer: Container(
          padding: const EdgeInsets.all(OrbitSpacing.md),
          decoration: const BoxDecoration(
            color: OrbitColors.surface,
            borderRadius: BorderRadius.vertical(bottom: Radius.circular(12)),
            border: Border(top: BorderSide(color: OrbitColors.border)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (_replyTargetContent != null)
                OrbitReplyQuotedBox(
                  authorName: _replyTargetAuthor ?? 'Target Message',
                  content: _replyTargetContent!,
                  onDismiss: _clearReplyTarget,
                  isComposerPreview: true,
                ),
              if (_replyAttachedFile != null) ...[
                Container(
                  margin: const EdgeInsets.only(bottom: 8),
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    color: OrbitColors.blueHorizon.withValues(alpha: 0.08),
                    borderRadius: OrbitSpacing.borderRadiusSm,
                    border: Border.all(color: OrbitColors.blueHorizon.withValues(alpha: 0.3)),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.attach_file_rounded, size: 14, color: OrbitColors.blueHorizon),
                      const SizedBox(width: 6),
                      Text(
                        '${_replyAttachedFile!.name} (${_replyAttachedFile!.formattedSize})',
                        style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: OrbitColors.blueHorizon),
                      ),
                      const SizedBox(width: 8),
                      InkWell(
                        onTap: _removeAttachment,
                        child: const Icon(Icons.close_rounded, size: 14, color: OrbitColors.critical),
                      ),
                    ],
                  ),
                ),
              ],
              Row(
                children: [
                  IconButton(
                    icon: const Icon(Icons.sentiment_satisfied_alt_outlined, size: 20, color: OrbitColors.blueHorizon),
                    tooltip: 'Insert Emoji',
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
                  IconButton(
                    icon: const Icon(Icons.attach_file_rounded, size: 20, color: OrbitColors.blueHorizon),
                    tooltip: 'Attach Academic Document',
                    onPressed: _pickAttachment,
                  ),
                  const SizedBox(width: 4),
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
                            : 'Write an academic reply for the doctoral community...',
                        isDense: true,
                        border: const OutlineInputBorder(),
                        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                      ),
                      style: const TextStyle(fontSize: 13),
                    ),
                  ),
                  const SizedBox(width: 8),
                  ElevatedButton.icon(
                    key: const Key('doctoral_community_post_reply_button'),
                    icon: const Icon(Icons.send_rounded, size: 16),
                    label: const Text('Post Reply'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: OrbitColors.blueHorizon,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                    ),
                    onPressed: _postReply,
                  ),
                ],
              ),
            ],
          ),
        ),
      );
  }
}
