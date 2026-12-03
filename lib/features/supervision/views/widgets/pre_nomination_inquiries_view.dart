import 'package:flutter/material.dart';
import '../../../../design_system/orbit_colors.dart';
import '../../../../design_system/orbit_spacing.dart';
import '../../../../design_system/orbit_typography.dart';
import '../../../../shared/services/file_service/orbit_file_preview_modal.dart';
import '../../../../shared/services/file_service/orbit_platform_file.dart';
import '../../../../shared/widgets/orbit_badge.dart';
import '../../../../shared/widgets/orbit_card.dart';
import '../../../../shared/widgets/orbit_chat_composer.dart';
import '../../../candidate/data/pre_nomination_inquiry_repository.dart';

/// Recipient-side Prospective Pre-Nomination Inquiries view for Supervisor Workspace.
///
/// Strictly isolated from active supervisee Supervisory Chat.
/// Displays inquiries directed to the active supervisor, supports research synopsis
/// attachment preview/download, and provides in-thread replies.
class PreNominationInquiriesView extends StatefulWidget {
  const PreNominationInquiriesView({
    super.key,
    required this.supervisorAcademicId,
    required this.supervisorName,
    this.initialCandidateId,
    this.onThreadSelected,
  });

  final String supervisorAcademicId;
  final String supervisorName;
  final String? initialCandidateId;
  final ValueChanged<String>? onThreadSelected;

  @override
  State<PreNominationInquiriesView> createState() => _PreNominationInquiriesViewState();
}

