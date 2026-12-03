$p = 'C:\Users\OUM\ORBIT-Development\orbit-platform\lib\features\supervision\views\widgets\pgr12_1_supervisor_report_modal.dart'
$c = [System.IO.File]::ReadAllText($p, [System.Text.Encoding]::UTF8)

$t = "uploadedFile: nominee.uploadedCvFile,"
$idx = $c.IndexOf($t)
if ($idx -ge 0) {
    $closeIdx = $c.IndexOf("if (!_effectiveReadOnly)", $idx)
    # The region between $idx and $closeIdx contains:
    # uploadedFile: nominee.uploadedCvFile,
    #                                             );
    #                                           },
    #                                           icon: const Icon(Icons.description_outlined, size: 14),
    #                                           label: const Text('View CV', style: TextStyle(fontSize: 11)),
    #                                         )
    #                                         ),
    #                                       ],
    
    $startIdx = $c.LastIndexOf("TextButton.icon(", $idx)
    $endIdx = $c.LastIndexOf("],", $closeIdx) + 2
    
    $replacement = @'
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
    $c = $c.Substring(0, $startIdx) + $replacement + $c.Substring($endIdx)
    [System.IO.File]::WriteAllText($p, $c, [System.Text.Encoding]::UTF8)
    Write-Host 'SUCCESS fixing button in supervisor modal'
} else {
    Write-Host 'Target not found'
}
