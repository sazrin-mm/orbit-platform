Add-Type -AssemblyName System.IO.Compression.FileSystem

$filePath = "local_reference/master_data/internal_academician_by_faculty.xlsx"
$zip = [System.IO.Compression.ZipFile]::OpenRead($filePath)
$strings = @()
$strEntry = $zip.GetEntry("xl/sharedStrings.xml")
if ($strEntry) {
    $reader = New-Object System.IO.StreamReader($strEntry.Open())
    $xml = [xml]$reader.ReadToEnd()
    $reader.Close()
    foreach ($si in $xml.sst.si) {
        if ($si.t) { $strings += $si.t }
        elseif ($si.r) { $strings += ($si.r | ForEach-Object { $_.t }) -join "" }
        else { $strings += "" }
    }
}

$sheetEntry = $zip.GetEntry("xl/worksheets/sheet1.xml")
if ($sheetEntry) {
    $reader = New-Object System.IO.StreamReader($sheetEntry.Open())
    $xml = [xml]$reader.ReadToEnd()
    $reader.Close()
    
    foreach ($row in $xml.worksheet.sheetData.row) {
        $cells = @()
        foreach ($c in $row.c) {
            $val = ""
            if ($c.v) {
                if ($c.t -eq "s") {
                    $idx = [int]$c.v
                    if ($idx -lt $strings.Count) { $val = $strings[$idx] }
                } else {
                    $val = $c.v
                }
            }
            $cells += $val
        }
        $line = ($cells | Where-Object { $_ -ne "" }) -join " | "
        if ($line -match "FBM" -or $line -match "Business" -or $line -match "Management") {
            Write-Host $line
        }
    }
}
$zip.Dispose()