class _PreNominationInquiriesViewState extends State<PreNominationInquiriesView> {
  String? _selectedThreadKey;
  final ScrollController _messagesScrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    _initSelection();
  }

  void _initSelection() {
    final threads = _getThreads();
    if (threads.isEmpty) {
      _selectedThreadKey = null;
      return;
    }

    if (widget.initialCandidateId != null) {
      final match = threads.firstWhere(
        (t) => t.candidateId.toLowerCase() == widget.initialCandidateId!.toLowerCase(),
        orElse: () => threads.first,
      );
      _selectedThreadKey = match.threadKey;
    } else if (_selectedThreadKey == null || !threads.any((t) => t.threadKey == _selectedThreadKey)) {
      _selectedThreadKey = threads.first.threadKey;
    }

    if (_selectedThreadKey != null) {
      _markSelectedAsRead();
    }
  }

  List<PreNominationThreadSummary> _getThreads() {
    return PreNominationInquiryRepository.getThreadsForAcademic(
      academicId: widget.supervisorAcademicId,
      viewerId: widget.supervisorAcademicId,
    );
  }

  void _markSelectedAsRead() {
    if (_selectedThreadKey == null) return;
    PreNominationInquiryRepository.markThreadAsRead(
      threadKey: _selectedThreadKey!,
      readerId: widget.supervisorAcademicId,
    );
  }

  void _handleSendReply(
    PreNominationThreadSummary thread,
    String text,
    OrbitPlatformFile? attachment,
  ) {
    if (text.trim().isEmpty && attachment == null) return;

    PreNominationInquiryRepository.replyToThread(
      threadKey: thread.threadKey,
      senderAcademicId: widget.supervisorAcademicId,
      senderAcademicName: widget.supervisorName,
      candidateId: thread.candidateId,
      candidateName: thread.candidateName,
      text: text,
      attachment: attachment,
    );

    setState(() {});

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_messagesScrollController.hasClients) {
        _messagesScrollController.animateTo(
          _messagesScrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Reply dispatched to ${thread.candidateName}.'),
        backgroundColor: OrbitColors.success,
      ),
    );
  }

  @override
  void dispose() {
    _messagesScrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final threads = _getThreads();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // 1. Channel Isolation & Security Notice Banner
        _buildChannelIsolationBanner(),

        const SizedBox(height: OrbitSpacing.md),

        // 2. Main Content (Two-pane responsive layout)
        if (threads.isEmpty)
          _buildEmptyState()
        else
          LayoutBuilder(
            builder: (context, constraints) {
              final isDesktop = constraints.maxWidth >= 768;

              if (!isDesktop) {
                // Single column: list or selected thread
                if (_selectedThreadKey != null) {
                  final activeThread = threads.firstWhere(
                    (t) => t.threadKey == _selectedThreadKey,
                    orElse: () => threads.first,
                  );
                  return SizedBox(
                    height: 620,
                    child: Column(
                      children: [
                        Align(
                          alignment: Alignment.centerLeft,
                          child: TextButton.icon(
                            onPressed: () => setState(() => _selectedThreadKey = null),
                            icon: const Icon(Icons.arrow_back_rounded, size: 16),
                            label: const Text('Back to Inquiries List'),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Expanded(child: _buildThreadConversation(activeThread)),
                      ],
                    ),
                  );
                }
                return SizedBox(
                  height: 620,
                  child: _buildThreadList(threads),
                );
              }

              // Two-pane desktop layout
              final activeThread = threads.firstWhere(
                (t) => t.threadKey == _selectedThreadKey,
                orElse: () => threads.first,
              );

              return SizedBox(
                height: 620,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Left Pane: Inquiries Thread Docket (340px)
                    SizedBox(
                      width: 340,
                      child: _buildThreadList(threads),
                    ),
                    const SizedBox(width: OrbitSpacing.md),
                    // Right Pane: Active Inquiry Conversation & Composer
                    Expanded(
                      child: _buildThreadConversation(activeThread),
                    ),
                  ],
                ),
              );
            },
          ),
      ],
    );
  }

  Widget _buildChannelIsolationBanner() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: const Color(0xFFF0FDF4),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: const Color(0xFFBBF7D0)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.verified_user_outlined, color: Color(0xFF15803D), size: 20),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'PROSPECTIVE PRE-NOMINATION INQUIRIES · INDEPENDENT CHANNEL',
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF166534),
                    letterSpacing: 0.3,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'This surface displays preliminary consultations initiated by doctoral candidates during supervisor discovery. '
                  'Inquiries remain strictly segregated from active supervisee chat and do not constitute a formal supervisory appointment.',
                  style: OrbitTypography.bodySmall(color: const Color(0xFF166534)).copyWith(fontSize: 12),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    return OrbitCard(
      child: Padding(
        padding: const EdgeInsets.all(40),
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(16),
                decoration: const BoxDecoration(
                  color: OrbitColors.surfaceSubdued,
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.mail_outline_rounded, size: 36, color: OrbitColors.textMuted),
              ),
              const SizedBox(height: 16),
              Text(
                'No Pre-Nomination Inquiries',
                style: OrbitTypography.sectionTitle().copyWith(fontSize: 18),
              ),
              const SizedBox(height: 8),
              Text(
                'Prospective candidate inquiries addressed to ${widget.supervisorName} will appear here. '
                'Messages remain private between the candidate and prospective academic.',
                textAlign: TextAlign.center,
                style: OrbitTypography.bodySmall(color: OrbitColors.textMuted),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildThreadList(List<PreNominationThreadSummary> threads) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: OrbitColors.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: const BoxDecoration(
              border: Border(bottom: BorderSide(color: OrbitColors.border)),
              color: Color(0xFFF8FAFC),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    'PROSPECTIVE INQUIRIES (${threads.length})',
                    style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: Color(0xFF475569)),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const SizedBox(width: 8),
                OrbitBadge(
                  label: '${threads.where((t) => t.hasUnread).length} Unread',
                  variant: OrbitBadgeVariant.info,
                ),
              ],
            ),
          ),
          Expanded(
            child: ListView.separated(
              itemCount: threads.length,
              separatorBuilder: (_, _) => const Divider(height: 1, color: OrbitColors.borderSubtle),
              itemBuilder: (context, index) {
                final item = threads[index];
                final isSelected = item.threadKey == _selectedThreadKey;

                return InkWell(
                  key: ValueKey('inquiry_thread_${item.candidateId}'),
                  onTap: () {
                    setState(() {
                      _selectedThreadKey = item.threadKey;
                      _markSelectedAsRead();
                    });
                    widget.onThreadSelected?.call(item.candidateId);
                  },
                  child: Container(
                    color: isSelected ? const Color(0xFFEFF6FF) : Colors.transparent,
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            CircleAvatar(
                              radius: 16,
                              backgroundColor: isSelected ? const Color(0xFF1D4ED8) : const Color(0xFFE2E8F0),
                              child: Text(
                                item.candidateName.split(' ').map((n) => n.isNotEmpty ? n[0] : '').take(2).join(),
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold,
                                  color: isSelected ? Colors.white : const Color(0xFF334155),
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    item.candidateName,
                                    style: TextStyle(
                                      fontSize: 13,
                                      fontWeight: item.hasUnread ? FontWeight.bold : FontWeight.w600,
                                      color: OrbitColors.textPrimary,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  Text(
                                    item.candidateId,
                                    style: OrbitTypography.bodySmall(color: OrbitColors.textMuted).copyWith(fontSize: 11),
                                  ),
                                ],
                              ),
                            ),
                            if (item.hasUnread)
                              Container(
                                width: 8,
                                height: 8,
                                decoration: const BoxDecoration(
                                  color: Color(0xFF2563EB),
                                  shape: BoxShape.circle,
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Text(
                          item.latestMessage.text,
                          style: TextStyle(
                            fontSize: 12,
                            color: item.hasUnread ? const Color(0xFF0F172A) : const Color(0xFF64748B),
                            fontWeight: item.hasUnread ? FontWeight.w600 : FontWeight.normal,
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 8),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            if (item.hasAttachment)
                              Row(
                                children: [
                                  const Icon(Icons.attach_file_rounded, size: 14, color: Color(0xFF2563EB)),
                                  const SizedBox(width: 4),
                                  Text(
                                    item.latestMessage.attachment?.name ?? 'Attachment',
                                    style: const TextStyle(fontSize: 11, color: Color(0xFF2563EB), fontWeight: FontWeight.w600),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ],
                              )
                            else
                              const SizedBox.shrink(),
                            Text(
                              _formatShortDate(item.lastUpdated),
                              style: const TextStyle(fontSize: 10.5, color: Color(0xFF94A3B8)),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildThreadConversation(PreNominationThreadSummary thread) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: OrbitColors.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: const BoxDecoration(
              border: Border(bottom: BorderSide(color: OrbitColors.border)),
              color: Color(0xFFF8FAFC),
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
                            child: Text(
                              'Inquiry from ${thread.candidateName}',
                              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: OrbitColors.textPrimary),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          const SizedBox(width: 8),
                          OrbitBadge(
                            label: thread.candidateId,
                            variant: OrbitBadgeVariant.neutral,
                          ),
                        ],
                      ),
                      const SizedBox(height: 2),
                      const Text(
                        'Prospective Candidate · Supervisee Appointment Not Formalised',
                        style: TextStyle(fontSize: 11.5, color: Color(0xFF64748B), fontWeight: FontWeight.w500),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: const Color(0xFFEFF6FF),
                    borderRadius: BorderRadius.circular(4),
                    border: Border.all(color: const Color(0xFFBFDBFE)),
                  ),
                  child: const Row(
                    children: [
                      Icon(Icons.lock_outline_rounded, size: 12, color: Color(0xFF1D4ED8)),
                      SizedBox(width: 4),
                      Text(
                        'Pre-Nomination Channel',
                        style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Color(0xFF1D4ED8)),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // Message Stream
          Expanded(
            child: ListView.builder(
                controller: _messagesScrollController,
                padding: const EdgeInsets.all(16),
                itemCount: thread.messages.length,
                itemBuilder: (context, index) {
                  final msg = thread.messages[index];
                  final isSupervisor = msg.senderRole.toLowerCase().contains('supervisor');

                  return Container(
                    margin: const EdgeInsets.only(bottom: 16),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: isSupervisor ? MainAxisAlignment.end : MainAxisAlignment.start,
                      children: [
                        if (!isSupervisor) ...[
                          CircleAvatar(
                            radius: 16,
                            backgroundColor: const Color(0xFFE2E8F0),
                            child: Text(
                              msg.senderName.isNotEmpty ? msg.senderName[0] : 'C',
                              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Color(0xFF334155)),
                            ),
                          ),
                          const SizedBox(width: 10),
                        ],
                        Flexible(
                          child: Container(
                            constraints: const BoxConstraints(maxWidth: 580),
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: isSupervisor ? const Color(0xFF1E3A5F) : Colors.white,
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(
                                color: isSupervisor ? const Color(0xFF1E3A5F) : const Color(0xFFE2E8F0),
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withValues(alpha: 0.03),
                                  blurRadius: 4,
                                  offset: const Offset(0, 2),
                                ),
                              ],
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Wrap(
                                  crossAxisAlignment: WrapCrossAlignment.center,
                                  spacing: 6,
                                  runSpacing: 2,
                                  children: [
                                    Text(
                                      msg.senderName,
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.bold,
                                        color: isSupervisor ? Colors.white : OrbitColors.textPrimary,
                                      ),
                                    ),
                                    Text(
                                      '(${msg.senderRole})',
                                      style: TextStyle(
                                        fontSize: 10.5,
                                        color: isSupervisor ? Colors.white70 : const Color(0xFF64748B),
                                      ),
                                    ),
                                    Text(
                                      _formatFullDateTime(msg.timestamp),
                                      style: TextStyle(
                                        fontSize: 10,
                                        color: isSupervisor ? Colors.white60 : const Color(0xFF94A3B8),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  msg.text,
                                  style: TextStyle(
                                    fontSize: 13,
                                    height: 1.4,
                                    color: isSupervisor ? Colors.white : const Color(0xFF1E293B),
                                  ),
                                ),
                                if (msg.hasAttachment) ...[
                                  const SizedBox(height: 12),
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                                    decoration: BoxDecoration(
                                      color: isSupervisor ? const Color(0xFF0F2A4A) : const Color(0xFFF1F5F9),
                                      borderRadius: BorderRadius.circular(6),
                                      border: Border.all(
                                        color: isSupervisor ? const Color(0xFF2E5175) : const Color(0xFFCBD5E1),
                                      ),
                                    ),
                                    child: Row(
                                      children: [
                                        Icon(
                                          msg.attachment!.isPdf ? Icons.picture_as_pdf_rounded : Icons.description_rounded,
                                          color: msg.attachment!.isPdf ? OrbitColors.error : OrbitColors.blueHorizon,
                                          size: 20,
                                        ),
                                        const SizedBox(width: 8),
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment: CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                'Research Synopsis: ${msg.attachment!.name}',
                                                style: TextStyle(
                                                  fontSize: 12,
                                                  fontWeight: FontWeight.w700,
                                                  color: isSupervisor ? Colors.white : OrbitColors.textPrimary,
                                                ),
                                                overflow: TextOverflow.ellipsis,
                                              ),
                                              Text(
                                                '${msg.attachment!.cleanExtension.toUpperCase()} · ${msg.attachment!.formattedSize}',
                                                style: TextStyle(
                                                  fontSize: 10.5,
                                                  color: isSupervisor ? Colors.white70 : OrbitColors.textMuted,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                        const SizedBox(width: 8),
                                        OutlinedButton.icon(
                                          onPressed: () {
                                            OrbitFilePreviewModal.show(context, file: msg.attachment!);
                                          },
                                          icon: const Icon(Icons.visibility_outlined, size: 12),
                                          label: const Text('View / Download', style: TextStyle(fontSize: 11)),
                                          style: OutlinedButton.styleFrom(
                                            foregroundColor: isSupervisor ? Colors.white : null,
                                            side: BorderSide(
                                              color: isSupervisor ? Colors.white54 : const Color(0xFF94A3B8),
                                            ),
                                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                            minimumSize: const Size(0, 28),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ),
                        if (isSupervisor) ...[
                          const SizedBox(width: 10),
                          const CircleAvatar(
                            radius: 16,
                            backgroundColor: Color(0xFF1E3A5F),
                            child: Icon(Icons.person, size: 16, color: Colors.white),
                          ),
                        ],
                      ],
                    ),
                  );
                },
              ),
            ),

          // Universal Composer Area
          Container(
            padding: const EdgeInsets.all(OrbitSpacing.sm),
            decoration: const BoxDecoration(
              border: Border(top: BorderSide(color: OrbitColors.border)),
            ),
            child: OrbitChatComposer(
              hintText: 'Type reply to prospective candidate ${thread.candidateName}...',
              sendButtonLabel: 'Send Reply',
              storageNote: 'Replies remain strictly within this pre-nomination inquiry thread.',
              onSend: (text, attachment) => _handleSendReply(thread, text, attachment),
            ),
          ),
        ],
      ),
    );
  }

  String _formatShortDate(DateTime dt) {
    final now = DateTime.now();
    if (dt.year == now.year && dt.month == now.month && dt.day == now.day) {
      return '${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';
    }
    return '${dt.day}/${dt.month}/${dt.year}';
  }

  String _formatFullDateTime(DateTime dt) {
    return '${dt.day} Oct ${dt.year}, ${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';
  }
}
