Add-Type -AssemblyName System.IO.Compression.FileSystem

$filePath = "local_reference/master_data/doctoral_master_database.xlsx"
$zip = [System.IO.Compression.ZipFile]::OpenRead((Resolve-Path $filePath))

$sharedStrings = [System.Collections.Generic.List[string]]::new()
$ssEntry = $zip.GetEntry('xl/sharedStrings.xml')
if ($ssEntry) {
    $reader = New-Object System.IO.StreamReader($ssEntry.Open())
    $xml = [xml]$reader.ReadToEnd()
    $reader.Close()
    foreach ($si in $xml.sst.si) {
        if ($si.t) {
            $sharedStrings.Add($si.t)
        } elseif ($si.r) {
            $tVal = ($si.r | ForEach-Object { $_.t }) -join ''
            $sharedStrings.Add($tVal)
        } else {
            $sharedStrings.Add('')
        }
    }
}

$se = $zip.GetEntry('xl/worksheets/sheet1.xml')
$reader = New-Object System.IO.StreamReader($se.Open())
$sxml = [xml]$reader.ReadToEnd()
$reader.Close()

$rows = $sxml.worksheet.sheetData.row

function Get-ColLetter($cellRef) {
    return ($cellRef -replace '\d+','')
}

function ColLetterToNumber($col) {
    $num = 0
    for ($i = 0; $i -lt $col.Length; $i++) {
        $num = $num * 26 + ([int][char]$col[$i] - [int][char]'A' + 1)
    }
    return $num
}

# Parse headers from row 1
$headers = @{}
$headerList = @()
$headerRow = $rows[0]
foreach ($c in $headerRow.c) {
    $colLetter = Get-ColLetter $c.r
    $colNum = ColLetterToNumber $colLetter
    $v = $c.v
    if ($c.t -eq 's' -and $v -ne $null) {
        $v = $sharedStrings[[int]$v]
    }
    $headers[$colNum] = $v
    $headerList += [PSCustomObject]@{ Col = $colNum; Letter = $colLetter; Name = $v }
}

Write-Host "Total XML Rows: $($rows.Count)"

$studIdColNum = -1
$pdResultColNums = @()
$vivaResultColNums = @()

foreach ($h in $headerList) {
    if ($h.Name -match 'MATRIC|STUDENT ID|STUDENT_ID') {
        $studIdColNum = $h.Col
        Write-Host "Student ID column found at Col $($h.Col) ($($h.Letter)): $($h.Name)"
    }
    if ($h.Name -match 'PD.*RESULT|PROPOSAL.*RESULT|RESULT.*PD') {
        $pdResultColNums += $h.Col
        Write-Host "PD Result column found at Col $($h.Col) ($($h.Letter)): $($h.Name)"
    }
    if ($h.Name -match 'VIVA.*RESULT|RESULT.*VIVA') {
        $vivaResultColNums += $h.Col
        Write-Host "Viva Result column found at Col $($h.Col) ($($h.Letter)): $($h.Name)"
    }
}

$dataRowsCount = $rows.Count - 1
$studentIdMap = @{}
$rowsWithoutId = 0
$rowsWithNonblankId = 0
$rowSignatures = @{}
$exactDupCount = 0

$parsedRows = @()

for ($rIdx = 1; $rIdx -lt $rows.Count; $rIdx++) {
    $row = $rows[$rIdx]
    $rowCells = @{}
    $rowText = ""
    
    foreach ($c in $row.c) {
        $colLetter = Get-ColLetter $c.r
        $colNum = ColLetterToNumber $colLetter
        $v = $c.v
        if ($c.t -eq 's' -and $v -ne $null) {
            $v = $sharedStrings[[int]$v]
        }
        $rowCells[$colNum] = $v
        $rowText += "$($colNum):$($v)|"
    }
    
    $sid = ""
    if ($rowCells.ContainsKey($studIdColNum) -and $rowCells[$studIdColNum] -ne $null) {
        $sid = $rowCells[$studIdColNum].ToString().Trim()
    }
    
    if ([string]::IsNullOrWhiteSpace($sid)) {
        $rowsWithoutId++
    } else {
        $rowsWithNonblankId++
        if ($studentIdMap.ContainsKey($sid)) {
            $studentIdMap[$sid].Add($row.r)
        } else {
            $list = [System.Collections.Generic.List[string]]::new()
            $list.Add($row.r)
            $studentIdMap[$sid] = $list
        }
    }
    
    if ($rowSignatures.ContainsKey($rowText)) {
        $rowSignatures[$rowText]++
        $exactDupCount++
    } else {
        $rowSignatures[$rowText] = 1
    }
    
    $parsedRows += [PSCustomObject]@{
        RowNumber = $row.r
        StudentId = $sid
        Cells = $rowCells
        Signature = $rowText
    }
}

