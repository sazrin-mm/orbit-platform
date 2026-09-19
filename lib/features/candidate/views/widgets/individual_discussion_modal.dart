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

/// Modal to start a new private discussion topic in the Individual Supervision Workspace.
/// Private to Candidate + Appointed Supervisory Committee (Prof. Hamzah + Dr. Noraini).
class IndividualDiscussionModal extends StatefulWidget {
  const IndividualDiscussionModal({
    super.key,
    required this.mainSupervisor,
    required this.coSupervisor,
    required this.candidateName,
    this.onDiscussionCreated,
    this.onThreadCreated,
  });

  final String mainSupervisor;
  final String coSupervisor;
  final String candidateName;
  final ValueChanged<SupervisionDiscussionMessage>? onDiscussionCreated;
  final ValueChanged<IndividualSupervisionThread>? onThreadCreated;

  static Future<void> show(
    BuildContext context, {
    required String mainSupervisor,
    required String coSupervisor,
    required String candidateName,
    ValueChanged<SupervisionDiscussionMessage>? onDiscussionCreated,
    ValueChanged<IndividualSupervisionThread>? onThreadCreated,
  }) {
    return showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => IndividualDiscussionModal(
        mainSupervisor: mainSupervisor,
        coSupervisor: coSupervisor,
        candidateName: candidateName,
        onDiscussionCreated: onDiscussionCreated,
        onThreadCreated: onThreadCreated,
      ),
    );
  }

  @override
  State<IndividualDiscussionModal> createState() => _IndividualDiscussionModalState();
}

class _IndividualDiscussionModalState extends State<IndividualDiscussionModal> {
  final TextEditingController _topicController = TextEditingController();
  final TextEditingController _messageController = TextEditingController();
  final TextEditingController _linkController = TextEditingController();
  OrbitPlatformFile? _attachedFile;
  String? _errorMessage;

  @override
  void dispose() {
    _topicController.dispose();
    _messageController.dispose();
    _linkController.dispose();
    super.dispose();
  }

  void _insertEmoji(String emoji) {
    final text = _messageController.text;
    final selection = _messageController.selection;
    if (selection.isValid && selection.start >= 0) {
      final newText = text.replaceRange(selection.start, selection.end, emoji);
      _messageController.value = TextEditingValue(
        text: newText,
        selection: TextSelection.collapsed(offset: selection.start + emoji.length),
      );
    } else {
      _messageController.text = '$text$emoji';
    }
  }

  Future<void> _pickAttachment() async {
    final res = await OrbitFileService.pickDocument();
    if (res.isSuccess && res.file != null) {
      setState(() => _attachedFile = res.file);
    }
  }

