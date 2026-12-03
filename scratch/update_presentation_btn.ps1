$path = 'C:\Users\OUM\ORBIT-Development\orbit-platform\lib\features\governance\views\presentation\orbit_presentation_view.dart'
$content = [System.IO.File]::ReadAllText($path, [System.Text.Encoding]::UTF8)

$target = "if (nominee.cvUrl.isNotEmpty) ...["
$idx = $content.IndexOf($target)
if ($idx -ge 0) {
    $btnEnd = $content.IndexOf("],", $idx) + 2
    $oldBlock = $content.Substring($idx, $btnEnd - $idx)
    $newBlock = @'
ElevatedButton.icon(
                          icon: const Icon(Icons.description_rounded, size: 14),
                          label: Text('Lihat CV — ${nominee.cvVersion.isNotEmpty ? nominee.cvVersion : "CV Rasmi"}'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: OrbitColors.blueHorizon,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                            textStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                          ),
                          onPressed: () => _showFullCvDocumentModal(
                            context,
                            academicName: nominee.name,
                            institution: nominee.institution,
                            cvVersion: nominee.cvVersion.isNotEmpty ? nominee.cvVersion : 'CV Rasmi',
                            cvUrl: nominee.cvUrl,
                          ),
                        )
'@
    $content = $content.Substring(0, $idx) + $newBlock + $content.Substring($btnEnd)
    [System.IO.File]::WriteAllText($path, $content, [System.Text.Encoding]::UTF8)
    Write-Host 'SUCCESSFULLY UPDATED presentation button'
} else {
    Write-Host 'Target not found'
}
