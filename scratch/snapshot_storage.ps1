$snapshotDir = "scratch/storage_snapshot_20261025"
if (-not (Test-Path $snapshotDir)) {
    New-Item -ItemType Directory -Force -Path $snapshotDir | Out-Null
}

$chromeUserData = "$env:LOCALAPPDATA\Google\Chrome\User Data"
$storageDirs = Get-ChildItem -Path $chromeUserData -Filter "Local Storage" -Recurse -Depth 2

foreach ($dir in $storageDirs) {
    $profileName = $dir.Parent.Name
    $dest = Join-Path $snapshotDir $profileName
    if (-not (Test-Path $dest)) {
        New-Item -ItemType Directory -Force -Path $dest | Out-Null
    }
    Write-Output "Backing up Local Storage for profile: $profileName"
    Copy-Item -Path "$($dir.FullName)\*" -Destination $dest -Recurse -Force -ErrorAction SilentlyContinue
}

$itemCount = (Get-ChildItem -Path $snapshotDir -Recurse | Measure-Object).Count
Write-Output "Snapshot complete. Total backed-up items: $itemCount"
