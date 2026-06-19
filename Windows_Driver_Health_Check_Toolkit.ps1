#requires -Version 5.1
<#
.SYNOPSIS
    Windows Driver Health Check Toolkit.
.DESCRIPTION
    Read-only driver inventory and device health reporter for Windows support.
#>
[CmdletBinding()]
param([string]$OutputPath)
$stamp=Get-Date -Format 'yyyyMMdd_HHmmss'
if([string]::IsNullOrWhiteSpace($OutputPath)){$OutputPath=Join-Path ([Environment]::GetFolderPath('Desktop')) 'Driver_Health_Reports'}
New-Item -Path $OutputPath -ItemType Directory -Force|Out-Null
$drivers=Get-CimInstance Win32_PnPSignedDriver -ErrorAction SilentlyContinue|Where-Object{$_.DeviceName}|Select-Object DeviceName,DeviceClass,Manufacturer,DriverProviderName,DriverVersion,DriverDate,IsSigned,InfName
$problems=Get-CimInstance Win32_PnPEntity -ErrorAction SilentlyContinue|Where-Object{$_.ConfigManagerErrorCode -ne 0}|Select-Object Name,PNPClass,Manufacturer,Status,ConfigManagerErrorCode,DeviceID
$drivers|Export-Csv (Join-Path $OutputPath "drivers_$stamp.csv") -NoTypeInformation -Encoding UTF8
$drivers|ConvertTo-Json -Depth 5|Set-Content (Join-Path $OutputPath "drivers_$stamp.json") -Encoding UTF8
$problems|Export-Csv (Join-Path $OutputPath "problem_devices_$stamp.csv") -NoTypeInformation -Encoding UTF8
$summary=[PSCustomObject]@{Computer=$env:COMPUTERNAME;DriverCount=@($drivers).Count;ProblemDeviceCount=@($problems).Count;UnsignedCount=@($drivers|Where-Object IsSigned -ne $true).Count;Generated=Get-Date}
$html="<h1>Driver Health - $env:COMPUTERNAME</h1><p>Generated $(Get-Date)</p><h2>Summary</h2>$(@($summary)|ConvertTo-Html -Fragment)<h2>Problem Devices</h2>$($problems|ConvertTo-Html -Fragment)"
$html|ConvertTo-Html -Title 'Driver Health'|Set-Content (Join-Path $OutputPath "driver_health_$stamp.html") -Encoding UTF8
$summary|Format-List
Write-Host "Reports saved to: $OutputPath" -ForegroundColor Green