  void _submit() {
    final topic = _topicController.text.trim();
    final message = _messageController.text.trim();

    if (topic.isEmpty) {
      setState(() => _errorMessage = 'Please enter a discussion subject / topic.');
      return;
    }
    if (message.isEmpty) {
      setState(() => _errorMessage = 'Please enter your message for your supervisory committee.');
      return;
    }

    final initialMessage = SupervisionDiscussionMessage(
      id: 'm_${DateTime.now().millisecondsSinceEpoch}',
      senderName: widget.candidateName,
      senderRole: 'Doctoral Candidate',
      senderInitials: widget.candidateName.split(' ').map((s) => s.isNotEmpty ? s[0] : '').take(2).join(),
      content: message,
      timestamp: DateTime.now(),
      isFromSupervisor: false,
      attachmentName: _attachedFile?.name,
      attachmentUrl: _linkController.text.trim().isNotEmpty ? _linkController.text.trim() : null,
      topicTitle: topic,
    );

    final newThread = IndividualSupervisionThread(
      id: 'th_${DateTime.now().millisecondsSinceEpoch}',
      title: topic,
      starterName: widget.candidateName,
      starterRole: 'Doctoral Candidate',
      starterInitials: widget.candidateName.split(' ').map((s) => s.isNotEmpty ? s[0] : '').take(2).join(),
      createdAt: DateTime.now(),
      messages: [initialMessage],
      attachmentName: _attachedFile?.name,
      linkUrl: _linkController.text.trim().isNotEmpty ? _linkController.text.trim() : null,
    );

    widget.onDiscussionCreated?.call(initialMessage);
    widget.onThreadCreated?.call(newThread);

    Navigator.of(context).pop();
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Private discussion topic submitted to Supervisory Committee.'),
        backgroundColor: OrbitColors.success,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return OrbitWindowModal(
      title: 'Start Private Supervision Topic',
      subtitle: 'Private Committee Room: ${widget.candidateName} · ${widget.mainSupervisor} · ${widget.coSupervisor}',
      titleIcon: Icons.forum_outlined,
      versionBadge: 'Private Room',
      statusBadge: 'Individual Supervision',
      statusBadgeVariant: OrbitBadgeVariant.secondary,
      normalMaxWidth: 820,
      normalMaxHeight: 820,
      body: ListView(
        padding: const EdgeInsets.all(OrbitSpacing.lg),
        children: [
          if (_errorMessage != null) ...[
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: OrbitColors.critical.withValues(alpha: 0.1),
                borderRadius: OrbitSpacing.borderRadiusMd,
                border: Border.all(color: OrbitColors.critical.withValues(alpha: 0.3)),
              ),
              child: Row(
                children: [
                  const Icon(Icons.error_outline_rounded, color: OrbitColors.critical, size: 18),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(_errorMessage!, style: const TextStyle(color: OrbitColors.critical, fontSize: 12.5)),
                  ),
                ],
              ),
            ),
            const SizedBox(height: OrbitSpacing.md),
          ],

          // Discussion Topic / Subject
          Text('SUBJECT / TOPIC', style: OrbitTypography.tableHeader()),
          const SizedBox(height: 4),
          TextField(
            controller: _topicController,
            decoration: const InputDecoration(
              hintText: 'e.g., Sampling Methodology & Instrument Validation for Chapter 3',
              border: OutlineInputBorder(),
              isDense: true,
            ),
          ),

          const SizedBox(height: OrbitSpacing.md),

          // Message Body & Emoji Bar
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('MESSAGE CONTENT', style: OrbitTypography.tableHeader()),
              Row(
                children: [
                  IconButton(
                    icon: const Icon(Icons.sentiment_satisfied_alt_outlined, size: 18, color: OrbitColors.blueHorizon),
                    tooltip: 'Insert Emoji',
                    visualDensity: VisualDensity.compact,
                    onPressed: () {
                      OrbitEmojiPicker.show(
                        context: context,
                        onEmojiSelected: _insertEmoji,
                      );
                    },
                  ),
                  const SizedBox(width: 4),
                  OrbitQuickReactionPills(onEmojiSelected: _insertEmoji),
                ],
              ),
            ],
          ),
          const SizedBox(height: 4),
          TextField(
            controller: _messageController,
            maxLines: 5,
            decoration: const InputDecoration(
              hintText: 'Write your message, methodology question, or research update for Prof. Hamzah and Dr. Noraini...',
              border: OutlineInputBorder(),
              isDense: true,
            ),
          ),

          const SizedBox(height: OrbitSpacing.md),

          // Real Attachment & External Link
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('ATTACHMENT FILE (OPTIONAL)', style: OrbitTypography.tableHeader()),
                    const SizedBox(height: 4),
                    if (_attachedFile != null)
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
                                  Text(_attachedFile!.name, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600), overflow: TextOverflow.ellipsis),
                                  Text(_attachedFile!.formattedSize, style: const TextStyle(fontSize: 10.5, color: OrbitColors.textMuted)),
                                ],
                              ),
                            ),
                            TextButton(
                              onPressed: () => OrbitFilePreviewModal.show(context, file: _attachedFile!),
                              child: const Text('View', style: TextStyle(fontSize: 11)),
                            ),
                            IconButton(
                              icon: const Icon(Icons.close_rounded, size: 16, color: OrbitColors.critical),
                              tooltip: 'Remove',
                              onPressed: () => setState(() => _attachedFile = null),
                            ),
                          ],
                        ),
                      )
                    else
                      OutlinedButton.icon(
                        onPressed: _pickAttachment,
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
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('OPTIONAL LINK / GOOGLE DRIVE', style: OrbitTypography.tableHeader()),
                    const SizedBox(height: 4),
                    TextField(
                      controller: _linkController,
                      decoration: const InputDecoration(
                        hintText: 'https://docs.google.com/...',
                        isDense: true,
                        border: OutlineInputBorder(),
                        prefixIcon: Icon(Icons.link_rounded, size: 18),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
      footer: Row(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          const SizedBox(width: OrbitSpacing.md),
          ElevatedButton.icon(
            onPressed: _submit,
            icon: const Icon(Icons.send_rounded, size: 16),
            label: const Text('Post Discussion'),
            style: ElevatedButton.styleFrom(
              backgroundColor: OrbitColors.blueHorizon,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
            ),
          ),
        ],
      ),
    );
  }
}
