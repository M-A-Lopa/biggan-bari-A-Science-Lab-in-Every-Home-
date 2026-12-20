# Starts the Bondhu AI service on http://127.0.0.1:8000. Add -Lan so a phone on the same Wi-Fi can use it.
param([switch]$Lan)
Set-Location $PSScriptRoot
$extra = @()
if ($Lan) { $extra += "--lan" }
& "$PSScriptRoot\.venv\Scripts\python.exe" -m service.app @extra
