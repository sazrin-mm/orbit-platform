import 'package:flutter/material.dart';
import '../../design_system/orbit_colors.dart';
import '../../design_system/orbit_spacing.dart';
import '../../design_system/orbit_typography.dart';
import '../services/file_service/orbit_file_service.dart';
import 'orbit_emoji_picker.dart';

/// Reusable universal chat and discussion composer component across ORBIT:
/// - Candidate -> Prospective Supervisor Pre-Nomination Academic Contact;
/// - Supervisor / Academic Case Consultation Chat;
/// - OUMGC Academic Forum / Doctoral Community thread replies;
/// - Group and individual academic discussions.
class OrbitChatComposer extends StatefulWidget {
  const OrbitChatComposer({
    super.key,
    required this.onSend,
    this.hintText = 'Write a message...',
    this.sendButtonLabel = 'Send',
    this.sendButtonIcon = Icons.send_rounded,
    this.maxFileSizeBytes = 15 * 1024 * 1024, // 15 MB
    this.allowedExtensions = const ['pdf', 'doc', 'docx', 'ppt', 'pptx'],
    this.initialAttachment,
    this.quotedContentWidget,
    this.showStorageNote = true,
    this.storageNote = 'Allowed: PDF, DOC, DOCX, PPT, PPTX (Max 15 MB) · Prototype in-memory storage',
    this.focusNode,
  });

  final void Function(String text, OrbitPlatformFile? attachment) onSend;
  final String hintText;
  final String sendButtonLabel;
  final IconData sendButtonIcon;
  final int maxFileSizeBytes;
  final List<String> allowedExtensions;
  final OrbitPlatformFile? initialAttachment;
  final Widget? quotedContentWidget;
  final bool showStorageNote;
  final String storageNote;
  final FocusNode? focusNode;

  @override
  State<OrbitChatComposer> createState() => _OrbitChatComposerState();
}

class _OrbitChatComposerState extends State<OrbitChatComposer> {
  final TextEditingController _textController = TextEditingController();
  late final FocusNode _internalFocusNode;
  OrbitPlatformFile? _selectedAttachment;
  String? _inlineError;

  FocusNode get _effectiveFocusNode => widget.focusNode ?? _internalFocusNode;

  @override
  void initState() {
    super.initState();
    _internalFocusNode = FocusNode();
    _selectedAttachment = widget.initialAttachment;
    _textController.addListener(_onTextChanged);
  }

