$path = 'C:\Users\OUM\ORBIT-Development\orbit-platform\lib\features\governance\views\widgets\master_paper_table_templates.dart'
$content = [System.IO.File]::ReadAllText($path, [System.Text.Encoding]::UTF8)

# Add import
if (!($content.Contains('assessor_cv_viewer_modal.dart'))) {
    $importTarget = "import '../../models/master_committee_paper.dart';"
    $importRepl = "$importTarget`nimport '../../../supervision/views/widgets/assessor_cv_viewer_modal.dart';"
    $content = $content.Replace($importTarget, $importRepl)
}

# Update _buildSupervisorDetail
$supTarget = @'
        if (sup.cvUrl.isNotEmpty) ...[
          const SizedBox(height: 4),
          Wrap(
            spacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              const Icon(Icons.link_rounded, size: 14, color: OrbitColors.blueHorizon),
              Text(
                'CV: ${sup.cvVersion}',
                style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: OrbitColors.blueHorizon, decoration: TextDecoration.underline),
              ),
              const OrbitBadge(label: 'CV VERIFIED', variant: OrbitBadgeVariant.success),
            ],
          ),
        ],
'@

$supRepl = @'
        if (sup.cvUrl.isNotEmpty) ...[
          const SizedBox(height: 4),
          Builder(
            builder: (ctx) => InkWell(
              onTap: () {
                AssessorCvViewerModal.show(
                  ctx,
                  name: sup.name,
                  institution: sup.institutionName,
                  expertise: sup.expertise,
                  cvFileName: sup.cvUrl.isNotEmpty ? sup.cvUrl : null,
                );
              },
              child: Wrap(
                spacing: 6,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  const Icon(Icons.link_rounded, size: 14, color: OrbitColors.blueHorizon),
                  Text(
                    'CV: ${sup.cvVersion}',
                    style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: OrbitColors.blueHorizon, decoration: TextDecoration.underline),
                  ),
                  const OrbitBadge(label: 'CV VERIFIED', variant: OrbitBadgeVariant.success),
                ],
              ),
            ),
          ),
        ],
'@

if ($content.Contains($supTarget)) {
    $content = $content.Replace($supTarget, $supRepl)
    Write-Host 'Replaced supervisor CV in master_paper_table_templates.dart'
}

# Update viva examiner CV
$vivaExTarget = @'
              if (effectiveEx.cvUrl.isNotEmpty) ...[
                const Icon(Icons.link_rounded, size: 14, color: OrbitColors.blueHorizon),
                Text(
                  'CV: ${effectiveEx.cvVersion}',
                  style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: OrbitColors.blueHorizon, decoration: TextDecoration.underline),
                ),
                const OrbitBadge(label: 'CV VERIFIED', variant: OrbitBadgeVariant.success),
              ],
'@

$vivaExRepl = @'
              if (effectiveEx.cvUrl.isNotEmpty) ...[
                Builder(
                  builder: (ctx) => InkWell(
                    onTap: () {
                      AssessorCvViewerModal.show(
                        ctx,
                        name: effectiveEx.name,
                        institution: effectiveEx.institution,
                        qualification: effectiveEx.qualification,
                        expertise: effectiveEx.expertise,
                        cvFileName: effectiveEx.cvUrl.isNotEmpty ? effectiveEx.cvUrl : effectiveEx.cvFileName,
                      );
                    },
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.link_rounded, size: 14, color: OrbitColors.blueHorizon),
                        const SizedBox(width: 3),
                        Text(
                          'CV: ${effectiveEx.cvVersion}',
                          style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: OrbitColors.blueHorizon, decoration: TextDecoration.underline),
                        ),
                        const SizedBox(width: 4),
                        const OrbitBadge(label: 'CV VERIFIED', variant: OrbitBadgeVariant.success),
                      ],
                    ),
                  ),
                ),
              ],
'@

if ($content.Contains($vivaExTarget)) {
    $content = $content.Replace($vivaExTarget, $vivaExRepl)
    Write-Host 'Replaced viva examiner CV in master_paper_table_templates.dart'
}

# Update non-viva examiner CV
$nonVivaExTarget = @'
        ] else if (effectiveEx.cvUrl.isNotEmpty) ...[
          const SizedBox(height: 4),
          Wrap(
            spacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              const Icon(Icons.link_rounded, size: 14, color: OrbitColors.blueHorizon),
              Text(
                'CV: ${effectiveEx.cvVersion}',
                style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: OrbitColors.blueHorizon, decoration: TextDecoration.underline),
              ),
              const OrbitBadge(label: 'CV VERIFIED', variant: OrbitBadgeVariant.success),
            ],
          ),
        ],
'@

$nonVivaExRepl = @'
        ] else if (effectiveEx.cvUrl.isNotEmpty) ...[
          const SizedBox(height: 4),
          Builder(
            builder: (ctx) => InkWell(
              onTap: () {
                AssessorCvViewerModal.show(
                  ctx,
                  name: effectiveEx.name,
                  institution: effectiveEx.institution,
                  qualification: effectiveEx.qualification,
                  expertise: effectiveEx.expertise,
                  cvFileName: effectiveEx.cvUrl.isNotEmpty ? effectiveEx.cvUrl : effectiveEx.cvFileName,
                );
              },
              child: Wrap(
                spacing: 6,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  const Icon(Icons.link_rounded, size: 14, color: OrbitColors.blueHorizon),
                  Text(
                    'CV: ${effectiveEx.cvVersion}',
                    style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: OrbitColors.blueHorizon, decoration: TextDecoration.underline),
                  ),
                  const OrbitBadge(label: 'CV VERIFIED', variant: OrbitBadgeVariant.success),
                ],
              ),
            ),
          ),
        ],
'@

if ($content.Contains($nonVivaExTarget)) {
    $content = $content.Replace($nonVivaExTarget, $nonVivaExRepl)
    Write-Host 'Replaced non-viva examiner CV in master_paper_table_templates.dart'
}

[System.IO.File]::WriteAllText($path, $content, [System.Text.Encoding]::UTF8)
Write-Host 'SUCCESS in master_paper_table_templates.dart'
