$deanFile = "local_reference/master_data/dean_by_faculty.xlsx"
$pdFile = "local_reference/master_data/programme_director_by_programme.xlsx"

Add-Type -AssemblyName System.IO.Compression.FileSystem

function Read-Sheet($filePath) {
    $zip = [System.IO.Compression.ZipFile]::OpenRead($filePath)
    $strings = @()
    $strEntry = $zip.GetEntry("xl/sharedStrings.xml")
    if ($strEntry) {
        $reader = New-Object System.IO.StreamReader($strEntry.Open())
        $xml = [xml]$reader.ReadToEnd()
        $reader.Close()
        foreach ($si in $xml.sst.si) {
            $strings += $si.t
        }
    }
    $sheetEntry = $zip.GetEntry("xl/worksheets/sheet1.xml")
    $reader = New-Object System.IO.StreamReader($sheetEntry.Open())
    $xml = [xml]$reader.ReadToEnd()
    $reader.Close()
    $zip.Dispose()
    
    $rows = @()
    foreach ($row in $xml.worksheet.sheetData.row) {
        $cells = @()
        foreach ($c in $row.c) {
            $val = ""
            if ($c.v) {
                if ($c.t -eq "s") {
                    $val = $strings[[int]$c.v]
                } else {
                    $val = $c.v
                }
            }
            $cells += $val
        }
        $rows += (, $cells)
    }
    return $rows
}

Write-Host "=== DEAN BY FACULTY ==="
$deans = Read-Sheet $deanFile
foreach ($r in $deans) {
    $line = ($r | Where-Object { $_ -ne "" }) -join " | "
    if ($line) {
        Write-Host $line
    }
}

Write-Host "`n=== PROGRAMME DIRECTOR BY PROGRAMME ==="
$pds = Read-Sheet $pdFile
foreach ($r in $pds) {
    $line = ($r | Where-Object { $_ -ne "" }) -join " | "
    if ($line) {
        Write-Host $line
    }
}

