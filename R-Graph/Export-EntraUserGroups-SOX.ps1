#requires -Version 7.0
<#
.SYNOPSIS
    Read-only export of every Entra user and their direct group memberships.

.DESCRIPTION
    Produces one CSV and one PowerShell transcript. Users with no direct groups
    receive one row with empty group fields. Includes guest users, excludes disabled users.
    A failed Graph query aborts the export rather than presenting partial data.
    Direct memberships only: nested/inherited memberships are not expanded.

.REQUIREMENTS
    Microsoft.Graph.Authentication and Microsoft.Graph.Users modules.
    App-only Microsoft Graph application permission Directory.Read.All,
    granted admin consent. Certificate must be available to the current user.
    Environment variables AZURE_CLIENT_ID, AZURE_TENANT_ID and
    AZURE_CLIENT_CERTIFICATE_THUMBPRINT.

.EXAMPLE
    .\R-Graph\Export-EntraUserGroups-SOX.ps1 -OutputDirectory .\output\SOXEvidence
#>

[CmdletBinding()]
param(
    [Parameter()]
    [ValidateNotNullOrEmpty()]
    [string]$OutputDirectory = '.\output\SOXEvidence'
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

$runStartUtc = (Get-Date).ToUniversalTime()
$stamp = $runStartUtc.ToString('yyyyMMddTHHmmssfffffffZ')
$null = New-Item -ItemType Directory -Path $OutputDirectory -Force
$folder = (Resolve-Path -LiteralPath $OutputDirectory).Path
$excelPath = Join-Path $folder "EntraUserGroups_$stamp.xlsx"
$logPath = Join-Path $folder "EntraUserGroups_$stamp.log"
$transcriptStarted = $false

function Test-GraphPrerequisites {
    [CmdletBinding()]
    param()

    $requiredVariables = @(
        'AZURE_CLIENT_ID'
        'AZURE_TENANT_ID'
        'AZURE_CLIENT_CERTIFICATE_THUMBPRINT'
    )

    foreach ($name in $requiredVariables) {
        if ([string]::IsNullOrWhiteSpace(
            [Environment]::GetEnvironmentVariable($name)
        )) {
            throw "Missing environment variable: $name"
        }
    }
}

function Import-GraphModules {
    [CmdletBinding()]
    param()

    $requiredModules = @(
        'Microsoft.Graph.Authentication'
        'Microsoft.Graph.Users'
        'ImportExcel'
    )

    foreach ($moduleName in $requiredModules) {

        if (-not (Get-Module -ListAvailable -Name $moduleName)) {
            throw "Missing module $moduleName. Install with: Install-Module $moduleName -Scope CurrentUser"
        }

        Import-Module $moduleName -ErrorAction Stop
    }
}

function Connect-GraphCertificate {
    [CmdletBinding()]
    param()

    Connect-MgGraph `
        -ClientId $env:AZURE_CLIENT_ID `
        -TenantId $env:AZURE_TENANT_ID `
        -CertificateThumbprint $env:AZURE_CLIENT_CERTIFICATE_THUMBPRINT `
        -ContextScope Process `
        -NoWelcome `
        -ErrorAction Stop

    $context = Get-MgContext

    if (
        $null -eq $context -or
        $context.AuthType -ne 'AppOnly' -or
        $context.TenantId -ne $env:AZURE_TENANT_ID -or
        $context.ClientId -ne $env:AZURE_CLIENT_ID
    ) {
        throw 'Graph authentication context does not match the expected application or tenant.'
    }

    Write-Host "Connected to Microsoft Graph"
    Write-Host "Tenant ID: $($context.TenantId)"
    Write-Host "App ID: $($context.ClientId)"

    return $context
}

# Begin main execution block
try {
    Start-Transcript -LiteralPath $logPath -ErrorAction Stop | Out-Null
    $transcriptStarted = $true
    Write-Host "Started UTC: $($runStartUtc.ToString('o'))"
    Write-Host "Tenant ID: $env:AZURE_TENANT_ID"
    Write-Host 'Scope: all enabled Entra user objects, direct group memberships only.'

    # Validate authentication prerequisites
    Test-GraphPrerequisites

    # Import required Microsoft Graph modules
    Import-GraphModules

    # Authenticate to Microsoft Graph
    $context = Connect-GraphCertificate

    $users = @(Get-MgUser -All `
        -Filter "accountEnabled eq true" `
        -Property @(
            'id', 'displayName', 'userPrincipalName', 'accountEnabled', 'userType'
        ) -ErrorAction Stop)

    if ($users.Count -eq 0) { throw 'No users returned. Export aborted.' }
    if (@($users | Where-Object { [string]::IsNullOrWhiteSpace($_.Id) }).Count -gt 0) {
        throw 'A returned user has no object ID.'
    }

    $uniqueUsers = @($users | Select-Object -ExpandProperty Id -Unique)
    if ($uniqueUsers.Count -ne $users.Count) { throw 'Duplicate user IDs returned.' }

    Write-Host "Users retrieved: $($users.Count)"

    $rows = [System.Collections.Generic.List[object]]::new()
    $index = 0
    foreach ($user in ($users | Sort-Object UserPrincipalName, Id)) {
        $index++
        Write-Progress -Activity 'Retrieving direct group memberships' `
            -Status "$index of $($users.Count) users" `
            -PercentComplete ([int](100 * $index / $users.Count))

        # The typed cast excludes directory roles and administrative units.
        $groups = @(Get-MgUserMemberOfAsGroup -UserId $user.Id -All `
            -Property @('id', 'displayName') -ErrorAction Stop)

        if (@($groups | Where-Object { [string]::IsNullOrWhiteSpace($_.Id) }).Count -gt 0) {
            throw "A group for user $($user.Id) has no object ID."
        }
        if (@($groups | Select-Object -ExpandProperty Id -Unique).Count -ne $groups.Count) {
            throw "Duplicate group IDs returned for user $($user.Id)."
        }
        if ($groups.Count -eq 0) { $groups = @($null) }

        foreach ($group in $groups) {
            $rows.Add([pscustomobject][ordered]@{
                TenantId          = $context.TenantId
                ExtractedUTC      = $runStartUtc.ToString('o')
                UserDisplayName   = $user.DisplayName
                UserPrincipalName = $user.UserPrincipalName
                UserObjectId      = $user.Id
                AccountEnabled    = $user.AccountEnabled
                UserType          = $user.UserType
                GroupDisplayName  = if ($null -ne $group) { $group.DisplayName } else { '' }
                GroupObjectId     = if ($null -ne $group) { $group.Id } else { '' }
            })
        }
    }
    Write-Progress -Activity 'Retrieving direct group memberships' -Completed

    $representedUsers = @($rows | Select-Object -ExpandProperty UserObjectId -Unique)
    if ($representedUsers.Count -ne $users.Count) {
        throw 'Completeness check failed: output does not represent every retrieved user.'
    }

    # Export only after all users have been queried successfully.
    # Export to formatted Excel table
    $rows | Export-Excel `
        -Path $excelPath `
        -WorksheetName 'User Group Memberships' `
        -TableName 'EntraUserGroups' `
        -TableStyle Medium2 `
        -AutoSize `
        -FreezeTopRow `
        -BoldTopRow `
        -ErrorAction Stop

    # Validate exported data
    $exportedRows = @(
        Import-Excel -Path $excelPath -ErrorAction Stop
    )

    if ($exportedRows.Count -ne $rows.Count) {
        throw 'Excel validation failed: exported row count differs.'
    }

    $uniqueExportedUsers = @(
        $exportedRows |
            Select-Object -ExpandProperty UserObjectId -Unique
    )

    if ($uniqueExportedUsers.Count -ne $users.Count) {
        throw 'Excel validation failed: unique user count differs.'
    }

    $hash = (Get-FileHash -LiteralPath $excelPath -Algorithm SHA256 -ErrorAction Stop).Hash

    Write-Host 'Status: SUCCESS'
    Write-Host "Users: $($users.Count)"
    Write-Host "Direct user-group assignments: $(@($rows | Where-Object { $_.GroupObjectId }).Count)"
    Write-Host "Users with no direct groups: $(@($rows | Where-Object { -not $_.GroupObjectId }).Count)"
    Write-Host "Excel rows: $($rows.Count)"
    Write-Host "Excel: $excelPath"
    Write-Host "SHA256: $hash"
    Write-Host "Completed UTC: $((Get-Date).ToUniversalTime().ToString('o'))"
}
catch {
    Write-Warning "Status: FAILED. $($_.Exception.Message)"
    if (Test-Path -LiteralPath $csvPath) {
        Remove-Item -LiteralPath $csvPath -Force -ErrorAction SilentlyContinue
    }
    throw
}
finally {
    if ($null -ne (Get-MgContext)) {
        try {
            Disconnect-MgGraph -ErrorAction Stop | Out-Null
        }
        catch {
            Write-Warning "Graph disconnect failed: $($_.Exception.Message)"
        }
    }
    if ($transcriptStarted) {
        try { Stop-Transcript -ErrorAction Stop | Out-Null }
        catch { Write-Warning "Transcript stop failed: $($_.Exception.Message)" }
    }
}
