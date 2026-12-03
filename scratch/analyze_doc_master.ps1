$excel = New-Object -ComObject Excel.Application
$excel.Visible = $false
$excel.DisplayAlerts = $false

try {
    $filePath = "c:\Users\OUM\ORBIT-Development\orbit-platform\local_reference\master_data\doctoral_master_database.xlsx"
    $wb = $excel.Workbooks.Open($filePath, 0, $true)
    $ws = $wb.Sheets.Item(1)
    
    $usedRange = $ws.UsedRange
    $rowCount = $usedRange.Rows.Count
    $colCount = $usedRange.Columns.Count
    
    # Read headers
    $headers = @()
    for ($c = 1; $c -le $colCount; $c++) {
        $headers += $ws.Cells.Item(1, $c).Text
    }
    
    # Find key column indexes
    $studIdCol = -1
    $nameCol = -1
    $pdResultCol = -1
    $vivaResultCol = -1
    
    for ($i = 0; $i -lt $headers.Count; $i++) {
        $h = $headers[$i]
        if ($h -match "STUDENT ID|MATRIC|STUDENT_ID") { $studIdCol = $i + 1 }
        if ($h -match "STUDENT NAME|NAME") { if ($nameCol -eq -1) { $nameCol = $i + 1 } }
        if ($h -match "PD.*RESULT|PROPOSAL.*RESULT") { $pdResultCol = $i + 1 }
        if ($h -match "VIVA.*RESULT") { $vivaResultCol = $i + 1 }
    }
    
    Write-Host "Total Rows in sheet: $rowCount"
    Write-Host "Total Cols: $colCount"
    Write-Host "StudentID Col Index: $studIdCol ($($headers[$studIdCol-1]))"
    Write-Host "PD Result Col Index: $pdResultCol"
    Write-Host "Viva Result Col Index: $vivaResultCol"
    
    # Read data
    $dataRows = $rowCount - 1
    $studentIdCounts = @{}
    $blankIdRows = 0
    $allRows = @()
    
    for ($r = 2; $r -le $rowCount; $r++) {
        $sid = $ws.Cells.Item($r, $studIdCol).Text.Trim()
        $rowText = ""
        # capture a hash or concatenated string for exact duplicate check
        for ($c = 1; $c -le [Math]::Min(30, $colCount); $c++) {
            $rowText += $ws.Cells.Item($r, $c).Text + "|"
        }
        
        if ([string]::IsNullOrWhiteSpace($sid)) {
            $blankIdRows++
        } else {
            if ($studentIdCounts.ContainsKey($sid)) {
                $studentIdCounts[$sid]++
            } else {
                $studentIdCounts[$sid] = 1
            }
        }
        $allRows += [PSCustomObject]@{
            Row = $r
            StudentId = $sid
            RowHash = $rowText
        }
    }
    
    $uniqueStudentIds = $studentIdCounts.Keys.Count
    $multiRows = $studentIdCounts.GetEnumerator() | Where-Object { $_.Value -gt 1 }
    $maxOccurrences = ($studentIdCounts.Values | Measure-Object -Maximum).Maximum
    
    # Check exact duplicates
    $hashCounts = $allRows | Group-Object RowHash | Where-Object { $_.Count -gt 1 }
    $exactDupRows = ($hashCounts | Measure-Object -Sum -Property Count).Sum
    
    Write-Host "Physical Data Rows: $dataRows"
    Write-Host "Rows with Nonblank Student ID: $($dataRows - $blankIdRows)"
    Write-Host "Rows without Student ID: $blankIdRows"
    Write-Host "Unique Student IDs: $uniqueStudentIds"
    Write-Host "Student IDs appearing > 1 time: $($multiRows.Count)"
    Write-Host "Max occurrences for single Student ID: $maxOccurrences"
    Write-Host "Exact duplicate rows count: $exactDupRows"
    
    Write-Host "Sample Repeated Student IDs:"
    $multiRows | Select-Object -First 10 | ForEach-Object {
        Write-Host "  $($_.Key): $($_.Value) rows"
    }

} finally {
    $wb.Close($false)
    $excel.Quit()
    [System.Runtime.Interopservices.Marshal]::ReleaseComObject($excel) | Out-Null
}
