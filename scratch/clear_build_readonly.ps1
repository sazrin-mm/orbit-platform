$items = Get-ChildItem -Path "build" -Recurse -Force
foreach ($item in $items) {
    if ($item.Attributes -band [System.IO.FileAttributes]::ReadOnly) {
        Write-Output "Found ReadOnly: $($item.FullName)"
        $item.Attributes = $item.Attributes -bxor [System.IO.FileAttributes]::ReadOnly
        Write-Output "Cleared ReadOnly on: $($item.FullName)"
    }
}
Write-Output "Finished clearing ReadOnly attributes in build/."
