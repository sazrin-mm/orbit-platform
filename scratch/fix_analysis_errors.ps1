# 1. academic_profile_models.dart - add getProfileById
$f1 = 'C:\Users\OUM\ORBIT-Development\orbit-platform\lib\features\supervision\models\academic_profile_models.dart'
$c1 = [System.IO.File]::ReadAllText($f1, [System.Text.Encoding]::UTF8)
if (!($c1.Contains('static SupervisorAcademicProfile? getProfileById'))) {
    $t1 = 'class AcademicProfileRepository {'
    $r1 = "class AcademicProfileRepository {`n  static SupervisorAcademicProfile? getProfileById(String id) => _profilesMap[id];"
    $c1 = $c1.Replace($t1, $r1)
    [System.IO.File]::WriteAllText($f1, $c1, [System.Text.Encoding]::UTF8)
    Write-Host '1. Added getProfileById'
}

# 2. assessor_cv_viewer_modal.dart - fix WindowLauncher
$f2 = 'C:\Users\OUM\ORBIT-Development\orbit-platform\lib\features\supervision\views\widgets\assessor_cv_viewer_modal.dart'
$c2 = [System.IO.File]::ReadAllText($f2, [System.Text.Encoding]::UTF8)
$c2 = $c2.Replace("WindowLauncher.openPath('documents/$effectiveFileName');", "launchWebWindow('documents/$effectiveFileName', '_blank', '');")
[System.IO.File]::WriteAllText($f2, $c2, [System.Text.Encoding]::UTF8)
Write-Host '2. Fixed WindowLauncher in assessor_cv_viewer_modal.dart'

# 3. case_application_tab.dart - remove invalid arguments
$f3 = 'C:\Users\OUM\ORBIT-Development\orbit-platform\lib\features\applications\views\widgets\case_application_tab.dart'
$c3 = [System.IO.File]::ReadAllText($f3, [System.Text.Encoding]::UTF8)
$c3 = $c3.Replace("academicProfileId: nom.academicProfileId,`n                    source: nom.source,", "")
$c3 = $c3.Replace("academicProfileId: nom.academicProfileId,`r`n                    source: nom.source,", "")
[System.IO.File]::WriteAllText($f3, $c3, [System.Text.Encoding]::UTF8)
Write-Host '3. Fixed case_application_tab.dart'

# 4. committee_paper_preview_modal.dart - add import and fix cvFileName
$f4 = 'C:\Users\OUM\ORBIT-Development\orbit-platform\lib\features\governance\views\widgets\committee_paper_preview_modal.dart'
$c4 = [System.IO.File]::ReadAllText($f4, [System.Text.Encoding]::UTF8)
if (!($c4.Contains('assessor_cv_viewer_modal.dart'))) {
    $impT4 = "import '../../view_models/governance_view_model.dart';"
    $impR4 = "$impT4`nimport '../../../supervision/views/widgets/assessor_cv_viewer_modal.dart';"
    $c4 = $c4.Replace($impT4, $impR4)
}
$c4 = $c4.Replace("cvFileName: examiner.cvUrl.isNotEmpty ? examiner.cvUrl : examiner.cvFileName,", "cvFileName: examiner.cvUrl.isNotEmpty ? examiner.cvUrl : null,")
[System.IO.File]::WriteAllText($f4, $c4, [System.Text.Encoding]::UTF8)
Write-Host '4. Fixed committee_paper_preview_modal.dart'

# 5. master_paper_table_templates.dart - fix cvFileName
$f5 = 'C:\Users\OUM\ORBIT-Development\orbit-platform\lib\features\governance\views\widgets\master_paper_table_templates.dart'
$c5 = [System.IO.File]::ReadAllText($f5, [System.Text.Encoding]::UTF8)
$c5 = $c5.Replace("cvFileName: effectiveEx.cvUrl.isNotEmpty ? effectiveEx.cvUrl : effectiveEx.cvFileName,", "cvFileName: effectiveEx.cvUrl.isNotEmpty ? effectiveEx.cvUrl : null,")
[System.IO.File]::WriteAllText($f5, $c5, [System.Text.Encoding]::UTF8)
Write-Host '5. Fixed master_paper_table_templates.dart'

# 6. assessor_workspace_view.dart - fix supervisions & onProfileSaved
$f6 = 'C:\Users\OUM\ORBIT-Development\orbit-platform\lib\features\supervision\views\assessor_workspace_view.dart'
$c6 = [System.IO.File]::ReadAllText($f6, [System.Text.Encoding]::UTF8)
$c6 = $c6.Replace("academicProfile.supervisions.isNotEmpty", "academicProfile.externalSupervisionRecords.isNotEmpty")
$c6 = $c6.Replace("onProfileSaved: (updated) {", "onSaved: (updated) {")
[System.IO.File]::WriteAllText($f6, $c6, [System.Text.Encoding]::UTF8)
Write-Host '6. Fixed assessor_workspace_view.dart'

# 7. pgr12_1_supervisor_report_modal.dart - add final r = widget.report
$f7 = 'C:\Users\OUM\ORBIT-Development\orbit-platform\lib\features\supervision\views\widgets\pgr12_1_supervisor_report_modal.dart'
$c7 = [System.IO.File]::ReadAllText($f7, [System.Text.Encoding]::UTF8)
$lbTarget = "builder: (context, fConstraints) {"
$lbRepl = "builder: (context, fConstraints) {`n            final r = widget.report;"
if (!($c7.Contains($lbRepl))) {
    $c7 = $c7.Replace($lbTarget, $lbRepl)
    [System.IO.File]::WriteAllText($f7, $c7, [System.Text.Encoding]::UTF8)
    Write-Host '7. Added final r = widget.report in pgr12_1_supervisor_report_modal.dart'
}
