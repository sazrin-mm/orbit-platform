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

/// Modal to start a new discussion topic in the Supervisor Group Forum.
/// Automatically binds to candidate's authoritative candidature stage (e.g. Proposal Development Stage).
class GroupDiscussionModal extends StatefulWidget {
  const GroupDiscussionModal({
    super.key,
    required this.mainSupervisor,
    required this.candidateName,
    required this.candidateStage,
    this.onPostCreated,
  });

  final String mainSupervisor;
  final String candidateName;
  final String candidateStage;
  final ValueChanged<SupervisorGroupPost>? onPostCreated;

  static Future<void> show(
    BuildContext context, {
    required String mainSupervisor,
    required String candidateName,
    required String candidateStage,
    ValueChanged<SupervisorGroupPost>? onPostCreated,
  }) {
    return showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => GroupDiscussionModal(
        mainSupervisor: mainSupervisor,
        candidateName: candidateName,
        candidateStage: candidateStage,
        onPostCreated: onPostCreated,
      ),
    );
  }

  @override
  State<GroupDiscussionModal> createState() => _GroupDiscussionModalState();
}

class _GroupDiscussionModalState extends State<GroupDiscussionModal> {
  final TextEditingController _titleController = TextEditingController();
  final TextEditingController _contentController = TextEditingController();
  final TextEditingController _linkController = TextEditingController();
  OrbitPlatformFile? _attachedFile;
  String _selectedCategory = 'Research Methodology';
  String? _errorMessage;

  final List<String> _categories = [
    'Research Methodology',
    'Proposal Development & Instruments',
    'Literature Review & Conceptual Frameworks',
    'Data Analysis & Tools (SmartPLS / SPSS)',
    'Viva Preparation & Defence Tips',
    'Academic Writing & References',
  ];

  @override
  void dispose() {
    _titleController.dispose();
    _contentController.dispose();
    _linkController.dispose();
    super.dispose();
  }

  void _insertEmoji(String emoji) {
    final text = _contentController.text;
    final selection = _contentController.selection;
    if (selection.isValid && selection.start >= 0) {
      final newText = text.replaceRange(selection.start, selection.end, emoji);
      _contentController.value = TextEditingValue(
        text: newText,
        selection: TextSelection.collapsed(offset: selection.start + emoji.length),
      );
    } else {
      _contentController.text = '$text$emoji';
    }
  }

  Future<void> _pickAttachment() async {
    final res = await OrbitFileService.pickDocument();
    if (res.isSuccess && res.file != null) {
      setState(() => _attachedFile = res.file);
    }
  }

  void _submit() {
    final title = _titleController.text.trim();
    final content = _contentController.text.trim();

    if (title.isEmpty) {
      setState(() => _errorMessage = 'Please enter a discussion topic title.');
      return;
    }
    if (content.isEmpty) {
      setState(() => _errorMessage = 'Please enter your message or question.');
      return;
    }

    final newPost = SupervisorGroupPost(
      id: 'gp_${DateTime.now().millisecondsSinceEpoch}',
      authorName: widget.candidateName,
      authorRole: 'Doctoral Candidate',
      authorInitials: widget.candidateName.split(' ').map((s) => s.isNotEmpty ? s[0] : '').take(2).join(),
      authorStage: widget.candidateStage, // Authoritatively derived from candidate stage
      title: title,
      content: content,
      category: _selectedCategory,
      createdAt: DateTime.now(),
      attachmentName: _attachedFile?.name,
      linkUrl: _linkController.text.trim().isNotEmpty ? _linkController.text.trim() : null,
    );

    widget.onPostCreated?.call(newPost);

    Navigator.of(context).pop();
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Discussion posted to Supervisor Group Forum.'),
        backgroundColor: OrbitColors.success,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return OrbitWindowModal(
      title: 'Start New Group Discussion',
      subtitle: '${widget.mainSupervisor} — Cohort Peer Discussion',
      titleIcon: Icons.add_comment_rounded,
      versionBadge: 'Supervision Group',
      statusBadge: widget.candidateStage,
      statusBadgeVariant: OrbitBadgeVariant.primary,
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
                border: Border.all(color: OrbitColors.critical.withValues(alpha: 0.4)),
              ),
              child: Row(
                children: [
                  const Icon(Icons.error_outline_rounded, color: OrbitColors.critical, size: 18),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(_errorMessage!, style: const TextStyle(color: OrbitColors.critical, fontSize: 12)),
                  ),
                ],
              ),
            ),
            const SizedBox(height: OrbitSpacing.md),
          ],

          // Candidature Stage (Auto-Derived & Locked)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: OrbitColors.blueHorizon.withValues(alpha: 0.05),
              borderRadius: OrbitSpacing.borderRadiusSm,
              border: Border.all(color: OrbitColors.blueHorizon.withValues(alpha: 0.2)),
            ),
            child: Wrap(
              spacing: 6,
              runSpacing: 4,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                const Icon(Icons.lock_clock_outlined, size: 16, color: OrbitColors.blueHorizon),
                Text(
                  'Topic Candidature Stage: ',
                  style: OrbitTypography.bodySmall(color: OrbitColors.textSecondary),
                ),
                Text(
                  widget.candidateStage,
                  style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: OrbitColors.blueHorizon),
                ),
                const Text('(Auto-derived from Candidature 360)', style: TextStyle(fontSize: 10.5, color: OrbitColors.textMuted)),
              ],
            ),
          ),

          const SizedBox(height: OrbitSpacing.md),

          // Category Selector
          Text('TOPIC CATEGORY', style: OrbitTypography.tableHeader()),
          const SizedBox(height: 4),
          DropdownButtonFormField<String>(
            initialValue: _selectedCategory,
            decoration: const InputDecoration(isDense: true, border: OutlineInputBorder()),
            items: _categories.map((c) => DropdownMenuItem(value: c, child: Text(c, style: const TextStyle(fontSize: 13)))).toList(),
            onChanged: (val) => setState(() => _selectedCategory = val ?? _selectedCategory),
          ),

          const SizedBox(height: OrbitSpacing.md),

          // Title
          Text('DISCUSSION TITLE', style: OrbitTypography.tableHeader()),
          const SizedBox(height: 4),
          TextField(
            controller: _titleController,
            decoration: const InputDecoration(
              hintText: 'e.g., Question on pilot sampling size for structural equation model...',
              isDense: true,
              border: OutlineInputBorder(),
            ),
          ),

          const SizedBox(height: OrbitSpacing.md),

          // Content
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('MESSAGE / QUESTION DETAILS', style: OrbitTypography.tableHeader()),
              IconButton(
                icon: const Icon(Icons.sentiment_satisfied_alt_outlined, color: OrbitColors.blueHorizon, size: 18),
                tooltip: 'Insert Emoji',
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(),
                onPressed: () => OrbitEmojiPicker.show(context: context, onEmojiSelected: _insertEmoji),
              ),
            ],
          ),
          const SizedBox(height: 4),
          TextField(
            controller: _contentController,
            maxLines: 4,
            decoration: const InputDecoration(
              hintText: 'Explain your question or share research context for Prof. Hamzah and cohort peers...',
              border: OutlineInputBorder(),
              isDense: true,
            ),
          ),

          const SizedBox(height: OrbitSpacing.md),

          // Real Attachment & Link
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
                        label: const Text('Attach File / Dataset'),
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
                    Text('OPTIONAL EXTERNAL LINK', style: OrbitTypography.tableHeader()),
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
            label: const Text('Post to Group Forum'),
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
