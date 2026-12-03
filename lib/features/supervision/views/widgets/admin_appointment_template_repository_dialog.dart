import 'package:flutter/material.dart';
import '../../../../design_system/orbit_spacing.dart';
import '../../../../shared/widgets/orbit_badge.dart';
import '../../../../canonical/services/admin_template_repository.dart';

/// Administrator-only modal dialog for managing the OUMGC Appointment Template Repository.
///
/// Supports:
/// - Upload / register source template
/// - Template name, document type, role applicability, faculty applicability
/// - Version number and effective date
/// - Active/inactive status toggling
/// - Template preview with token resolution
/// - Detailed audit history log
class AdminAppointmentTemplateRepositoryDialog extends StatefulWidget {
  const AdminAppointmentTemplateRepositoryDialog({
    super.key,
    this.onTemplateChanged,
  });

  final VoidCallback? onTemplateChanged;

  static Future<void> show(BuildContext context, {VoidCallback? onTemplateChanged}) {
    return showDialog<void>(
      context: context,
      barrierDismissible: true,
      builder: (ctx) => AdminAppointmentTemplateRepositoryDialog(
        onTemplateChanged: onTemplateChanged,
      ),
    );
  }

  @override
  State<AdminAppointmentTemplateRepositoryDialog> createState() =>
      _AdminAppointmentTemplateRepositoryDialogState();
}

