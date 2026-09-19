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

/// Modal to view and participate in an Individual Supervision Discussion Thread
/// with appointed supervisory committee (Ahmad Razak, Prof. Hamzah, Dr. Noraini).
/// Supports WhatsApp-like specific quote-reply, real file attachments, emoji picker, reactions, and responsive maximization.
class IndividualThreadModal extends StatefulWidget {
  const IndividualThreadModal({
    super.key,
    required this.thread,
    required this.candidateName,
    required this.mainSupervisor,
    required this.coSupervisor,
    this.onThreadUpdated,
  });

  final IndividualSupervisionThread thread;
  final String candidateName;
  final String mainSupervisor;
  final String coSupervisor;
  final ValueChanged<IndividualSupervisionThread>? onThreadUpdated;

  static Future<void> show(
    BuildContext context, {
    required IndividualSupervisionThread thread,
    required String candidateName,
    required String mainSupervisor,
    required String coSupervisor,
    ValueChanged<IndividualSupervisionThread>? onThreadUpdated,
  }) {
    return showDialog(
      context: context,
      barrierDismissible: true,
      builder: (context) => IndividualThreadModal(
        thread: thread,
        candidateName: candidateName,
        mainSupervisor: mainSupervisor,
        coSupervisor: coSupervisor,
        onThreadUpdated: onThreadUpdated,
      ),
    );
  }

  @override
  State<IndividualThreadModal> createState() => _IndividualThreadModalState();
}

class _IndividualThreadModalState extends State<IndividualThreadModal> {
  late List<SupervisionDiscussionMessage> _messages;
  final TextEditingController _replyController = TextEditingController();
  final FocusNode _replyFocusNode = FocusNode();
  OrbitPlatformFile? _replyAttachedFile;

  // Active Reply Target (WhatsApp-style quote context)
  String? _replyTargetId;
  String? _replyTargetAuthor;
  String? _replyTargetContent;

