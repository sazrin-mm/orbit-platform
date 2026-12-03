$path = 'C:\Users\OUM\ORBIT-Development\orbit-platform\lib\features\supervision\views\assessor_workspace_view.dart'
$content = [System.IO.File]::ReadAllText($path, [System.Text.Encoding]::UTF8)

# Add imports
if (!($content.Contains('academic_profile_edit_modal.dart'))) {
    $importTarget = "import 'widgets/oum_cv_preview_modal.dart';"
    $importRepl = "$importTarget`nimport 'widgets/academic_profile_edit_modal.dart';`nimport 'widgets/assessor_cv_viewer_modal.dart';"
    $content = $content.Replace($importTarget, $importRepl)
}

# Add helper method _buildOrbitUniformCvPromptBanner
$methodTarget = "  Widget _buildDualAppointmentBanner() {"
$methodRepl = @'
  Widget _buildOrbitUniformCvPromptBanner(BuildContext context, AssessorAppointment? appointment) {
    final activeProf = InstitutionConfig.activeProfile;
    final effectiveName = appointment != null && appointment.assessorName.isNotEmpty
        ? appointment.assessorName
        : activeProf.displayName;
    final academicProfile = AcademicProfileRepository.getProfileByName(effectiveName);

    final isStandardized = academicProfile.publications.isNotEmpty ||
        academicProfile.supervisions.isNotEmpty ||
        !academicProfile.isExternal;

    return Container(
      margin: const EdgeInsets.only(top: OrbitSpacing.md),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFF0FDF4),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: const Color(0xFF86EFAC), width: 1.5),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0A000000),
            blurRadius: 4,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: const BoxDecoration(
              color: Color(0xFFDCFCE7),
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.assignment_ind_rounded, size: 24, color: Color(0xFF166534)),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Text(
                      'Action Required: Standardize ORBIT Academic Curriculum Vitae (CV)',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF14532D),
                      ),
                    ),
                    const SizedBox(width: 8),
                    OrbitBadge(
                      label: isStandardized ? 'PROFILE ACTIVE' : 'UNIFORM FORMAT REQUIRED',
                      variant: isStandardized ? OrbitBadgeVariant.success : OrbitBadgeVariant.warning,
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                const Text(
                  'As an appointed Assessor/Examiner in ORBIT, all academic CVs are standardized into the official institutional ORBIT format. This ensures seamless governance review across Programme Director, MJPAU/PGC papers, and presentation decks.',
                  style: TextStyle(fontSize: 12.5, color: Color(0xFF166534), height: 1.4),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 10,
                  runSpacing: 6,
                  children: [
                    ElevatedButton.icon(
                      icon: const Icon(Icons.edit_document, size: 15),
                      label: const Text('Complete / Update ORBIT Standard CV Now'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF15803D),
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                        textStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
                      ),
                      onPressed: () {
                        AcademicProfileEditModal.show(
                          context,
                          profile: academicProfile,
                          onProfileSaved: (updated) {
                            setState(() {});
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text('ORBIT Standard Academic CV successfully updated and synchronized!'),
                                backgroundColor: Color(0xFF15803D),
                              ),
                            );
                          },
                        );
                      },
                    ),
                    OutlinedButton.icon(
                      icon: const Icon(Icons.visibility_outlined, size: 15),
                      label: const Text('Preview Standard Form CV'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: const Color(0xFF166534),
                        side: const BorderSide(color: Color(0xFF86EFAC)),
                        backgroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                        textStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                      ),
                      onPressed: () {
                        OumCvPreviewModal.show(context, profile: academicProfile.toAdminView());
                      },
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDualAppointmentBanner() {
'@

if ($content.Contains($methodTarget)) {
    $content = $content.Replace($methodTarget, $methodRepl)
    Write-Host 'Added _buildOrbitUniformCvPromptBanner'
}

# Call banner in empty roster state
$emptyRosterTarget = @'
              AcademicWorkspaceHeader(
                title: 'Proposal Defense Assessor Workspace',
'@
$emptyRosterRepl = @'
              AcademicWorkspaceHeader(
                title: 'Proposal Defense Assessor Workspace',
'@

# Call banner in active appointment state
$activeRosterTarget = @'
              // 2. Navy Header
              _buildWorkspaceHeader(appointment, isAccepted),
'@

$activeRosterRepl = @'
              // 2. Navy Header
              _buildWorkspaceHeader(appointment, isAccepted),

              // 2b. Uniform ORBIT CV Prompt Banner
              _buildOrbitUniformCvPromptBanner(context, appointment),
'@

if ($content.Contains($activeRosterTarget)) {
    $content = $content.Replace($activeRosterTarget, $activeRosterRepl)
    Write-Host 'Added prompt banner call in active roster'
}

[System.IO.File]::WriteAllText($path, $content, [System.Text.Encoding]::UTF8)
Write-Host 'SUCCESS in assessor_workspace_view.dart'
