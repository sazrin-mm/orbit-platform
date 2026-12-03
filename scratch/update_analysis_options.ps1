$p = 'C:\Users\OUM\ORBIT-Development\orbit-platform\analysis_options.yaml'
$c = [System.IO.File]::ReadAllText($p, [System.Text.Encoding]::UTF8)
if (!($c.Contains('- scratch/**'))) {
    $c = $c.Replace('- linux/**', "- linux/**`n    - scratch/**")
    [System.IO.File]::WriteAllText($p, $c, [System.Text.Encoding]::UTF8)
    Write-Host 'Added - scratch/** to analysis_options.yaml'
}
