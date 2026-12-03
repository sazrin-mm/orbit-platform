$files = Get-ChildItem -Path "build\flutter_assets" -Recurse
foreach ($f in $files) {
    if ($f.IsReadOnly) {
        $f.IsReadOnly = $false
        Write-Output "Made writable: $($f.FullName)"
    }
}
Write-Output "Done checking read-only."
