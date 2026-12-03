$ports = @(64683, 63377, 63375, 63118, 56741, 56739, 44456)
foreach ($p in $ports) {
    try {
        $req = [System.Net.WebRequest]::Create("http://127.0.0.1:$p/")
        $req.Timeout = 1500
        $resp = $req.GetResponse()
        Write-Output "Port $p : OK - ContentType: $($resp.ContentType)"
        $resp.Close()
    } catch {
        Write-Output "Port $p : $($_.Exception.Message)"
    }
}
