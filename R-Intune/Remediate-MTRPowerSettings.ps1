# Microsoft Teams Rooms - Power Settings Remediation
# Intended for Microsoft Intune Remediations
#
# Configures the active Windows power plan so the Teams Rooms PC
# doesn't sleep or hibernate while connected to AC power.

$ErrorActionPreference = 'Stop'

# Power setting GUIDs
$SleepSubGroup = '238C9FA8-0AAD-41ED-83F4-97BE242C8F20'

$PowerSettings = @(
    @{
        Name        = 'Sleep after'
        SettingGuid = '29F6C1DB-86DA-48C5-9FDB-F2B67B1F44DA'
        Value       = 0
    }
    @{
        Name        = 'Hibernate after'
        SettingGuid = '9D7815A6-7EE4-497E-8888-515A05F02364'
        Value       = 0
    }
    @{
        Name        = 'Unattended sleep timeout'
        SettingGuid = '7BC4A2F9-D8FC-4469-B07B-33EB785AACA0'
        Value       = 0
    }
)

$RemediatedSettings = @()

try {

    foreach ($Setting in $PowerSettings) {

        $PowerCfgArguments = @(
            '/SETACVALUEINDEX'
            'SCHEME_CURRENT'
            $SleepSubGroup
            $Setting.SettingGuid
            $Setting.Value
        )

        $Process = Start-Process `
            -FilePath "$env:SystemRoot\System32\powercfg.exe" `
            -ArgumentList $PowerCfgArguments `
            -Wait `
            -PassThru `
            -NoNewWindow

        if ($Process.ExitCode -ne 0) {
            throw "powercfg failed while configuring $($Setting.Name). Exit code: $($Process.ExitCode)"
        }

        $RemediatedSettings += $Setting.Name
    }

    # Re-activate the current power scheme so changes take effect.
    $Process = Start-Process `
        -FilePath "$env:SystemRoot\System32\powercfg.exe" `
        -ArgumentList '/SETACTIVE', 'SCHEME_CURRENT' `
        -Wait `
        -PassThru `
        -NoNewWindow

    if ($Process.ExitCode -ne 0) {
        throw "Unable to reactivate the current power scheme. Exit code: $($Process.ExitCode)"
    }

    Write-Output "Successfully remediated MTR power settings: $($RemediatedSettings -join ', ')"
    exit 0
}
catch {
    Write-Output "MTR power settings remediation failed: $($_.Exception.Message)"
    exit 1
}




$TenantId = "a76bf141-b9f9-4f32-ad2a-060b5991730f"
$ClientId = "3f313be6-36c6-4eea-9f79-a838d077c0a7"
$ClientSecret = Read-Host "Paste the Granite client secret VALUE"

$Body = @{
    client_id     = $ClientId
    client_secret = $ClientSecret
    scope         = "https://storage.azure.com/.default"
    grant_type    = "client_credentials"
}

try {
    $Token = Invoke-RestMethod `
        -Method Post `
        -Uri "https://login.microsoftonline.com/$TenantId/oauth2/v2.0/token" `
        -ContentType "application/x-www-form-urlencoded" `
        -Body $Body

    "SUCCESS"
    "Token type: $($Token.token_type)"
    "Expires in: $($Token.expires_in) seconds"
}
catch {
    $_.ErrorDetails.Message
}