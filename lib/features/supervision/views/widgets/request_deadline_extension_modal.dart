import 'package:flutter/material.dart';
import '../../../../design_system/orbit_colors.dart';
import '../../../../design_system/orbit_spacing.dart';
import '../../../applications/view_models/applications_view_model.dart';

/// Modal for requesting a task-bound deadline extension
class RequestDeadlineExtensionModal extends StatefulWidget {
  const RequestDeadlineExtensionModal({
    super.key,
    required this.viewModel,
    required this.candidateId,
    required this.candidateName,
    required this.taskName,
    required this.currentDeadline,
    required this.requesterName,
  });

  final ApplicationsViewModel viewModel;
  final String candidateId;
  final String candidateName;
  final String taskName;
  final DateTime currentDeadline;
  final String requesterName;

  static Future<void> show(
    BuildContext context, {
    required ApplicationsViewModel viewModel,
    required String candidateId,
    required String candidateName,
    required String taskName,
    required DateTime currentDeadline,
    required String requesterName,
  }) {
    return showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => RequestDeadlineExtensionModal(
        viewModel: viewModel,
        candidateId: candidateId,
        candidateName: candidateName,
        taskName: taskName,
        currentDeadline: currentDeadline,
        requesterName: requesterName,
      ),
    );
  }

  @override
  State<RequestDeadlineExtensionModal> createState() =>
      _RequestDeadlineExtensionModalState();
}

