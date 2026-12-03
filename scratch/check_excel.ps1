Add-Type -AssemblyName System.IO.Compression.FileSystem

function Search-Zip($path) {
    $zip = [System.IO.Compression.ZipFile]::OpenRead($path)
    foreach ($entry in $zip.Entries) {
        if ($entry.FullName -like "*.xml") {
            $stream = $entry.Open()
            $reader = New-Object System.IO.StreamReader($stream)
            $text = $reader.ReadToEnd()
            $reader.Close()
            if ($text -match 'faridah') {
                Write-Host "Found in $($entry.FullName) of $path"
                [regex]::Matches($text, '(?i).{0,50}faridah.{0,50}') | ForEach-Object { Write-Host $_.Value }
            }
        }
    }
    $zip.Dispose()
}

Get-ChildItem -Path "local_reference/master_data/*.xlsx" | ForEach-Object {
    Search-Zip $_.FullName
}