  void _onTextChanged() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _textController.removeListener(_onTextChanged);
    _textController.dispose();
    if (widget.focusNode == null) {
      _internalFocusNode.dispose();
    }
    super.dispose();
  }

  @visibleForTesting
  OrbitPlatformFile? get selectedFile => _selectedAttachment;

  @visibleForTesting
  void handleFilePicked(OrbitPlatformFile file) {
    setState(() => _inlineError = null);
    final ext = file.cleanExtension;
    if (!widget.allowedExtensions.contains(ext)) {
      setState(() {
        _inlineError =
            'Unsupported file format (.$ext). Only ${widget.allowedExtensions.map((e) => e.toUpperCase()).join(", ")} documents are accepted.';
      });
      return;
    }
    if (file.size > widget.maxFileSizeBytes) {
      setState(() {
        final limitMb = (widget.maxFileSizeBytes / (1024 * 1024)).toStringAsFixed(0);
        _inlineError =
            'File size (${file.formattedSize}) exceeds the $limitMb MB limit. Please compress or select a smaller file.';
      });
      return;
    }
    setState(() {
      _selectedAttachment = file;
      _inlineError = null;
    });
  }

  Future<void> _handlePickFile() async {
    setState(() => _inlineError = null);
    final res = await OrbitFileService.pickDocument(
      allowedExtensions: widget.allowedExtensions,
      maxSizeBytes: widget.maxFileSizeBytes,
    );

    if (res.isSuccess && res.file != null) {
      handleFilePicked(res.file!);
    } else if (res.errorMessage != null) {
      setState(() => _inlineError = res.errorMessage);
    }
  }

  void _handleRemoveAttachment() {
    setState(() {
      _selectedAttachment = null;
      _inlineError = null;
    });
  }

  void _handleSend() {
    final text = _textController.text.trim();
    if (text.isEmpty && _selectedAttachment == null) return;

    final fileToSend = _selectedAttachment;
    _textController.clear();
    setState(() {
      _selectedAttachment = null;
      _inlineError = null;
    });

    widget.onSend(text, fileToSend);
  }

  @override
  Widget build(BuildContext context) {
    final canSend = _textController.text.trim().isNotEmpty || _selectedAttachment != null;

    return Container(
      padding: const EdgeInsets.all(OrbitSpacing.md),
      decoration: BoxDecoration(
        color: OrbitColors.surface,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: OrbitColors.border),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Optional Quoted Context preview
          if (widget.quotedContentWidget != null) widget.quotedContentWidget!,

          // Inline Error Banner
          if (_inlineError != null) ...[
            Container(
              margin: const EdgeInsets.only(bottom: 8),
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: OrbitColors.error.withValues(alpha: 0.08),
                borderRadius: OrbitSpacing.borderRadiusSm,
                border: Border.all(color: OrbitColors.error.withValues(alpha: 0.4)),
              ),
              child: Row(
                children: [
                  const Icon(Icons.error_outline_rounded, size: 14, color: OrbitColors.error),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      _inlineError!,
                      style: const TextStyle(fontSize: 11.5, color: OrbitColors.error, fontWeight: FontWeight.w600),
                    ),
                  ),
                  InkWell(
                    onTap: () => setState(() => _inlineError = null),
                    child: const Icon(Icons.close_rounded, size: 14, color: OrbitColors.error),
                  ),
                ],
              ),
            ),
          ],

          // Selected Attachment Preview Chip
          if (_selectedAttachment != null) ...[
            Container(
              margin: const EdgeInsets.only(bottom: 8),
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: OrbitColors.blueHorizon.withValues(alpha: 0.08),
                borderRadius: OrbitSpacing.borderRadiusSm,
                border: Border.all(color: OrbitColors.blueHorizon.withValues(alpha: 0.3)),
              ),
              child: Row(
                children: [
                  Icon(
                    _selectedAttachment!.isPdf
                        ? Icons.picture_as_pdf
                        : Icons.description_outlined,
                    size: 16,
                    color: _selectedAttachment!.isPdf ? OrbitColors.error : OrbitColors.blueHorizon,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          'Research Summary / Synopsis: ${_selectedAttachment!.name}',
                          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: OrbitColors.blueHorizon),
                          overflow: TextOverflow.ellipsis,
                        ),
                        Text(
                          '${_selectedAttachment!.cleanExtension.toUpperCase()} · ${_selectedAttachment!.formattedSize}',
                          style: OrbitTypography.bodySmall(color: OrbitColors.textMuted).copyWith(fontSize: 10.5),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 6),
                  IconButton(
                    icon: const Icon(Icons.close_rounded, size: 16, color: OrbitColors.critical),
                    tooltip: 'Remove attachment',
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(),
                    onPressed: _handleRemoveAttachment,
                  ),
                ],
              ),
            ),
          ],

          // Input Control Row (Text field + Action buttons)
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              // Emoji Picker Action Button
              IconButton(
                icon: const Icon(Icons.sentiment_satisfied_alt_outlined, size: 20, color: OrbitColors.blueHorizon),
                tooltip: 'Insert Emoji',
                onPressed: () {
                  OrbitEmojiPicker.show(
                    context: context,
                    onEmojiSelected: (emoji) {
                      OrbitEmojiPicker.insertAtCursor(_textController, emoji);
                    },
                  );
                },
              ),

              // File Attachment Action Button
              IconButton(
                icon: const Icon(Icons.attach_file_rounded, size: 20, color: OrbitColors.blueHorizon),
                tooltip: 'Attach File',
                onPressed: _handlePickFile,
              ),

              const SizedBox(width: 4),

              // Message Input Field
              Expanded(
                child: TextField(
                  controller: _textController,
                  focusNode: _effectiveFocusNode,
                  keyboardType: TextInputType.multiline,
                  minLines: 1,
                  maxLines: 4,
                  style: const TextStyle(fontSize: 13),
                  decoration: InputDecoration(
                    hintText: widget.hintText,
                    hintStyle: const TextStyle(fontSize: 13, color: OrbitColors.textMuted),
                    isDense: true,
                    contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                      borderSide: const BorderSide(color: OrbitColors.border),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                      borderSide: const BorderSide(color: OrbitColors.blueHorizon, width: 1.5),
                    ),
                  ),
                ),
              ),

              const SizedBox(width: 8),

              // Send Button
              ElevatedButton.icon(
                onPressed: canSend ? _handleSend : null,
                icon: Icon(widget.sendButtonIcon, size: 14),
                label: Text(widget.sendButtonLabel),
                style: ElevatedButton.styleFrom(
                  backgroundColor: OrbitColors.blueHorizon,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                  elevation: 0,
                ),
              ),
            ],
          ),

          // Prototype disclaimer & size limit banner
          if (widget.showStorageNote) ...[
            const SizedBox(height: 6),
            Wrap(
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                const Icon(Icons.info_outline_rounded, size: 11, color: OrbitColors.textMuted),
                const SizedBox(width: 4),
                Text(
                  widget.storageNote,
                  style: OrbitTypography.bodySmall(color: OrbitColors.textMuted).copyWith(fontSize: 10.5),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
