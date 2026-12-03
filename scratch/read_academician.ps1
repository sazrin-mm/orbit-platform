$f = "local_reference/master_data/internal_academician_by_faculty.xlsx"
Add-Type -AssemblyName System.IO.Compression.FileSystem
$z = [System.IO.Compression.ZipFile]::OpenRead($f)
$s = @()
$se = $z.GetEntry("xl/sharedStrings.xml")
if ($se) {
    $r = New-Object System.IO.StreamReader($se.Open())
    $x = [xml]$r.ReadToEnd()
    $r.Close()
    foreach ($si in $x.sst.si) { $s += $si.t }
}
foreach ($entry in $z.Entries) {
    if ($entry.FullName -like "xl/worksheets/*.xml") {
        $r = New-Object System.IO.StreamReader($entry.Open())
        $x = [xml]$r.ReadToEnd()
        $r.Close()
        foreach ($row in $x.worksheet.sheetData.row) {
            $cells = @()
            foreach ($c in $row.c) {
                if ($c.v) {
                    if ($c.t -eq "s") { $cells += $s[[int]$c.v] }
                    else { $cells += $c.v }
                }
            }
            $line = ($cells | Where-Object { $_ -ne "" }) -join " | "
            if ($line -match "Faridah" -or $line -match "Aziah") {
                Write-Host "$($entry.FullName): $line"
            }
        }
    }
}
$z.Dispose()
