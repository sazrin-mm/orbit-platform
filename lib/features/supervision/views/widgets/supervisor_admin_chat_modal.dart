import 'package:flutter/material.dart';
import '../../../../design_system/orbit_colors.dart';
import '../../../../design_system/orbit_spacing.dart';
import '../../../../design_system/orbit_typography.dart';
import '../../../../shared/services/file_service/orbit_file_preview_modal.dart';
import '../../../../shared/services/file_service/orbit_platform_file.dart';
import '../../../../shared/widgets/orbit_badge.dart';
import '../../../../shared/widgets/orbit_chat_composer.dart';
import '../../../applications/view_models/applications_view_model.dart';

class ChatMessage {
  ChatMessage({
    required this.id,
    required this.senderName,
    required this.senderRole,
    required this.timestamp,
    required this.text,
    this.isCurrentUser = false,
    this.attachmentName,
    this.attachmentFile,
    this.isOfficialEmailCopy = false,
  });

  final String id;
  final String senderName;
  final String senderRole;
  final DateTime timestamp;
  final String text;
  final bool isCurrentUser;
  final String? attachmentName;
  final OrbitPlatformFile? attachmentFile;
  final bool isOfficialEmailCopy;
}

/// Modal for Supervisor - Admin / Postgraduate Centre Case Consultation Chat.
class SupervisorAdminChatModal extends StatefulWidget {
  const SupervisorAdminChatModal({
    super.key,
    required this.viewModel,
    required this.supervisorName,
    this.initialCandidateId,
    this.initialCandidateName,
  });

  final ApplicationsViewModel viewModel;
  final String supervisorName;
  final String? initialCandidateId;
  final String? initialCandidateName;

  static Future<void> show(
    BuildContext context, {
    required ApplicationsViewModel viewModel,
    required String supervisorName,
    String? initialCandidateId,
    String? initialCandidateName,
  }) {
    return showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => SupervisorAdminChatModal(
        viewModel: viewModel,
        supervisorName: supervisorName,
        initialCandidateId: initialCandidateId,
        initialCandidateName: initialCandidateName,
      ),
    );
  }

  @override
  State<SupervisorAdminChatModal> createState() => _SupervisorAdminChatModalState();
}

class _SupervisorAdminChatModalState extends State<SupervisorAdminChatModal> {
  late String _selectedCaseContext;
  final _scrollController = ScrollController();
  bool _sendEmailCopy = true;

  late List<ChatMessage> _messages;

