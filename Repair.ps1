#requires -Version 5.1
<#
.SYNOPSIS
  Guarded repair companion for Windows Driver Health Check Toolkit.
.DESCRIPTION
  Created by Dewald Pretorius. Captures pre-change device evidence, optionally
  starts required device services and requests a Plug and Play rescan. It does
  not remove, replace, or download drivers.
#>
[CmdletBinding(SupportsShouldProcess=$true,ConfirmImpact='Medium')]
param(
    [ValidateSet('Diagnose','StartDeviceServices','RescanDevices')]
    [string]$Action='Diagnose',
    [string]$OutputPath=(Join-Path ([Environment]::GetFolderPath('Desktop')) 'Driver_Health_Repair')
)
$ErrorActionPreference='Stop'
$ExitPrerequisite=3;$ExitActionFailure=5;$ExitVerificationFailure=6
function Test-Administrator {
    $principal=New-Object Security.Principal.WindowsPrincipal([Security.Principal.WindowsIdentity]::GetCurrent())
    $principal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
}
New-Item -ItemType Directory -Path $OutputPath -Force|Out-Null
$stamp=Get-Date -Format 'yyyyMMdd_HHmmss';$logPath=Join-Path $OutputPath "Repair_$stamp.log"
function Write-RepairLog([string]$Message){$line='{0:u} {1}' -f (Get-Date),$Message;Write-Host $line;Add-Content -LiteralPath $logPath -Value $line}
$services=@('DeviceInstall','DsmSvc')
$before=[ordered]@{
    Action=$Action
    Services=@($services|ForEach-Object{Get-Service -Name $_ -ErrorAction SilentlyContinue|Select-Object Name,Status,StartType})
    ProblemDevices=@(Get-CimInstance Win32_PnPEntity -ErrorAction SilentlyContinue|Where-Object ConfigManagerErrorCode -ne 0|Select-Object Name,PNPClass,Status,ConfigManagerErrorCode,DeviceID)
}
$before|ConvertTo-Json -Depth 6|Set-Content -LiteralPath (Join-Path $OutputPath "PreRepair_$stamp.json") -Encoding UTF8
if($Action -eq 'Diagnose'){Write-RepairLog '[COMPLETE] Read-only device snapshot saved.';exit 0}
if(-not(Test-Administrator)){Write-RepairLog '[FAILED] Run from an elevated PowerShell session.';exit $ExitPrerequisite}
try{
    if($Action -eq 'StartDeviceServices' -and $PSCmdlet.ShouldProcess(($services -join ', '),'Start stopped device services')){
        foreach($name in $services){$service=Get-Service -Name $name -ErrorAction SilentlyContinue;if($service -and $service.Status -eq 'Stopped'){Start-Service -Name $name}}
        Start-Sleep -Seconds 2
        $stopped=@($services|Where-Object{(Get-Service -Name $_ -ErrorAction SilentlyContinue).Status -eq 'Stopped'})
        if($stopped.Count -gt 0){throw "Services remain stopped: $($stopped -join ', ')"}
    }
    elseif($Action -eq 'RescanDevices' -and $PSCmdlet.ShouldProcess('Plug and Play device tree','Request device rescan')){
        $pnputil=Join-Path $env:WINDIR 'System32\pnputil.exe'
        if(-not(Test-Path -LiteralPath $pnputil)){throw 'pnputil.exe was not found.'}
        $process=Start-Process -FilePath $pnputil -ArgumentList '/scan-devices' -Wait -PassThru -NoNewWindow
        if($process.ExitCode -ne 0){throw "Device rescan exited with code $($process.ExitCode)."}
    }
}catch{Write-RepairLog "[FAILED] $($_.Exception.Message)";exit $ExitActionFailure}
$afterProblems=@(Get-CimInstance Win32_PnPEntity -ErrorAction SilentlyContinue|Where-Object ConfigManagerErrorCode -ne 0|Select-Object Name,PNPClass,Status,ConfigManagerErrorCode,DeviceID)
$afterProblems|ConvertTo-Json -Depth 5|Set-Content -LiteralPath (Join-Path $OutputPath "PostRepair_$stamp.json") -Encoding UTF8
Write-RepairLog "[VERIFY] Problem devices after action: $($afterProblems.Count)"
Write-RepairLog '[COMPLETE] Repair action completed. No drivers were removed or downloaded.'
exit 0
