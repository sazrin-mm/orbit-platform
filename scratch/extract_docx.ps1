Add-Type -AssemblyName System.IO.Compression.FileSystem
$docxPath = "local_reference/master_data/appointment_templates/Appointment letter template -external Assessor_for orbit.docx"
$zip = [System.IO.Compression.ZipFile]::OpenRead($docxPath)
$entry = $zip.GetEntry("word/document.xml")
$stream = $entry.Open()
$reader = New-Object System.IO.StreamReader($stream)
$xmlText = $reader.ReadToEnd()
$reader.Close()
$stream.Close()
$zip.Dispose()

[xml]$xmlDoc = $xmlText
$nsManager = New-Object System.Xml.XmlNamespaceManager($xmlDoc.NameTable)
$nsManager.AddNamespace("w", "http://schemas.openxmlformats.org/wordprocessingml/2006/main")

$paragraphs = $xmlDoc.SelectNodes("//w:p", $nsManager)
foreach ($p in $paragraphs) {
    $tNodes = $p.SelectNodes(".//w:t", $nsManager)
    $text = ""
    foreach ($t in $tNodes) {
        $text += $t.InnerText
    }
    if ($text.Trim().Length -gt 0) {
        Write-Output $text
    }
}
