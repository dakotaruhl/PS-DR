# Microsoft Teams Rooms - Power Settings Detection
# Intended for Microsoft Intune Remediations
#
# Exit 0 = Compliant
# Exit 1 = Remediation required

$ErrorActionPreference = 'Stop'

# Power setting GUIDs
$SleepSubGroup = '238C9FA8-0AAD-41ED-83F4-97BE242C8F20'

$PowerSettings = @(
    @{
        Name         = 'Sleep after'
        SettingGuid  = '29F6C1DB-86DA-48C5-9FDB-F2B67B1F44DA'
        ExpectedAC   = 0
    }
    @{
        Name         = 'Hibernate after'
        SettingGuid  = '9D7815A6-7EE4-497E-8888-515A05F02364'
        ExpectedAC   = 0
    }
    @{
        Name         = 'Unattended sleep timeout'
        SettingGuid  = '7BC4A2F9-D8FC-4469-B07B-33EB785AACA0'
        ExpectedAC   = 0
    }
)

$NonCompliantSettings = @()

foreach ($Setting in $PowerSettings) {

    try {
        $Output = powercfg.exe /QUERY SCHEME_CURRENT $SleepSubGroup $Setting.SettingGuid 2>&1

        $ACLine = $Output |
            Select-String -Pattern 'Current AC Power Setting Index'

        if (-not $ACLine) {
            $NonCompliantSettings += "$($Setting.Name): unable to determine AC value"
            continue
        }

        if ($ACLine.Line -match '0x([0-9a-fA-F]+)') {
            $CurrentACValue = [Convert]::ToInt32($Matches[1], 16)
        }
        else {
            $NonCompliantSettings += "$($Setting.Name): unable to parse AC value"
            continue
        }

        if ($CurrentACValue -ne $Setting.ExpectedAC) {
            $NonCompliantSettings += "$($Setting.Name): $CurrentACValue seconds"
        }
    }
    catch {
        $NonCompliantSettings += "$($Setting.Name): detection error"
    }
}

if ($NonCompliantSettings.Count -gt 0) {
    Write-Output "Non-compliant MTR power settings: $($NonCompliantSettings -join '; ')"
    exit 1
}

Write-Output 'Compliant: Sleep, hibernate, and unattended sleep are disabled while on AC power.'
exit 0