$p = 'C:\Users\OUM\ORBIT-Development\orbit-platform\lib\features\supervision\views\widgets\pgr12_1_supervisor_report_modal.dart'
$c = [System.IO.File]::ReadAllText($p, [System.Text.Encoding]::UTF8)

$oldSnippet = @'
                                         TextButton.icon(
                                           onPressed: () {
                                             AssessorCvViewerModal.show(
                                               context,
                                               name: nominee.name,
                                               cvFileName: nominee.cvFileName,
                                               institution: nominee.institution,
                                               qualification: nominee.qualification,
                                               expertise: nominee.expertise,
                                               academicProfileId: nominee.academicProfileId,
                                               source: nominee.source,
                                               uploadedFile: nominee.uploadedCvFile,
                                             );
                                           },
                                           icon: const Icon(Icons.description_outlined, size: 14),
                                           label: const Text('View CV', style: TextStyle(fontSize: 11)),
                                         )
                                         ),
                                       ],
'@

$newSnippet = @'
                                         TextButton.icon(
                                           onPressed: () {
                                             AssessorCvViewerModal.show(
                                               context,
                                               name: nominee.name,
                                               cvFileName: nominee.cvFileName,
                                               institution: nominee.institution,
                                               qualification: nominee.qualification,
                                               expertise: nominee.expertise,
                                               academicProfileId: nominee.academicProfileId,
                                               source: nominee.source,
                                             );
                                           },
                                           icon: const Icon(Icons.description_outlined, size: 14),
                                           label: const Text('View CV', style: TextStyle(fontSize: 11)),
                                         ),
                                       ],
'@

if ($c.Contains($oldSnippet)) {
    $c = $c.Replace($oldSnippet, $newSnippet)
    [System.IO.File]::WriteAllText($p, $c, [System.Text.Encoding]::UTF8)
    Write-Host 'SUCCESS fixing pgr12_1_supervisor_report_modal.dart nominee button'
} else {
    Write-Host 'Target snippet not found in pgr12_1_supervisor_report_modal.dart'
}
