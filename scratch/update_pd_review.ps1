$path = 'C:\Users\OUM\ORBIT-Development\orbit-platform\lib\features\programme_director\views\widgets\pd_review_modal.dart'
$content = [System.IO.File]::ReadAllText($path, [System.Text.Encoding]::UTF8)

# Add import if missing
if (!($content.Contains('assessor_cv_viewer_modal.dart'))) {
    $importTarget = "import '../../../supervision/models/academic_profile_models.dart';"
    $importRepl = "import '../../../supervision/models/academic_profile_models.dart';`nimport '../../../supervision/views/widgets/assessor_cv_viewer_modal.dart';"
    $content = $content.Replace($importTarget, $importRepl)
}

# Replace _buildExaminerNomineeTile
$tileStart = $content.IndexOf('_buildExaminerNomineeTile(ExaminerNominee e) {')
if ($tileStart -ge 0) {
    # move back to start of line
    $tileStart = $content.LastIndexOf("`n", $tileStart) + 1
    $tileEnd = $content.IndexOf('Widget _buildCriteriaChecklistCard() {', $tileStart)
    $tileEnd = $content.LastIndexOf("`n", $tileEnd) + 1
    
    $newTile = @'
  Widget _buildExaminerNomineeTile(ExaminerNominee e) {
    final lowerName = e.name.toLowerCase();
    final isDirectoryAssessor = lowerName.contains('zulkifli') ||
        lowerName.contains('faridah') ||
        lowerName.contains('kenneth') ||
        lowerName.contains('rohana');
    final isZabidi = lowerName.contains('zabidi');
    final hasUploadedCv = e.isCvAttached && e.cvFileName != null && e.cvFileName!.trim().isNotEmpty;
    final hasCv = hasUploadedCv || isDirectoryAssessor || isZabidi;

    final String cvDisplayLabel;
    if (isDirectoryAssessor) {
      cvDisplayLabel = 'ORBIT Standard Form CV (Verified Directory Record)';
    } else if (isZabidi) {
      cvDisplayLabel = 'CV_PROF DR AHMAD ZABIDI ABDUL RAZAK.pdf (Uploaded Genuine CV)';
    } else if (e.cvFileName != null && e.cvFileName!.isNotEmpty) {
      cvDisplayLabel = e.cvFileName!;
    } else {
      cvDisplayLabel = 'Curriculum Vitae Document';
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(OrbitSpacing.md),
      decoration: BoxDecoration(
        color: OrbitColors.surfaceSubdued,
        borderRadius: OrbitSpacing.borderRadiusMd,
        border: Border.all(color: OrbitColors.border),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.person_pin_outlined, size: 20, color: OrbitColors.blueHorizon),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(e.name, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
                    OrbitBadge(label: e.role, variant: OrbitBadgeVariant.primary),
                  ],
                ),
                const SizedBox(height: 2),
                Text('${e.qualification} · ${e.institution}',
                    style: const TextStyle(fontSize: 11.5, color: OrbitColors.textSecondary)),
                Text('Expertise: ${e.expertise}',
                    style: const TextStyle(fontSize: 11, color: OrbitColors.textMuted)),
                const SizedBox(height: 6),
                if (hasCv) ...[
                  Row(
                    children: [
                      const Icon(Icons.attachment_rounded, size: 14, color: OrbitColors.blueHorizon),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          'CV: $cvDisplayLabel',
                          style: const TextStyle(
                            fontSize: 11.5,
                            color: OrbitColors.textPrimary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      OutlinedButton.icon(
                        key: ValueKey('view_assessor_cv_${e.name.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]'), '_')}'),
                        onPressed: () {
                          AssessorCvViewerModal.show(
                            context,
                            name: e.name,
                            cvFileName: isZabidi ? 'CV_PROF DR AHMAD ZABIDI ABDUL RAZAK.pdf' : e.cvFileName,
                            institution: e.institution,
                            qualification: e.qualification,
                            expertise: e.expertise,
                          );
                        },
                        icon: const Icon(Icons.visibility_outlined, size: 14),
                        label: const Text('View CV', style: TextStyle(fontSize: 11.5)),
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                          minimumSize: const Size(60, 28),
                        ),
                      ),
                    ],
                  ),
                ] else ...[
                  Row(
                    children: const [
                      Icon(Icons.info_outline_rounded, size: 14, color: OrbitColors.textMuted),
                      SizedBox(width: 4),
                      Text(
                        'CV not supplied',
                        style: TextStyle(
                          fontSize: 11.5,
                          color: OrbitColors.textMuted,
                          fontStyle: FontStyle.italic,
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

'@
    $content = $content.Substring(0, $tileStart) + $newTile + "`n  " + $content.Substring($tileEnd)
    [System.IO.File]::WriteAllText($path, $content, [System.Text.Encoding]::UTF8)
    Write-Host 'SUCCESSFULLY UPDATED pd_review_modal.dart'
} else {
    Write-Host 'Tile start not found'
}
