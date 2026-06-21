# Windows Driver Health Check Toolkit

Created by **Dewald Pretorius**.

A PowerShell 5.1 toolkit for Windows driver inventory, problem-device reporting, and guarded Plug and Play recovery.

## Files

- `Windows_Driver_Health_Check_Toolkit.ps1` — read-only signed-driver and problem-device reports.
- `Repair.ps1` — guarded device-service and rescan actions with pre/post evidence, logging, confirmation, and exit codes.

## Repair actions

```powershell
.\Repair.ps1 -Action Diagnose
.\Repair.ps1 -Action StartDeviceServices -WhatIf
.\Repair.ps1 -Action RescanDevices -Confirm
```

Repair actions require an elevated PowerShell session. The workflow does **not** remove, replace, update, or download drivers. It starts stopped device services or requests a Windows Plug and Play rescan, then records the remaining problem devices.

Source-reviewed for Windows PowerShell 5.1; not runtime-tested against every hardware and Windows build combination.
