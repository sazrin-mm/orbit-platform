$path = 'C:\Users\OUM\ORBIT-Development\orbit-platform\lib\features\governance\views\presentation\orbit_presentation_view.dart'
$content = [System.IO.File]::ReadAllText($path, [System.Text.Encoding]::UTF8)

# Add import if missing
if (!($content.Contains('assessor_cv_viewer_modal.dart'))) {
    $importTarget = "import '../widgets/oum_cv_preview_modal.dart';"
    if (!($content.Contains($importTarget))) {
        $importTarget = "import '../../view_models/governance_view_model.dart';"
    }
    $importRepl = "$importTarget`nimport '../../../supervision/views/widgets/assessor_cv_viewer_modal.dart';"
    $content = $content.Replace($importTarget, $importRepl)
}

# Replace _showFullCvDocumentModal
$funcStart = $content.IndexOf('  void _showFullCvDocumentModal(')
$funcEnd = $content.IndexOf('  Widget _buildMetricRow(', $funcStart)

if ($funcStart -ge 0 -and $funcEnd -gt $funcStart) {
    $newFunc = @'
  void _showFullCvDocumentModal(
    BuildContext context, {
    required String academicName,
    required String institution,
    required String cvVersion,
    required String cvUrl,
    String? verifiedBy,
    String? verifiedDate,
  }) {
    AssessorCvViewerModal.show(
      context,
      name: academicName,
      institution: institution,
      cvFileName: cvUrl.isNotEmpty ? cvUrl : null,
    );
  }

'@
    $content = $content.Substring(0, $funcStart) + $newFunc + "`n" + $content.Substring($funcEnd)
    [System.IO.File]::WriteAllText($path, $content, [System.Text.Encoding]::UTF8)
    Write-Host 'SUCCESSFULLY UPDATED orbit_presentation_view.dart'
} else {
    Write-Host "Func not found: $funcStart, $funcEnd"
}
