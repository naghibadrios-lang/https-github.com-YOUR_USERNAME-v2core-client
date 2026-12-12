# Optional Windows 10 helper to run V2Core TUN without UAC prompt each time
param(
    [Parameter(Mandatory=$true)]
    [string]$ExePath
)

$TaskName = "V2CoreElevatedService"
$Action = New-ScheduledTaskAction -Execute $ExePath
$Principal = New-ScheduledTaskPrincipal -UserId "SYSTEM" -RunLevel Highest
Register-ScheduledTask -TaskName $TaskName -Action $Action -Principal $Principal -Force
Write-Host "Registered $TaskName for privilege-free TUN mode."