class _AdminAppointmentTemplateRepositoryDialogState
    extends State<AdminAppointmentTemplateRepositoryDialog> {
  int _currentTab = 0; // 0 = Repository List, 1 = Upload Template
  AdminLetterTemplate? _selectedPreviewTemplate;

  // Upload Form Controllers
  final _templateNameController = TextEditingController();
  final _documentTypeController = TextEditingController(text: 'Appointment Letter');
  String _selectedRole = 'External Assessor';
  final _facultyController = TextEditingController(
    text: 'Doctor of Business Administration (DBA) / Faculty of Business and Management (FAC-FBM)',
  );
  final _versionController = TextEditingController(text: '2026.3');
  final _bodyTemplateController = TextEditingController(
    text:
        'We have the honour to inform you that the Postgraduate Committee (PGC) of Open University Malaysia '
        'has formally appointed you as {{assessorRole}} for candidate {{candidateName}} (Matric ID: {{candidateMatric}}), '
        'registered for the {{candidateProgramme}} under {{candidateFaculty}}.\n\n'
        'Your authoritative scholarly assessment will guide the Proposal Defence Panel towards the final evaluation outcome.',
  );
  final _termsController = TextEditingController(
    text:
        '1. 1 Calendar Month Reading Clock: PGR11-1 report submission within 30 days.\n'
        '2. Honorarium: Eligible per OUMGC financial regulations upon session completion.\n'
        '3. Acceptance Deadline: Formal acceptance required by {{acceptanceDeadline}}.\n'
        '4. Confidentiality & Conflict of Interest: Manuscript is strictly confidential.',
  );
  final _signatoryNameController =
      TextEditingController(text: 'Assoc. Prof. Ts. Dr. Shishi Kumar A/L Piaralal');
  final _signatoryTitleController =
      TextEditingController(text: 'Director, OUM Graduate Centre (OUMGC)');
  bool _uploadAsActive = true;

  @override
  void dispose() {
    _templateNameController.dispose();
    _documentTypeController.dispose();
    _facultyController.dispose();
    _versionController.dispose();
    _bodyTemplateController.dispose();
    _termsController.dispose();
    _signatoryNameController.dispose();
    _signatoryTitleController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final templates = AdminTemplateRepository.getAllTemplates();

    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 960, maxHeight: 780),
        child: Padding(
          padding: const EdgeInsets.all(OrbitSpacing.lg),
          child: Column(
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
                          color: const Color(0xFF0F2A4A),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: const Icon(Icons.source_rounded, color: Colors.white, size: 22),
                      ),
                      const SizedBox(width: 12),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: const [
                          Text(
                            'Appointment Template Repository',
                            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Color(0xFF0F2A4A)),
                          ),
                          Text(
                            'OUMGC Administrator Panel • Controlled Institutional Letter Source',
                            style: TextStyle(fontSize: 12, color: Color(0xFF64748B)),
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
              const SizedBox(height: OrbitSpacing.md),

              // Segmented Sub-Header Tabs
              Container(
                decoration: const BoxDecoration(
                  border: Border(bottom: BorderSide(color: Color(0xFFE2E8F0), width: 1.5)),
                ),
                child: Row(
                  children: [
                    _buildTabButton(0, 'Active & Registered Templates (${templates.length})', Icons.list_alt_rounded),
                    _buildTabButton(1, 'Upload Source Template', Icons.upload_file_rounded),
                  ],
                ),
              ),

              const SizedBox(height: OrbitSpacing.md),

              // Content Area
              Expanded(
                child: _currentTab == 0
                    ? _buildTemplateListTab(templates)
                    : _buildUploadTemplateTab(),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTabButton(int index, String label, IconData icon) {
    final isSelected = _currentTab == index;
    return InkWell(
      onTap: () => setState(() => _currentTab = index),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        decoration: BoxDecoration(
          border: Border(
            bottom: BorderSide(
              color: isSelected ? const Color(0xFF0F2A4A) : Colors.transparent,
              width: 2.5,
            ),
          ),
        ),
        child: Row(
          children: [
            Icon(
              icon,
              size: 16,
              color: isSelected ? const Color(0xFF0F2A4A) : const Color(0xFF64748B),
            ),
            const SizedBox(width: 8),
            Text(
              label,
              style: TextStyle(
                fontSize: 13,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                color: isSelected ? const Color(0xFF0F2A4A) : const Color(0xFF64748B),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTemplateListTab(List<AdminLetterTemplate> templates) {
    if (_selectedPreviewTemplate != null) {
      return _buildPreviewPane(_selectedPreviewTemplate!);
    }

    return ListView.separated(
      itemCount: templates.length,
      separatorBuilder: (_, _) => const SizedBox(height: 12),
      itemBuilder: (context, idx) {
        final t = templates[idx];
        return Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: t.isActive ? const Color(0xFFF8FAFC) : const Color(0xFFF1F5F9),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              color: t.isActive ? const Color(0xFFCBD5E1) : const Color(0xFFE2E8F0),
              width: t.isActive ? 1.5 : 1,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Text(
                              t.templateName,
                              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: Color(0xFF0F2A4A)),
                            ),
                            const SizedBox(width: 8),
                            OrbitBadge(
                              label: 'v${t.versionNumber}',
                              variant: OrbitBadgeVariant.secondary,
                            ),
                            const SizedBox(width: 6),
                            OrbitBadge(
                              label: t.isActive ? 'ACTIVE SOURCE' : 'INACTIVE',
                              variant: t.isActive ? OrbitBadgeVariant.success : OrbitBadgeVariant.neutral,
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Template ID: ${t.templateId} • Document Type: ${t.documentType}',
                          style: const TextStyle(fontSize: 11.5, color: Color(0xFF64748B)),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Applicable Role: ${t.roleType} • Faculty/Program: ${t.programmeFacultyApplicability}',
                          style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: Color(0xFF334155)),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Effective Date: ${t.effectiveDate.toIso8601String().substring(0, 10)} • Signatory: ${t.signatoryName} (${t.signatoryTitle})',
                          style: const TextStyle(fontSize: 11.5, color: Color(0xFF64748B)),
                        ),
                      ],
                    ),
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Row(
                        children: [
                          const Text('Active Source:', style: TextStyle(fontSize: 11.5, color: Color(0xFF64748B))),
                          const SizedBox(width: 6),
                          Switch(
                            value: t.isActive,
                            activeTrackColor: const Color(0xFF059669),
                            onChanged: (val) {
                              setState(() {
                                AdminTemplateRepository.toggleActiveStatus(
                                  t.templateId,
                                  val,
                                  auditedBy: 'CGS Admin via Repository Panel',
                                );
                              });
                              widget.onTemplateChanged?.call();
                            },
                          ),
                        ],
                      ),
                      Row(
                        children: [
                          OutlinedButton.icon(
                            onPressed: () {
                              setState(() => _selectedPreviewTemplate = t);
                            },
                            icon: const Icon(Icons.visibility_outlined, size: 14),
                            label: const Text('Preview', style: TextStyle(fontSize: 11.5)),
                            style: OutlinedButton.styleFrom(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                            ),
                          ),
                          const SizedBox(width: 6),
                          OutlinedButton.icon(
                            onPressed: () => _showAuditHistoryDialog(t),
                            icon: const Icon(Icons.history_outlined, size: 14),
                            label: const Text('Audit History', style: TextStyle(fontSize: 11.5)),
                            style: OutlinedButton.styleFrom(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildPreviewPane(AdminLetterTemplate template) {
    // Generate sample letter for preview
    final generated = template.generateLetter(
      candidateName: 'Sazrin bin Mohd',
      candidateId: 'CGS-2026-PROP',
      candidateProgramme: 'Doctor of Business Administration (DBA)',
      candidateFaculty: 'Faculty of Business and Management (FAC-FBM)',
      assessorName: template.roleType.contains('Internal')
          ? 'Dr. Abdul Mutalib bin Mohamed Azim'
          : 'Assoc. Prof. Dr. Zabeda Abdul Hamid',
      assessorRole: template.roleType,
      referenceNumber: 'OUM/CGS/PD/2026/PREVIEW-01',
      appointmentDate: DateTime.now(),
      acceptanceStatus: 'Offered (Pending Acceptance)',
      isAccepted: false,
      honorariumAmount: template.roleType.contains('External') ? 300.0 : 0.0,
      acceptanceDeadline: DateTime(2026, 10, 24),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              children: [
                IconButton(
                  icon: const Icon(Icons.arrow_back),
                  onPressed: () => setState(() => _selectedPreviewTemplate = null),
                ),
                const SizedBox(width: 6),
                Text(
                  'Template Preview: ${template.templateName} (v${template.versionNumber})',
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: Color(0xFF0F2A4A)),
                ),
              ],
            ),
            OrbitBadge(
              label: template.isActive ? 'ACTIVE SOURCE' : 'INACTIVE',
              variant: template.isActive ? OrbitBadgeVariant.success : OrbitBadgeVariant.neutral,
            ),
          ],
        ),
        const SizedBox(height: 10),
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: const Color(0xFFCBD5E1)),
                boxShadow: [
                  BoxShadow(color: Colors.black.withValues(alpha: 0.04), blurRadius: 6, offset: const Offset(0, 2)),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Letterhead
                  Center(
                    child: Column(
                      children: [
                        Text(
                          generated.letterheadTitle,
                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Color(0xFF0F2A4A), letterSpacing: 1.1),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          generated.centreIdentity,
                          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Color(0xFF475569)),
                        ),
                        const Divider(height: 24, thickness: 1.5),
                      ],
                    ),
                  ),

                  // Metadata row
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('Ref: ${generated.referenceNumber}', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                      Text('Date: ${generated.appointmentDate}', style: const TextStyle(fontSize: 12)),
                    ],
                  ),
                  const SizedBox(height: 14),

                  Text('To: ${generated.assessorName}', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13.5)),
                  Text('Role: ${generated.assessorRole}', style: const TextStyle(fontSize: 12, color: Color(0xFF64748B))),
                  const SizedBox(height: 12),

                  Text(
                    generated.subject,
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Color(0xFF0F2A4A)),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Candidate: ${generated.candidateName} (${generated.candidateId})\n'
                    'Programme: ${generated.candidateProgramme}\n'
                    'Faculty: ${generated.candidateFaculty}',
                    style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, height: 1.4),
                  ),
                  const SizedBox(height: 14),

                  Text(
                    generated.salutation,
                    style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 8),

                  Text(
                    generated.mergedBody,
                    style: const TextStyle(fontSize: 12, height: 1.5, color: Color(0xFF334155)),
                  ),
                  const SizedBox(height: 16),

                  const Text('Terms of Reference:', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12.5)),
                  const SizedBox(height: 6),
                  ...generated.termsOfReference.map(
                    (tor) => Padding(
                      padding: const EdgeInsets.symmetric(vertical: 2),
                      child: Text(tor, style: const TextStyle(fontSize: 12, height: 1.4, color: Color(0xFF334155))),
                    ),
                  ),
                  const SizedBox(height: 24),

                  // Signatory
                  Text('Yours sincerely,', style: const TextStyle(fontSize: 12, fontStyle: FontStyle.italic)),
                  const SizedBox(height: 8),
                  Text(generated.signatoryName, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                  Text(generated.signatoryTitle, style: const TextStyle(fontSize: 12, color: Color(0xFF64748B))),
                  Text(generated.signatoryInstitution, style: const TextStyle(fontSize: 12, color: Color(0xFF64748B))),
                  const SizedBox(height: 16),
                  const Divider(),
                  Text(
                    generated.auditInformation,
                    style: const TextStyle(fontSize: 10, color: Color(0xFF94A3B8)),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildUploadTemplateTab() {
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Upload / Register Source Template',
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: Color(0xFF0F2A4A)),
          ),
          const SizedBox(height: 4),
          const Text(
            'Register a new authoritative OUMGC template. Tokens will be automatically merged for candidate appointments.',
            style: TextStyle(fontSize: 12, color: Color(0xFF64748B)),
          ),
          const SizedBox(height: 16),

          Row(
            children: [
              Expanded(
                child: _buildTextField('Template Name', _templateNameController, hint: 'e.g. Official OUMGC Proposal Defence External Assessor Letter v2026.3'),
              ),
              const SizedBox(width: 12),
              SizedBox(
                width: 200,
                child: _buildTextField('Document Type', _documentTypeController),
              ),
            ],
          ),
          const SizedBox(height: 12),

          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Role Applicability', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Color(0xFF475569))),
                    const SizedBox(height: 4),
                    DropdownButtonFormField<String>(
                      initialValue: _selectedRole,
                      decoration: const InputDecoration(
                        isDense: true,
                        contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                        border: OutlineInputBorder(),
                      ),
                      items: const [
                        DropdownMenuItem(value: 'External Assessor', child: Text('External Assessor')),
                        DropdownMenuItem(value: 'Internal Assessor', child: Text('Internal Assessor')),
                        DropdownMenuItem(value: 'External Examiner', child: Text('External Examiner')),
                      ],
                      onChanged: (val) {
                        if (val != null) setState(() => _selectedRole = val);
                      },
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _buildTextField('Version Number', _versionController, hint: '2026.3'),
              ),
            ],
          ),
          const SizedBox(height: 12),

          _buildTextField('Programme / Faculty Applicability', _facultyController),
          const SizedBox(height: 12),

          _buildTextField('Body Content Template (with placeholders)', _bodyTemplateController, maxLines: 4),
          const SizedBox(height: 12),

          _buildTextField('Terms of Reference (one per line)', _termsController, maxLines: 3),
          const SizedBox(height: 12),

          Row(
            children: [
              Expanded(child: _buildTextField('Signatory Name', _signatoryNameController)),
              const SizedBox(width: 12),
              Expanded(child: _buildTextField('Signatory Title', _signatoryTitleController)),
            ],
          ),
          const SizedBox(height: 16),

          Row(
            children: [
              Checkbox(
                value: _uploadAsActive,
                onChanged: (v) => setState(() => _uploadAsActive = v ?? true),
              ),
              const Text('Make this the ACTIVE authoritative source template immediately for this role', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600)),
            ],
          ),

          const SizedBox(height: 16),

          Align(
            alignment: Alignment.centerRight,
            child: ElevatedButton.icon(
              onPressed: () {
                final name = _templateNameController.text.trim();
                if (name.isEmpty) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Please enter a template name.')),
                  );
                  return;
                }

                final torList = _termsController.text
                    .split('\n')
                    .map((s) => s.trim())
                    .where((s) => s.isNotEmpty)
                    .toList();

                AdminTemplateRepository.uploadSourceTemplate(
                  templateName: name,
                  documentType: _documentTypeController.text.trim(),
                  roleApplicability: _selectedRole,
                  programmeFacultyApplicability: _facultyController.text.trim(),
                  versionNumber: _versionController.text.trim(),
                  effectiveDate: DateTime.now(),
                  bodyContentTemplate: _bodyTemplateController.text.trim(),
                  termsOfReference: torList,
                  signatoryName: _signatoryNameController.text.trim(),
                  signatoryTitle: _signatoryTitleController.text.trim(),
                  makeActive: _uploadAsActive,
                  uploadedBy: 'CGS Secretariat Admin',
                );

                widget.onTemplateChanged?.call();

                setState(() {
                  _currentTab = 0;
                });

                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    backgroundColor: Color(0xFF059669),
                    content: Text('Template uploaded and registered successfully in OUMGC Repository.'),
                  ),
                );
              },
              icon: const Icon(Icons.cloud_upload_rounded, size: 16),
              label: const Text('Upload & Save Template'),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF0F2A4A),
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTextField(String label, TextEditingController controller, {int maxLines = 1, String? hint}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Color(0xFF475569))),
        const SizedBox(height: 4),
        TextField(
          controller: controller,
          maxLines: maxLines,
          decoration: InputDecoration(
            isDense: true,
            hintText: hint,
            contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            border: const OutlineInputBorder(),
          ),
        ),
      ],
    );
  }

  void _showAuditHistoryDialog(AdminLetterTemplate template) {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Row(
          children: [
            const Icon(Icons.history_edu_rounded, color: Color(0xFF0F2A4A)),
            const SizedBox(width: 8),
            Text('Audit Trail: ${template.templateId}', style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold)),
          ],
        ),
        content: SizedBox(
          width: 500,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Template: ${template.templateName}', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
              Text('Version: v${template.versionNumber} • Status: ${template.isActive ? "ACTIVE" : "INACTIVE"}', style: const TextStyle(fontSize: 12, color: Color(0xFF64748B))),
              const Divider(height: 20),
              if (template.auditHistory.isEmpty)
                const Text('No audit history recorded.', style: TextStyle(fontSize: 12, color: Color(0xFF94A3B8)))
              else
                ...template.auditHistory.map(
                  (entry) => Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(Icons.check_circle_outline, size: 14, color: Color(0xFF059669)),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(entry, style: const TextStyle(fontSize: 12, color: Color(0xFF334155))),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }
}
