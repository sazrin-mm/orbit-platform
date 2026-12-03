try {
    [System.IO.Directory]::Delete("build\flutter_assets", $true)
    Write-Output "Successfully deleted build\flutter_assets"
} catch {
    Write-Output "Exception: $($_.Exception.Message)"
}
