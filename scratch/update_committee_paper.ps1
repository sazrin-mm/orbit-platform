$path = 'C:\Users\OUM\ORBIT-Development\orbit-platform\lib\features\governance\views\widgets\committee_paper_preview_modal.dart'
$content = [System.IO.File]::ReadAllText($path, [System.Text.Encoding]::UTF8)

# Add import
if (!($content.Contains('assessor_cv_viewer_modal.dart'))) {
    $importTarget = "import 'master_paper_table_templates.dart';"
    $importRepl = "$importTarget`nimport '../../../supervision/views/widgets/assessor_cv_viewer_modal.dart';"
    $content = $content.Replace($importTarget, $importRepl)
}

# Update _buildSupervisorCard CV link
$supCvTarget = @'
                if (supervisor.cvUrl.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(
                    'CV: ${supervisor.cvVersion}',
                    style: const TextStyle(fontSize: 10, color: OrbitColors.blueHorizon, fontWeight: FontWeight.w600),
                  ),
                ],
'@

$supCvRepl = @'
                InkWell(
                  onTap: () {
                    AssessorCvViewerModal.show(
                      context,
                      name: supervisor.name,
                      institution: supervisor.institutionName,
                      expertise: supervisor.expertise,
                      cvFileName: supervisor.cvUrl.isNotEmpty ? supervisor.cvUrl : null,
                    );
                  },
                  borderRadius: BorderRadius.circular(4),
                  child: Padding(
                    padding: const EdgeInsets.only(top: 3),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.description_outlined, size: 12, color: OrbitColors.blueHorizon),
                        const SizedBox(width: 3),
                        Text(
                          supervisor.cvUrl.isNotEmpty ? 'CV: ${supervisor.cvVersion}' : 'Lihat CV Rasmi',
                          style: const TextStyle(
                            fontSize: 10,
                            color: OrbitColors.blueHorizon,
                            fontWeight: FontWeight.w700,
                            decoration: TextDecoration.underline,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
'@

if ($content.Contains($supCvTarget)) {
    $content = $content.Replace($supCvTarget, $supCvRepl)
    Write-Host 'Replaced supervisor CV in committee_paper_preview_modal.dart'
}

# Update _buildExaminerCard CV link
$exCvTarget = @'
                    if (examiner.cvUrl.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        'CV: ${examiner.cvVersion}',
                        style: const TextStyle(fontSize: 10, color: OrbitColors.blueHorizon, fontWeight: FontWeight.w600),
                      ),
                    ],
'@

$exCvRepl = @'
                    InkWell(
                      onTap: () {
                        AssessorCvViewerModal.show(
                          context,
                          name: examiner.name,
                          cvFileName: examiner.cvUrl.isNotEmpty ? examiner.cvUrl : examiner.cvFileName,
                          institution: examiner.institution,
                          qualification: examiner.qualification,
                          expertise: examiner.expertise,
                        );
                      },
                      borderRadius: BorderRadius.circular(4),
                      child: Padding(
                        padding: const EdgeInsets.only(top: 3),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.description_outlined, size: 12, color: OrbitColors.blueHorizon),
                            const SizedBox(width: 3),
                            Text(
                              examiner.cvUrl.isNotEmpty ? 'CV: ${examiner.cvVersion}' : 'Lihat CV Rasmi',
                              style: const TextStyle(
                                fontSize: 10,
                                color: OrbitColors.blueHorizon,
                                fontWeight: FontWeight.w700,
                                decoration: TextDecoration.underline,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
'@

if ($content.Contains($exCvTarget)) {
    $content = $content.Replace($exCvTarget, $exCvRepl)
    Write-Host 'Replaced examiner CV in committee_paper_preview_modal.dart'
}

[System.IO.File]::WriteAllText($path, $content, [System.Text.Encoding]::UTF8)
Write-Host 'SUCCESS in committee_paper_preview_modal.dart'
