import 'package:flutter/material.dart';
import '../../../../design_system/orbit_colors.dart';
import '../../../../design_system/orbit_spacing.dart';
import '../../../../design_system/orbit_typography.dart';
import '../../models/application_models.dart';

/// Modal dialog for reassigning primary and backup owners to an application case.
class AssignCaseModal extends StatefulWidget {
  const AssignCaseModal({
    super.key,
    required this.application,
    required this.onReassign,
  });

  final ApplicationCase application;
  final Function(String primaryOwner, String backupOwner, String reason) onReassign;

  @override
  State<AssignCaseModal> createState() => _AssignCaseModalState();
}

class _AssignCaseModalState extends State<AssignCaseModal> {
  late String _selectedPrimary;
  late String _selectedBackup;
  final _reasonController = TextEditingController();

  static const List<String> staffOptions = [
    'Nor Munira Binti Mahmood',
    'Muhammad Azrul Bin Mosri',
    'Siti Aminah binti Razali (Temp)',
    'Prototype Manager',
    'Prototype Manager (OUMGC)',
    'OUMGC / Prototype Manager',
  ];

  @override
  void initState() {
    super.initState();
    _selectedPrimary = staffOptions.contains(widget.application.ownership.primaryOwner)
        ? widget.application.ownership.primaryOwner
        : staffOptions.first;
    _selectedBackup = staffOptions.contains(widget.application.ownership.backupOwner)
        ? widget.application.ownership.backupOwner
        : staffOptions[1];
  }

  @override
  void dispose() {
    _reasonController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final app = widget.application;

    return Dialog(
      shape: RoundedRectangleBorder(
        borderRadius: OrbitSpacing.borderRadiusLg,
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 520),
        child: Padding(
          padding: const EdgeInsets.all(OrbitSpacing.xl),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: OrbitColors.blueHorizon.withValues(alpha: 0.1),
                      borderRadius: OrbitSpacing.borderRadiusSm,
                    ),
                    child: const Icon(
                      Icons.swap_horiz_rounded,
                      color: OrbitColors.blueHorizon,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: OrbitSpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Reassign Application Case Ownership',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            color: OrbitColors.textPrimary,
                          ),
                        ),
                        Text(
                          '${app.orbitCaseRef} · ${app.candidateName}',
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
              const SizedBox(height: OrbitSpacing.lg),
              const Divider(height: 1, color: OrbitColors.border),
              const SizedBox(height: OrbitSpacing.md),

              // Form fields
              const Text(
                'PRIMARY OWNER *',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: OrbitColors.textSecondary,
                  letterSpacing: 0.5,
                ),
              ),
              const SizedBox(height: 4),
              DropdownButtonFormField<String>(
                initialValue: _selectedPrimary,
                decoration: InputDecoration(
                  filled: true,
                  fillColor: OrbitColors.surfaceSubdued,
                  border: OutlineInputBorder(borderRadius: OrbitSpacing.borderRadiusSm),
                ),
                items: staffOptions.map((s) => DropdownMenuItem(value: s, child: Text(s))).toList(),
                onChanged: (val) {
                  if (val != null) setState(() => _selectedPrimary = val);
                },
              ),

              const SizedBox(height: OrbitSpacing.md),

              const Text(
                'BACKUP OWNER *',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: OrbitColors.textSecondary,
                  letterSpacing: 0.5,
                ),
              ),
              const SizedBox(height: 4),
              DropdownButtonFormField<String>(
                initialValue: _selectedBackup,
                decoration: InputDecoration(
                  filled: true,
                  fillColor: OrbitColors.surfaceSubdued,
                  border: OutlineInputBorder(borderRadius: OrbitSpacing.borderRadiusSm),
                ),
                items: staffOptions.map((s) => DropdownMenuItem(value: s, child: Text(s))).toList(),
                onChanged: (val) {
                  if (val != null) setState(() => _selectedBackup = val);
                },
              ),

              const SizedBox(height: OrbitSpacing.md),

              const Text(
                'REASSIGNMENT AUDIT REASON *',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: OrbitColors.textSecondary,
                  letterSpacing: 0.5,
                ),
              ),
              const SizedBox(height: 4),
              TextField(
                controller: _reasonController,
                maxLines: 2,
                decoration: InputDecoration(
                  hintText: 'e.g. Workload rebalancing, faculty portfolio realignment...',
                  filled: true,
                  fillColor: OrbitColors.surfaceSubdued,
                  border: OutlineInputBorder(borderRadius: OrbitSpacing.borderRadiusSm),
                ),
              ),

              const SizedBox(height: OrbitSpacing.xl),

              // Action buttons
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: const Text('Cancel'),
                  ),
                  const SizedBox(width: OrbitSpacing.sm),
                  ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: OrbitColors.blueHorizon,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                    ),
                    onPressed: () {
                      final reason = _reasonController.text.trim().isEmpty
                          ? 'Operational workload rebalancing'
                          : _reasonController.text.trim();
                      widget.onReassign(_selectedPrimary, _selectedBackup, reason);
                      Navigator.of(context).pop();
                    },
                    child: const Text('Confirm Reassignment'),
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