  @override
  void initState() {
    super.initState();
    _messages = List.from(widget.thread.messages);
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
      bytes: bytes ?? Uint8List.fromList('Supervisory Committee Academic Attachment Document ($fileName)\nShared in private supervision discussion.'.codeUnits),
      size: sizeBytes ?? 184500,
    );
    OrbitFilePreviewModal.show(context, file: previewFile);
  }

  void _toggleMessageReaction(int index, String emoji) {
    setState(() {
      final msg = _messages[index];
      final currentReactions = Map<String, int>.from(msg.reactions);
      final current = currentReactions[emoji] ?? 0;
      currentReactions[emoji] = current + 1;
      _messages[index] = msg.copyWith(reactions: currentReactions);
    });
    _notifyUpdate();
  }

  void _postReply() {
    final text = _replyController.text.trim();
    if (text.isEmpty && _replyAttachedFile == null) return;

    final newMsg = SupervisionDiscussionMessage(
      id: 'm_${DateTime.now().millisecondsSinceEpoch}',
      senderName: widget.candidateName,
      senderRole: 'Doctoral Candidate',
      senderInitials: widget.candidateName.split(' ').map((s) => s.isNotEmpty ? s[0] : '').take(2).join(),
      content: text.isNotEmpty ? text : 'Attached document: ${_replyAttachedFile!.name}',
      timestamp: DateTime.now(),
      isFromSupervisor: false,
      attachmentName: _replyAttachedFile?.name,
      repliedToMessageId: _replyTargetId,
      repliedToAuthor: _replyTargetAuthor,
      repliedToContent: _replyTargetContent,
    );

    setState(() {
      _messages.add(newMsg);
      _replyController.clear();
      _replyAttachedFile = null;
      _clearReplyTarget();
    });

    _notifyUpdate();

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Reply posted to private supervisory thread.'),
        backgroundColor: OrbitColors.success,
      ),
    );
  }

  void _notifyUpdate() {
    widget.onThreadUpdated?.call(widget.thread.copyWith(messages: _messages));
  }

  @override
  Widget build(BuildContext context) {
    final t = widget.thread;

    return OrbitWindowModal(
        title: 'Private Supervisory Discussion',
        subtitle: '${t.title} · Committee: ${widget.candidateName} · ${widget.mainSupervisor} · ${widget.coSupervisor}',
        titleIcon: Icons.forum_outlined,
        statusBadge: 'Private Committee',
        statusBadgeVariant: OrbitBadgeVariant.primary,
        normalMaxWidth: 920,
        normalMaxHeight: 820,
        body: SelectionArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(OrbitSpacing.lg),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Thread Header Topic Card
                Container(
                  padding: const EdgeInsets.all(OrbitSpacing.md),
                  decoration: BoxDecoration(
                    color: OrbitColors.blueHorizon.withValues(alpha: 0.04),
                    borderRadius: OrbitSpacing.borderRadiusMd,
                    border: Border.all(color: OrbitColors.blueHorizon.withValues(alpha: 0.25)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Icon(Icons.topic_outlined, size: 16, color: OrbitColors.blueHorizon),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              t.title,
                              style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14.5, color: OrbitColors.blueHorizon),
                            ),
                          ),
                          Text(
                            'Started ${t.createdAt.day}/${t.createdAt.month}/${t.createdAt.year}',
                            style: OrbitTypography.bodySmall(color: OrbitColors.textMuted),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Topic initialized by ${t.starterName} (${t.starterRole}) for private supervisory guidance.',
                        style: OrbitTypography.bodySmall(color: OrbitColors.textSecondary),
                      ),
                      if (t.attachmentName != null) ...[
                        const SizedBox(height: 8),
                        InkWell(
                          onTap: () => _openAttachmentPreview(t.attachmentName!),
                          borderRadius: OrbitSpacing.borderRadiusSm,
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                            decoration: BoxDecoration(
                              color: OrbitColors.surface,
                              borderRadius: OrbitSpacing.borderRadiusSm,
                              border: Border.all(color: OrbitColors.blueHorizon.withValues(alpha: 0.3)),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(Icons.attach_file_rounded, size: 14, color: OrbitColors.blueHorizon),
                                const SizedBox(width: 6),
                                Text(
                                  t.attachmentName!,
                                  style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: OrbitColors.blueHorizon),
                                ),
                                const SizedBox(width: 6),
                                const Text(
                                  '[View File]',
                                  style: TextStyle(fontSize: 10.5, color: OrbitColors.blueHorizon, fontWeight: FontWeight.w700),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),

                const SizedBox(height: OrbitSpacing.md),

                // Message Cards
                ..._messages.asMap().entries.map((entry) {
                  final index = entry.key;
                  final msg = entry.value;

                  return Container(
                    margin: const EdgeInsets.only(bottom: 12),
                    padding: const EdgeInsets.all(OrbitSpacing.md),
                    decoration: BoxDecoration(
                      color: msg.isFromSupervisor ? OrbitColors.surfaceSubdued : OrbitColors.surface,
                      borderRadius: OrbitSpacing.borderRadiusMd,
                      border: Border.all(
                        color: msg.isFromSupervisor ? OrbitColors.blueHorizon.withValues(alpha: 0.2) : OrbitColors.border,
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
                              radius: 14,
                              backgroundColor: msg.isFromSupervisor ? OrbitColors.blueHorizon : OrbitColors.muniraViolet,
                              child: Text(
                                msg.senderInitials,
                                style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.w700),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Wrap(
                                spacing: 6,
                                runSpacing: 4,
                                crossAxisAlignment: WrapCrossAlignment.center,
                                children: [
                                  Text(msg.senderName, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
                                  OrbitBadge(
                                    label: msg.senderRole,
                                    variant: msg.isFromSupervisor ? OrbitBadgeVariant.primary : OrbitBadgeVariant.secondary,
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 6),
                            Text(
                              '${msg.timestamp.day}/${msg.timestamp.month}/${msg.timestamp.year} ${msg.timestamp.hour.toString().padLeft(2, '0')}:${msg.timestamp.minute.toString().padLeft(2, '0')}',
                              style: OrbitTypography.bodySmall(color: OrbitColors.textMuted).copyWith(fontSize: 10.5),
                            ),
                          ],
                        ),
                        if (msg.repliedToContent != null) ...[
                          const SizedBox(height: 8),
                          OrbitReplyQuotedBox(
                            authorName: msg.repliedToAuthor ?? 'Supervisory Committee',
                            content: msg.repliedToContent!,
                          ),
                        ],
                        const SizedBox(height: 8),
                        Text(
                          msg.content,
                          style: OrbitTypography.body(color: OrbitColors.textPrimary).copyWith(fontSize: 13, height: 1.45),
                        ),
                        if (msg.attachmentName != null || msg.attachmentUrl != null) ...[
                          const SizedBox(height: 8),
                          Wrap(
                            spacing: 8,
                            runSpacing: 6,
                            children: [
                              if (msg.attachmentName != null)
                                InkWell(
                                  onTap: () => _openAttachmentPreview(msg.attachmentName!),
                                  borderRadius: OrbitSpacing.borderRadiusSm,
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                                    decoration: BoxDecoration(
                                      color: OrbitColors.surfaceSubdued,
                                      borderRadius: OrbitSpacing.borderRadiusSm,
                                      border: Border.all(color: OrbitColors.border),
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        const Icon(Icons.attachment_rounded, size: 14, color: OrbitColors.blueHorizon),
                                        const SizedBox(width: 6),
                                        Text(
                                          msg.attachmentName!,
                                          style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: OrbitColors.blueHorizon),
                                        ),
                                        const SizedBox(width: 6),
                                        const Icon(Icons.visibility_outlined, size: 12, color: OrbitColors.blueHorizon),
                                      ],
                                    ),
                                  ),
                                ),
                              if (msg.attachmentUrl != null)
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                                  decoration: BoxDecoration(
                                    color: OrbitColors.surfaceSubdued,
                                    borderRadius: OrbitSpacing.borderRadiusSm,
                                    border: Border.all(color: OrbitColors.border),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      const Icon(Icons.link_rounded, size: 14, color: OrbitColors.blueHorizon),
                                      const SizedBox(width: 6),
                                      Text(
                                        msg.attachmentUrl!,
                                        style: const TextStyle(fontSize: 11.5, color: OrbitColors.blueHorizon, decoration: TextDecoration.underline),
                                      ),
                                    ],
                                  ),
                                ),
                            ],
                          ),
                        ],
                        const SizedBox(height: 8),
                        OrbitReactionRow(
                          reactions: msg.reactions,
                          onReactionToggled: (emoji) => _toggleMessageReaction(index, emoji),
                          onReplyClicked: () => _setReplyTarget(msg.id, msg.senderName, msg.content),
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
                    icon: const Icon(Icons.sentiment_satisfied_alt_outlined, color: OrbitColors.blueHorizon, size: 20),
                    tooltip: 'Insert Emoji',
                    onPressed: () {
                      OrbitEmojiPicker.show(
                        context: context,
                        onEmojiSelected: (emoji) {
                          final text = _replyController.text;
                          final selection = _replyController.selection;
                          if (selection.isValid && selection.start >= 0) {
                            final newText = text.replaceRange(selection.start, selection.end, emoji);
                            _replyController.value = TextEditingValue(
                              text: newText,
                              selection: TextSelection.collapsed(offset: selection.start + emoji.length),
                            );
                          } else {
                            _replyController.text = '$text$emoji';
                          }
                        },
                      );
                    },
                  ),
                  IconButton(
                    icon: const Icon(Icons.attach_file_rounded, color: OrbitColors.blueHorizon, size: 20),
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
                            : 'Type your reply to this supervisory committee thread...',
                        border: const OutlineInputBorder(),
                        isDense: true,
                        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                      ),
                    ),
                  ),
                  const SizedBox(width: OrbitSpacing.sm),
                  ElevatedButton.icon(
                    key: const Key('individual_thread_post_reply_button'),
                    onPressed: _postReply,
                    icon: const Icon(Icons.send_rounded, size: 16),
                    label: const Text('Post Reply'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: OrbitColors.blueHorizon,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      );
  }
}