  @override
  void initState() {
    super.initState();
    _selectedCaseContext = widget.initialCandidateName != null
        ? '${widget.initialCandidateName} (${widget.initialCandidateId ?? "General"})'
        : 'Ahmad Razak Bin Ismail (CGS-2023-8819)';

    _messages = [
      ChatMessage(
        id: 'msg-1',
        senderName: 'OUMGC Postgraduate Secretariat',
        senderRole: 'Admin / CGS',
        timestamp: DateTime.now().subtract(const Duration(days: 2, hours: 4)),
        text: 'Greetings Prof. Dr. Hamzah. PGR12-1 dossier for candidate Ahmad Razak has reached supervisor verification stage. Please endorse readiness when ready.',
        isCurrentUser: false,
      ),
      ChatMessage(
        id: 'msg-2',
        senderName: widget.supervisorName,
        senderRole: 'Main Supervisor',
        timestamp: DateTime.now().subtract(const Duration(days: 1, hours: 2)),
        text: 'Noted CGS Secretariat. I have reviewed the candidate draft. Chapter 2 conceptual model is refined. Attaching supervisor summary sheet.',
        isCurrentUser: true,
        attachmentName: 'Supervisor_Evaluation_Summary_Razak.pdf',
        isOfficialEmailCopy: true,
      ),
      ChatMessage(
        id: 'msg-3',
        senderName: 'Dr. Noraini (Faculty PG Coordinator)',
        senderRole: 'PG Coordinator',
        timestamp: DateTime.now().subtract(const Duration(hours: 5)),
        text: 'Received with thanks. Proposal Defence panel nomination will be tabled at the upcoming Faculty Postgraduate Committee (FPC) meeting.',
        isCurrentUser: false,
      ),
    ];
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: OrbitColors.surface,
      insetPadding: const EdgeInsets.symmetric(horizontal: 40, vertical: 24),
      shape: RoundedRectangleBorder(borderRadius: OrbitSpacing.borderRadiusLg),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 860, maxHeight: 750),
        child: Column(
          children: [
            // Header
            Container(
              padding: const EdgeInsets.all(OrbitSpacing.lg),
              decoration: const BoxDecoration(
                color: OrbitColors.surfaceSubdued,
                borderRadius: BorderRadius.vertical(top: Radius.circular(12)),
                border: Border(bottom: BorderSide(color: OrbitColors.border)),
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: OrbitColors.blueHorizon.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Icon(Icons.forum_outlined, color: OrbitColors.blueHorizon, size: 24),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Supervisor & CGS Admin Consultation Desk', style: OrbitTypography.sectionTitle()),
                        const SizedBox(height: 2),
                        Text(
                          'Direct channel for candidature issues, thesis examination inquiries & governance support',
                          style: OrbitTypography.bodySmall(color: OrbitColors.textMuted),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close_rounded),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
            ),

            // Case Selector Banner
            Container(
              padding: const EdgeInsets.symmetric(horizontal: OrbitSpacing.lg, vertical: 10),
              decoration: const BoxDecoration(
                color: OrbitColors.surface,
                border: Border(bottom: BorderSide(color: OrbitColors.border)),
              ),
              child: Row(
                children: [
                  const Icon(Icons.folder_shared_outlined, size: 18, color: OrbitColors.blueHorizon),
                  const SizedBox(width: 8),
                  const Text('Linked Candidature Case:', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
                  const SizedBox(width: 12),
                  Expanded(
                    child: DropdownButtonHideUnderline(
                      child: DropdownButton<String>(
                        value: _selectedCaseContext,
                        isDense: true,
                        style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: OrbitColors.textPrimary),
                        items: const [
                          DropdownMenuItem(
                            value: 'Ahmad Razak Bin Ismail (CGS-2023-8819)',
                            child: Text('Ahmad Razak Bin Ismail (CGS-2023-8819) · PhD Education · PGR12-1'),
                          ),
                          DropdownMenuItem(
                            value: 'Chong Mei Ling (CAND-8821)',
                            child: Text('Chong Mei Ling (CAND-8821) · PhD Education · Proposal Stage'),
                          ),
                          DropdownMenuItem(
                            value: 'Siti Hajar binti Osman (CGS-2022-7712)',
                            child: Text('Siti Hajar binti Osman (CGS-2022-7712) · PhD Education · Viva Stage'),
                          ),
                          DropdownMenuItem(
                            value: 'Nur Aisyah binti Mohd Yusof (CGS-2024-9102)',
                            child: Text('Nur Aisyah binti Mohd Yusof (CGS-2024-9102) · PhD BA · PGR01'),
                          ),
                          DropdownMenuItem(
                            value: 'General Postgraduate Inquiry',
                            child: Text('General Academic Governance Inquiry'),
                          ),
                        ],
                        onChanged: (v) {
                          if (v != null) setState(() => _selectedCaseContext = v);
                        },
                      ),
                    ),
                  ),
                  OrbitBadge(
                    label: 'Active Case Thread',
                    variant: OrbitBadgeVariant.primary,
                  ),
                ],
              ),
            ),

            // Chat Messages List
            Expanded(
              child: ListView.builder(
                controller: _scrollController,
                padding: const EdgeInsets.all(OrbitSpacing.lg),
                itemCount: _messages.length,
                itemBuilder: (context, index) {
                  final msg = _messages[index];
                  return _buildMessageBubble(msg);
                },
              ),
            ),

            // Input Area with Reusable OrbitChatComposer
            Container(
              padding: const EdgeInsets.all(OrbitSpacing.md),
              decoration: const BoxDecoration(
                color: OrbitColors.surfaceSubdued,
                borderRadius: BorderRadius.vertical(bottom: Radius.circular(12)),
                border: Border(top: BorderSide(color: OrbitColors.border)),
              ),
              child: Column(
                children: [
                  OrbitChatComposer(
                    hintText: 'Type your message to CGS Admin / PG Coordinator...',
                    sendButtonLabel: 'Send Message',
                    storageNote: 'Attach Reference Document · PDF, DOC, DOCX, PPT, PPTX (Max 15 MB) · Prototype in-memory',
                    onSend: (text, file) {
                      final newMsg = ChatMessage(
                        id: 'msg-${DateTime.now().millisecondsSinceEpoch}',
                        senderName: widget.supervisorName,
                        senderRole: 'Supervisor',
                        timestamp: DateTime.now(),
                        text: text.isNotEmpty ? text : 'Attached document for case file.',
                        isCurrentUser: true,
                        attachmentName: file?.name,
                        attachmentFile: file,
                        isOfficialEmailCopy: _sendEmailCopy,
                      );

                      setState(() {
                        _messages.add(newMsg);
                      });

                      WidgetsBinding.instance.addPostFrameCallback((_) {
                        if (_scrollController.hasClients) {
                          _scrollController.animateTo(
                            _scrollController.position.maxScrollExtent,
                            duration: const Duration(milliseconds: 300),
                            curve: Curves.easeOut,
                          );
                        }
                      });

                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          backgroundColor: OrbitColors.blueHorizon,
                          content: Text(
                            _sendEmailCopy
                                ? 'Message sent and dispatched to OUM Secretariat email gateway.'
                                : 'Message sent to case consultation thread.',
                          ),
                          duration: const Duration(seconds: 2),
                        ),
                      );
                    },
                  ),
                  const SizedBox(height: 6),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: [
                          Checkbox(
                            value: _sendEmailCopy,
                            onChanged: (v) => setState(() => _sendEmailCopy = v ?? false),
                            materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            visualDensity: VisualDensity.compact,
                          ),
                          const Text(
                            'Dispatch notification copy to official OUM email gateway',
                            style: TextStyle(fontSize: 11, color: OrbitColors.textMuted),
                          ),
                        ],
                      ),
                      Text(
                        'Audit Trail Logged · Case ID: ${_selectedCaseContext.split(' ').first}',
                        style: OrbitTypography.bodySmall(color: OrbitColors.textMuted).copyWith(fontSize: 10.5),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMessageBubble(ChatMessage msg) {
    return Align(
      alignment: msg.isCurrentUser ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        constraints: const BoxConstraints(maxWidth: 580),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: msg.isCurrentUser ? OrbitColors.blueHorizon.withValues(alpha: 0.1) : OrbitColors.surfaceSubdued,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: msg.isCurrentUser ? OrbitColors.blueHorizon.withValues(alpha: 0.3) : OrbitColors.border,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    Text(
                      msg.senderName,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: msg.isCurrentUser ? OrbitColors.blueHorizon : OrbitColors.textPrimary,
                      ),
                    ),
                    const SizedBox(width: 6),
                    OrbitBadge(
                      label: msg.senderRole,
                      variant: msg.isCurrentUser ? OrbitBadgeVariant.primary : OrbitBadgeVariant.secondary,
                    ),
                  ],
                ),
                Text(
                  '${msg.timestamp.hour.toString().padLeft(2, '0')}:${msg.timestamp.minute.toString().padLeft(2, '0')}',
                  style: OrbitTypography.bodySmall(color: OrbitColors.textMuted).copyWith(fontSize: 10),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              msg.text,
              style: const TextStyle(fontSize: 12.5, color: OrbitColors.textPrimary),
            ),
            if (msg.attachmentName != null) ...[
              const SizedBox(height: 8),
              InkWell(
                onTap: () {
                  final preview = msg.attachmentFile ??
                      OrbitPlatformFile(
                        name: msg.attachmentName!,
                        size: 240000,
                      );
                  OrbitFilePreviewModal.show(context, file: preview);
                },
                borderRadius: BorderRadius.circular(6),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    color: OrbitColors.surface,
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(color: OrbitColors.border),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        msg.attachmentName!.endsWith('.pdf') ? Icons.picture_as_pdf : Icons.description_outlined,
                        color: msg.attachmentName!.endsWith('.pdf') ? OrbitColors.error : OrbitColors.blueHorizon,
                        size: 16,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        msg.attachmentName!,
                        style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: OrbitColors.blueHorizon),
                      ),
                      const SizedBox(width: 6),
                      const Icon(Icons.visibility_outlined, size: 13, color: OrbitColors.blueHorizon),
                    ],
                  ),
                ),
              ),
            ],
            if (msg.isOfficialEmailCopy) ...[
              const SizedBox(height: 6),
              Row(
                children: [
                  const Icon(Icons.mark_email_read_outlined, size: 12, color: OrbitColors.success),
                  const SizedBox(width: 4),
                  Text(
                    'Dispatched to OUM Email Gateway',
                    style: TextStyle(fontSize: 10, color: OrbitColors.success.withValues(alpha: 0.9), fontWeight: FontWeight.w500),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}
