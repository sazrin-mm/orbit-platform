Add-Type -AssemblyName System.IO.Compression.FileSystem
Get-ChildItem local_reference/master_data/*.xlsx | ForEach-Object {
    $fn = $_.Name
    $z = [System.IO.Compression.ZipFile]::OpenRead($_.FullName)
    $se = $z.GetEntry("xl/sharedStrings.xml")
    if ($se) {
        $r = New-Object System.IO.StreamReader($se.Open())
        $x = [xml]$r.ReadToEnd()
        $r.Close()
        foreach ($si in $x.sst.si) {
            if ($si.t -match "Faridah" -or $si.t -match "Aziah") {
                Write-Host "$fn : $($si.t)"
            }
        }
    }
    $z.Dispose()
}