$uniqueStudentIds = $studentIdMap.Keys.Count
$repeatedIds = $studentIdMap.GetEnumerator() | Where-Object { $_.Value.Count -gt 1 }
$maxOccurrences = 0
$maxSid = ""
foreach ($item in $studentIdMap.GetEnumerator()) {
    if ($item.Value.Count -gt $maxOccurrences) {
        $maxOccurrences = $item.Value.Count
        $maxSid = $item.Key
    }
}

# Check for PD and Viva Resubmissions among repeated IDs
$pdResubRows = 0
$vivaResubRows = 0
$materialDiffRepeatedRows = 0

foreach ($item in $repeatedIds) {
    $sid = $item.Key
    $rowNums = $item.Value
    
    # Check if rows for this student ID are materially different
    $firstRowSig = ""
    $hasDiff = $false
    $hasPdResub = $false
    $hasVivaResub = $false
    
    foreach ($rNum in $rowNums) {
        $pRow = $parsedRows | Where-Object { $_.RowNumber -eq $rNum }
        if ($firstRowSig -eq "") {
            $firstRowSig = $pRow.Signature
        } elseif ($firstRowSig -ne $pRow.Signature) {
            $hasDiff = $true
        }
        
        # Check text in all cells for RESUBMISSION keywords
        foreach ($k in $pRow.Cells.Keys) {
            $val = $pRow.Cells[$k]
            if ($val -match 'RESUB|RE-SUB|REPEAT|2ND PD|2ND VIVA|FAIL.*REPEAT') {
                if ($val -match 'PD|PROPOSAL') { $hasPdResub = $true }
                if ($val -match 'VIVA') { $hasVivaResub = $true }
            }
        }
    }
    if ($hasDiff) { $materialDiffRepeatedRows += $rowNums.Count }
    if ($hasPdResub) { $pdResubRows += $rowNums.Count }
    if ($hasVivaResub) { $vivaResubRows += $rowNums.Count }
}

Write-Host "=================================================="
Write-Host "STATISTICAL SUMMARY OF DOCTORAL MASTER DATABASE"
Write-Host "=================================================="
Write-Host "Total physical data rows: $dataRowsCount"
Write-Host "Rows with nonblank Student ID: $rowsWithNonblankId"
Write-Host "Rows without Student ID: $rowsWithoutId"
Write-Host "Number of unique Student IDs: $uniqueStudentIds"
Write-Host "Student IDs appearing more than once: $($repeatedIds.Count)"
Write-Host "Maximum number of row occurrences for one Student ID: $maxOccurrences (Student ID: $maxSid)"
Write-Host "Exact duplicate rows: $exactDupCount"
Write-Host "Materially different repeated rows (representing separate cycles/snapshots): $materialDiffRepeatedRows"
Write-Host "Repeated rows potentially associated with PD Resubmission: $pdResubRows"
Write-Host "Repeated rows potentially associated with Viva Resubmission: $vivaResubRows"
Write-Host "=================================================="

Write-Host "Sample Repeated Student IDs with Row Counts and Details:"
$repeatedIds | Select-Object -First 10 | ForEach-Object {
    $sid = $_.Key
    $rowsArr = $_.Value -join ', '
    Write-Host "  Student ID: $sid -> $($_.Value.Count) rows (Excel Rows: $rowsArr)"
}

$zip.Dispose()