class _RequestDeadlineExtensionModalState
    extends State<RequestDeadlineExtensionModal> {
  int _requestedDays = 14;
  final TextEditingController _reasonController = TextEditingController();
  String? _uploadedDocName;
  bool _isSubmitting = false;

  DateTime get _proposedDeadline =>
      widget.currentDeadline.add(Duration(days: _requestedDays));

  @override
  void dispose() {
    _reasonController.dispose();
    super.dispose();
  }

  void _submitExtension() {
    if (_reasonController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          backgroundColor: OrbitColors.critical,
          content: Text('Please provide a substantive justification for the deadline extension.'),
        ),
      );
      return;
    }

    setState(() => _isSubmitting = true);

    widget.viewModel.requestDeadlineExtension(
      candidateId: widget.candidateId,
      taskName: widget.taskName,
      originalDeadline: widget.currentDeadline,
      requestedDurationDays: _requestedDays,
      proposedDeadline: _proposedDeadline,
      reason: _reasonController.text.trim(),
      requestedBy: widget.requesterName,
      supportingDocumentName: _uploadedDocName ?? 'Extension_Justification_Document.pdf',
    );

    Navigator.of(context).pop();

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: OrbitColors.success,
        content: Text(
          'Deadline extension request submitted for ${widget.candidateName}. Sent for Faculty Review.',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 580),
        child: Padding(
          padding: const EdgeInsets.all(OrbitSpacing.xl),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: OrbitColors.blueHorizon.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: const Icon(Icons.more_time_rounded, color: OrbitColors.blueHorizon, size: 22),
                      ),
                      const SizedBox(width: 12),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Request Deadline Extension',
                            style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
                          ),
                          Text(
                            '${widget.candidateName} (${widget.candidateId})',
                            style: const TextStyle(fontSize: 12, color: OrbitColors.textMuted),
                          ),
                        ],
                      ),
                    ],
                  ),
                  IconButton(
                    icon: const Icon(Icons.close_rounded),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
              const Divider(height: 24),

              // Task and Current Deadline Box
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xFFF8FAFC),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: const Color(0xFFE2E8F0)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('Task / Governance Milestone:', style: TextStyle(fontSize: 12, color: Color(0xFF64748B))),
                        Text(widget.taskName, style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.bold)),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('Official Current Deadline:', style: TextStyle(fontSize: 12, color: Color(0xFF64748B))),
                        Text(
                          '${widget.currentDeadline.day}/${widget.currentDeadline.month}/${widget.currentDeadline.year}',
                          style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.bold, color: OrbitColors.critical),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // Governance Notice Box
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: const Color(0xFFFEF3C7).withValues(alpha: 0.5),
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(color: const Color(0xFFFCD34D)),
                ),
                child: Row(
                  children: const [
                    Icon(Icons.info_outline_rounded, color: Color(0xFFD97706), size: 18),
                    SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Governance Notice: Submission creates a pending extension request for Faculty evaluation. The authoritative deadline is NOT modified until formal Faculty approval.',
                        style: TextStyle(fontSize: 11.5, color: Color(0xFF92400E), height: 1.3),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // Extension Duration Picker
              const Text('Proposed Extension Duration:', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
              const SizedBox(height: 8),
              Row(
                children: [
                  ...[14, 30, 60].map((days) {
                    final isSelected = _requestedDays == days;
                    return Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoiceChip(
                        label: Text('+$days Days (${days ~/ 7} Wks)'),
                        selected: isSelected,
                        selectedColor: const Color(0xFF0F2A4A),
                        labelStyle: TextStyle(
                          color: isSelected ? Colors.white : const Color(0xFF0F2A4A),
                          fontWeight: FontWeight.w600,
                          fontSize: 12,
                        ),
                        onSelected: (val) {
                          if (val) setState(() => _requestedDays = days);
                        },
                      ),
                    );
                  }),
                  OutlinedButton.icon(
                    onPressed: () async {
                      final picked = await showDatePicker(
                        context: context,
                        initialDate: _proposedDeadline,
                        firstDate: widget.currentDeadline.add(const Duration(days: 1)),
                        lastDate: widget.currentDeadline.add(const Duration(days: 180)),
                      );
                      if (picked != null) {
                        final diff = picked.difference(widget.currentDeadline).inDays;
                        if (diff > 0) {
                          setState(() => _requestedDays = diff);
                        }
                      }
                    },
                    icon: const Icon(Icons.calendar_month_outlined, size: 14),
                    label: const Text('Custom Date', style: TextStyle(fontSize: 11.5)),
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                'Proposed New Deadline: ${_proposedDeadline.day}/${_proposedDeadline.month}/${_proposedDeadline.year} (+$_requestedDays days)',
                style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: Color(0xFF0284C7)),
              ),
              const SizedBox(height: 16),

              // Reason / Justification
              const Text('Detailed Justification / Ground of Request *', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
              const SizedBox(height: 6),
              TextField(
                controller: _reasonController,
                maxLines: 3,
                decoration: InputDecoration(
                  hintText: 'State reasons (e.g. data collection approval delay, instrumentation adjustments, medical grounds)...',
                  hintStyle: const TextStyle(fontSize: 12, color: Color(0xFF94A3B8)),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                  contentPadding: const EdgeInsets.all(12),
                ),
              ),
              const SizedBox(height: 16),

              // Supporting Document Upload Simulation
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Supporting Document (Optional)', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                      Text(
                        _uploadedDocName ?? 'e.g. Medical Memo, Fieldwork Approval Letter (PDF)',
                        style: TextStyle(
                          fontSize: 11.5,
                          color: _uploadedDocName != null ? OrbitColors.success : const Color(0xFF64748B),
                          fontWeight: _uploadedDocName != null ? FontWeight.bold : FontWeight.normal,
                        ),
                      ),
                    ],
                  ),
                  OutlinedButton.icon(
                    onPressed: () {
                      setState(() {
                        _uploadedDocName = 'Extension_Justification_Doc_${DateTime.now().millisecondsSinceEpoch}.pdf';
                      });
                    },
                    icon: const Icon(Icons.attach_file, size: 14),
                    label: Text(_uploadedDocName == null ? 'Attach File' : 'Change File'),
                    style: OutlinedButton.styleFrom(textStyle: const TextStyle(fontSize: 11.5)),
                  ),
                ],
              ),
              const Divider(height: 24),

              // Action Buttons
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: const Text('Cancel'),
                  ),
                  const SizedBox(width: 12),
                  ElevatedButton.icon(
                    onPressed: _isSubmitting ? null : _submitExtension,
                    icon: const Icon(Icons.send_rounded, size: 15),
                    label: const Text('Submit Extension Request'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF0F2A4A),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
