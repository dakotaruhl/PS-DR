#Requires -Version 7.0
<#
.SYNOPSIS
Exports privileged Microsoft Entra groups, Entra directory-role assignments, direct
membership and ownership, and PIM for Groups assignments with retrieval status.

.DESCRIPTION
Read-only. Discovery and detail retrieval are separate stages:
1. Discover all groups, directory-role assignments, and PIM for Groups policy assignments.
2. Select groups that are role-assignable, hold an Entra directory role, or are managed by PIM.
3. Retrieve members, owners, and PIM assignment instances only for selected groups.

PIM-managed groups are discovered from role-management policy assignments, independently
of whether they currently have active or eligible assignment instances. Because Microsoft
Graph requires both scopeId and scopeType for this API, the script checks each PIM-supported
group during discovery. This can take time in large tenants, but it avoids using current
assignment instances as the discovery signal.

The script is read-only and does not include Azure subscription/resource RBAC assignments.
It requires Microsoft.Graph.Authentication and admin-consented application permissions,
typically:
- Directory.Read.All
- RoleManagement.Read.Directory
- RoleAssignmentSchedule.Read.Directory
- RoleEligibilitySchedule.Read.Directory
- PrivilegedAssignmentSchedule.Read.AzureADGroup
- PrivilegedEligibilitySchedule.Read.AzureADGroup
- RoleManagementPolicy.Read.AzureADGroup

Authentication environment variables:
- AZURE_CLIENT_ID
- AZURE_TENANT_ID (or AZURE_TENANT_DOMAIN)
- AZURE_CLIENT_CERTIFICATE_THUMBPRINT, or AZURE_CLIENT_CERTIFICATE_PATH

.EXAMPLE
./R-Graph/Export-EntraPrivilegedGroups.ps1 -OutputFolder .\output\EntraReport

.NOTES
The -ScanAllGroups switch is retained for backward compatibility. PIM policy discovery now
checks all PIM-supported groups by default, so the switch no longer changes behavior.
#>
[CmdletBinding()]
param(
    [string]$OutputFolder = (Join-Path (Get-Location) 'EntraPrivilegedAudit'),
    [ValidateRange(0, 12)]
    [int]$MaxRetryCount = 6,
    [ValidateRange(1, 300)]
    [int]$InitialRetryDelaySeconds = 2,
    [switch]$ScanAllGroups
)

$ErrorActionPreference = 'Stop'
$scriptVersion = '3.0.0'
$runStartedUtc = (Get-Date).ToUniversalTime()
$stamp = $runStartedUtc.ToString('yyyy-MM-ddTHH:mm:ssZ')

Import-Module Microsoft.Graph.Authentication -ErrorAction Stop

# Authenticate with the established certificate environment variables.
$clientId = $env:AZURE_CLIENT_ID
$requestedTenant = $env:AZURE_TENANT_ID
if (-not $requestedTenant) { $requestedTenant = $env:AZURE_TENANT_DOMAIN }
$thumbprint = $env:AZURE_CLIENT_CERTIFICATE_THUMBPRINT
$certPath = $env:AZURE_CLIENT_CERTIFICATE_PATH

if (-not $clientId -or -not $requestedTenant) {
    throw 'Set AZURE_CLIENT_ID and AZURE_TENANT_ID (or AZURE_TENANT_DOMAIN).'
}

if ($thumbprint) {
    Connect-MgGraph -ClientId $clientId -TenantId $requestedTenant -CertificateThumbprint $thumbprint -NoWelcome
} elseif ($certPath) {
    if (-not (Test-Path -LiteralPath $certPath -PathType Leaf)) {
        throw "Certificate file not found: $certPath"
    }
    $certificate = [System.Security.Cryptography.X509Certificates.X509Certificate2]::new($certPath)
    if (-not $certificate.HasPrivateKey) {
        throw 'Certificate file must contain an accessible private key.'
    }
    Connect-MgGraph -ClientId $clientId -TenantId $requestedTenant -Certificate $certificate -NoWelcome
} else {
    throw 'Set AZURE_CLIENT_CERTIFICATE_THUMBPRINT or AZURE_CLIENT_CERTIFICATE_PATH.'
}

$ctx = Get-MgContext
if (-not $ctx -or $ctx.AuthType -ne 'AppOnly') {
    throw 'Expected app-only certificate authentication.'
}
if ([string]$ctx.ClientId -ne [string]$clientId) {
    throw "Authenticated application ID '$($ctx.ClientId)' does not match AZURE_CLIENT_ID '$clientId'."
}
if ($env:AZURE_TENANT_ID -and $env:AZURE_TENANT_ID -match '^[0-9a-fA-F-]{36}$' -and
    [string]$ctx.TenantId -ne [string]$env:AZURE_TENANT_ID) {
    throw "Authenticated tenant '$($ctx.TenantId)' does not match AZURE_TENANT_ID '$($env:AZURE_TENANT_ID)'."
}

$tenantId = [string]$ctx.TenantId
New-Item -ItemType Directory -Path $OutputFolder -Force | Out-Null

if ($ScanAllGroups) {
    Write-Warning '-ScanAllGroups is deprecated. PIM policy discovery now checks all PIM-supported groups by default.'
}

$errors = [System.Collections.Generic.List[object]]::new()
$retrievalRows = [System.Collections.Generic.List[object]]::new()
$principalCache = @{}

function Save-Csv {
    param(
        [AllowNull()][object[]]$Rows,
        [Parameter(Mandatory)][string]$Name,
        [Parameter(Mandatory)][string[]]$Columns
    )

    $path = Join-Path $OutputFolder $Name
    $rowArray = @($Rows)
    if ($rowArray.Count -gt 0) {
        $rowArray | Select-Object -Property $Columns |
            Export-Csv -Path $path -NoTypeInformation -Encoding utf8
    } else {
        ($Columns -join ',') | Set-Content -Path $path -Encoding utf8
    }
}

function Add-RetrievalStatus {
    param(
        [Parameter(Mandatory)][string]$Stage,
        [Parameter(Mandatory)][string]$Area,
        [string]$GroupName = '',
        [string]$GroupId = '',
        [string]$PrincipalId = '',
        [Parameter(Mandatory)][string]$Status,
        [AllowNull()][object]$ResultCount = $null,
        [int]$PartialItemCount = 0,
        [string]$Error = ''
    )

    $retrievalRows.Add([pscustomobject]@{
        TenantId        = $tenantId
        CapturedUtc      = $stamp
        Stage            = $Stage
        Area             = $Area
        GroupName        = $GroupName
        GroupId          = $GroupId
        PrincipalId      = $PrincipalId
        Status           = $Status
        ResultCount      = $ResultCount
        PartialItemCount = $PartialItemCount
        Error             = $Error
    })
}

function Add-AuditError {
    param(
        [Parameter(Mandatory)][string]$Stage,
        [Parameter(Mandatory)][string]$Area,
        [string]$GroupName = '',
        [string]$GroupId = '',
        [string]$PrincipalId = '',
        [string]$Uri = '',
        [int]$PartialItemCount = 0,
        [Parameter(Mandatory)][string]$Error
    )

    $errors.Add([pscustomobject]@{
        TenantId        = $tenantId
        CapturedUtc      = $stamp
        Stage            = $Stage
        Area             = $Area
        GroupName        = $GroupName
        GroupId          = $GroupId
        PrincipalId      = $PrincipalId
        Uri               = $Uri
        PartialItemCount = $PartialItemCount
        Error             = $Error
    })
}

function Get-HttpStatusCode {
    param([Parameter(Mandatory)]$Exception)

    foreach ($candidate in @(
        $Exception.Response.StatusCode,
        $Exception.StatusCode,
        $Exception.Data['StatusCode']
    )) {
        if ($null -eq $candidate) { continue }
        try { return [int]$candidate }
        catch {
            try { return [int]$candidate.value__ }
            catch { }
        }
    }

    if ([string]$Exception.Message -match '(?<!\d)(408|429|500|502|503|504)(?!\d)') {
        return [int]$Matches[1]
    }
    return $null
}

function Get-RetryAfterSeconds {
    param([Parameter(Mandatory)]$Exception)

    try {
        $delta = $Exception.Response.Headers.RetryAfter.Delta
        if ($delta) { return [math]::Ceiling($delta.TotalSeconds) }
    } catch { }

    try {
        $retryDate = $Exception.Response.Headers.RetryAfter.Date
        if ($retryDate) {
            return [math]::Max(0, [math]::Ceiling(($retryDate.UtcDateTime - [DateTime]::UtcNow).TotalSeconds))
        }
    } catch { }

    try {
        $raw = @($Exception.Response.Headers.GetValues('Retry-After'))[0]
        if ($raw -match '^\d+$') { return [int]$raw }
    } catch { }

    return $null
}

function Invoke-GraphGetWithRetry {
    param([Parameter(Mandatory)][string]$Uri)

    for ($attempt = 0; $attempt -le $MaxRetryCount; $attempt++) {
        try {
            return Invoke-MgGraphRequest -Method GET -Uri $Uri -OutputType PSObject
        } catch {
            $exception = $_.Exception
            $statusCode = Get-HttpStatusCode -Exception $exception
            $transient = $statusCode -in @(408, 429, 500, 502, 503, 504) -or
                $exception -is [System.Net.Http.HttpRequestException] -or
                $exception -is [System.Threading.Tasks.TaskCanceledException]

            if (-not $transient -or $attempt -ge $MaxRetryCount) {
                throw
            }

            $retryAfter = Get-RetryAfterSeconds -Exception $exception
            $backoff = [math]::Min(300, $InitialRetryDelaySeconds * [math]::Pow(2, $attempt))
            $delaySeconds = if ($null -ne $retryAfter) {
                [math]::Max($retryAfter, $backoff)
            } else {
                $backoff
            }
            $delayMilliseconds = [int]($delaySeconds * 1000) + (Get-Random -Minimum 0 -Maximum 1000)
            Write-Warning "Transient Graph request failure (HTTP $statusCode). Retrying in $([math]::Round($delayMilliseconds / 1000, 1)) seconds. Attempt $($attempt + 1) of $MaxRetryCount."
            Start-Sleep -Milliseconds $delayMilliseconds
        }
    }
}

function Get-PagedResult {
    param(
        [Parameter(Mandatory)][string]$Uri,
        [Parameter(Mandatory)][string]$Stage,
        [Parameter(Mandatory)][string]$Area,
        [string]$GroupName = '',
        [string]$GroupId = ''
    )

    $items = [System.Collections.Generic.List[object]]::new()
    $nextUri = $Uri

    try {
        while ($nextUri) {
            $page = Invoke-GraphGetWithRetry -Uri $nextUri
            foreach ($item in @($page.value)) {
                if ($null -ne $item) { $items.Add($item) }
            }
            $nextUri = [string]$page.'@odata.nextLink'
        }

        Add-RetrievalStatus -Stage $Stage -Area $Area -GroupName $GroupName -GroupId $GroupId `
            -Status 'Succeeded' -ResultCount $items.Count
        return [pscustomobject]@{
            Succeeded       = $true
            Status          = 'Succeeded'
            Items           = $items.ToArray()
            Count           = $items.Count
            PartialItemCount = 0
            Error            = ''
        }
    } catch {
        $message = $_.Exception.Message
        Add-AuditError -Stage $Stage -Area $Area -GroupName $GroupName -GroupId $GroupId `
            -Uri $nextUri -PartialItemCount $items.Count -Error $message
        Add-RetrievalStatus -Stage $Stage -Area $Area -GroupName $GroupName -GroupId $GroupId `
            -Status 'Failed' -ResultCount $null -PartialItemCount $items.Count -Error $message
        Write-Warning "$Area failed for '$GroupName' ($GroupId): $message"
        return [pscustomobject]@{
            Succeeded        = $false
            Status           = 'Failed'
            Items            = @()
            Count            = $null
            PartialItemCount = $items.Count
            Error            = $message
        }
    }
}

function Stop-OnDiscoveryFailure {
    param(
        [Parameter(Mandatory)]$Result,
        [Parameter(Mandatory)][string]$Area
    )

    if ($Result.Succeeded) { return }

    Save-Csv -Rows @($retrievalRows) -Name 'RetrievalStatus.csv' -Columns @(
        'TenantId','CapturedUtc','Stage','Area','GroupName','GroupId','PrincipalId',
        'Status','ResultCount','PartialItemCount','Error'
    )
    Save-Csv -Rows @($errors) -Name 'Errors.csv' -Columns @(
        'TenantId','CapturedUtc','Stage','Area','GroupName','GroupId','PrincipalId',
        'Uri','PartialItemCount','Error'
    )
    Save-Csv -Rows @([pscustomobject]@{
        ScriptVersion=$scriptVersion; TenantId=$tenantId; ClientId=$clientId
        StartedUtc=$stamp; CompletedUtc=(Get-Date).ToUniversalTime().ToString('yyyy-MM-ddTHH:mm:ssZ')
        RunStatus='AbortedDiscovery'; ErrorCount=$errors.Count; FailedArea=$Area
    }) -Name 'Manifest.csv' -Columns @(
        'ScriptVersion','TenantId','ClientId','StartedUtc','CompletedUtc','RunStatus','ErrorCount','FailedArea'
    )
    Disconnect-MgGraph -ErrorAction SilentlyContinue | Out-Null
    throw "Required discovery area '$Area' failed. The audit was aborted; review Errors.csv and RetrievalStatus.csv."
}

function Get-TypeName {
    param($Object)
    $type = [string]$Object.'@odata.type'
    if ($type) { return $type -replace '^#microsoft\.graph\.', '' }
    return 'unknown'
}

function Get-Principal {
    param(
        [Parameter(Mandatory)][string]$Id,
        [string]$Stage = 'PrincipalResolution'
    )

    if ($principalCache.ContainsKey($Id)) { return $principalCache[$Id] }

    $uri = "https://graph.microsoft.com/v1.0/directoryObjects/$Id"
    try {
        $p = Invoke-GraphGetWithRetry -Uri $uri
        $obj = [pscustomobject]@{
            Id                = $Id
            DisplayName       = [string]$p.displayName
            UserPrincipalName = [string]$p.userPrincipalName
            AppId             = [string]$p.appId
            Type              = Get-TypeName -Object $p
            LookupStatus      = 'Succeeded'
        }
        Add-RetrievalStatus -Stage $Stage -Area 'PrincipalLookup' -PrincipalId $Id `
            -Status 'Succeeded' -ResultCount 1
    } catch {
        $message = $_.Exception.Message
        Add-AuditError -Stage $Stage -Area 'PrincipalLookup' -PrincipalId $Id -Uri $uri -Error $message
        Add-RetrievalStatus -Stage $Stage -Area 'PrincipalLookup' -PrincipalId $Id `
            -Status 'Failed' -ResultCount $null -Error $message
        $obj = [pscustomobject]@{
            Id=$Id; DisplayName=''; UserPrincipalName=''; AppId=''; Type='unresolved'; LookupStatus='Failed'
        }
    }

    $principalCache[$Id] = $obj
    return $obj
}

function Test-PimSupportedGroup {
    param([Parameter(Mandatory)]$Group)

    if ($Group.onPremisesSyncEnabled -eq $true) { return $false }
    if (@($Group.groupTypes) -contains 'DynamicMembership') { return $false }
    return ($Group.securityEnabled -eq $true -or @($Group.groupTypes) -contains 'Unified')
}

Write-Host 'Stage 1 of 3: Discovering groups, role definitions, and role assignments...'
$groupsResult = Get-PagedResult `
    -Uri 'https://graph.microsoft.com/v1.0/groups?$select=id,displayName,isAssignableToRole,mail,securityEnabled,groupTypes,onPremisesSyncEnabled&$top=999' `
    -Stage 'Discovery' -Area 'Groups'
Stop-OnDiscoveryFailure -Result $groupsResult -Area 'Groups'
$groups = @($groupsResult.Items)
$groupById = @{}
foreach ($g in $groups) { $groupById[[string]$g.id] = $g }

$defsResult = Get-PagedResult `
    -Uri 'https://graph.microsoft.com/v1.0/roleManagement/directory/roleDefinitions?$select=id,displayName&$top=999' `
    -Stage 'Discovery' -Area 'RoleDefinitions'
Stop-OnDiscoveryFailure -Result $defsResult -Area 'RoleDefinitions'
$defById = @{}
foreach ($d in @($defsResult.Items)) { $defById[[string]$d.id] = [string]$d.displayName }

$activeRoleResult = Get-PagedResult `
    -Uri 'https://graph.microsoft.com/v1.0/roleManagement/directory/roleAssignmentScheduleInstances?$top=999' `
    -Stage 'Discovery' -Area 'ActiveDirectoryRoleAssignments'
Stop-OnDiscoveryFailure -Result $activeRoleResult -Area 'ActiveDirectoryRoleAssignments'

$eligibleRoleResult = Get-PagedResult `
    -Uri 'https://graph.microsoft.com/v1.0/roleManagement/directory/roleEligibilityScheduleInstances?$top=999' `
    -Stage 'Discovery' -Area 'EligibleDirectoryRoleAssignments'
Stop-OnDiscoveryFailure -Result $eligibleRoleResult -Area 'EligibleDirectoryRoleAssignments'

$selected = @{}
$selectionReasons = @{}
function Add-SelectedGroup {
    param([Parameter(Mandatory)]$Group, [Parameter(Mandatory)][string]$Reason)
    $id = [string]$Group.id
    $selected[$id] = $Group
    if (-not $selectionReasons.ContainsKey($id)) {
        $selectionReasons[$id] = [System.Collections.Generic.HashSet[string]]::new([System.StringComparer]::OrdinalIgnoreCase)
    }
    [void]$selectionReasons[$id].Add($Reason)
}

foreach ($g in $groups) {
    if ($g.isAssignableToRole -eq $true) {
        Add-SelectedGroup -Group $g -Reason 'IsRoleAssignableToEntraRole'
    }
}

$groupRoleRows = [System.Collections.Generic.List[object]]::new()
$userRoleRows = [System.Collections.Generic.List[object]]::new()
$servicePrincipalRoleRows = [System.Collections.Generic.List[object]]::new()
$otherRoleRows = [System.Collections.Generic.List[object]]::new()

foreach ($source in @(
    [pscustomobject]@{ AssignmentType='Active'; Items=@($activeRoleResult.Items) },
    [pscustomobject]@{ AssignmentType='Eligible'; Items=@($eligibleRoleResult.Items) }
)) {
    foreach ($assignment in @($source.Items)) {
        $principalId = [string]$assignment.principalId
        $roleDefinitionId = [string]$assignment.roleDefinitionId
        $roleName = if ($defById.ContainsKey($roleDefinitionId)) { $defById[$roleDefinitionId] } else { '' }

        $base = @{
            TenantId            = $tenantId
            CapturedUtc          = $stamp
            AssignmentType       = $source.AssignmentType
            RoleName             = $roleName
            RoleDefinitionId     = $roleDefinitionId
            DirectoryScopeId     = [string]$assignment.directoryScopeId
            AppScopeId           = [string]$assignment.appScopeId
            StartDateTime        = [string]$assignment.startDateTime
            EndDateTime          = [string]$assignment.endDateTime
            AssignmentInstanceId = [string]$assignment.id
        }

        if ($groupById.ContainsKey($principalId)) {
            $group = $groupById[$principalId]
            Add-SelectedGroup -Group $group -Reason 'HasEntraDirectoryRoleAssignment'
            $groupRoleRows.Add([pscustomobject]($base + @{
                GroupName=[string]$group.displayName; GroupId=$principalId
            }))
            continue
        }

        $principal = Get-Principal -Id $principalId -Stage 'RoleClassification'
        $row = [pscustomobject]($base + @{
            PrincipalName       = $principal.DisplayName
            UserPrincipalName   = $principal.UserPrincipalName
            AppId               = $principal.AppId
            PrincipalId         = $principalId
            PrincipalType       = $principal.Type
            PrincipalLookupStatus = $principal.LookupStatus
        })

        switch ($principal.Type) {
            'user'             { $userRoleRows.Add($row) }
            'servicePrincipal' { $servicePrincipalRoleRows.Add($row) }
            default            { $otherRoleRows.Add($row) }
        }
    }
}

Write-Host 'Stage 2 of 3: Discovering PIM-managed groups from policy assignments...'
$pimPolicyResultByGroup = @{}
$pimPolicyRows = [System.Collections.Generic.List[object]]::new()
$pimCandidates = @($groups | Where-Object { Test-PimSupportedGroup -Group $_ } | Sort-Object displayName)
$pimIndex = 0
foreach ($g in $pimCandidates) {
    $pimIndex++
    $id = [string]$g.id
    Write-Progress -Activity 'Discovering PIM-managed groups' `
        -Status "$pimIndex / $($pimCandidates.Count): $($g.displayName)" `
        -PercentComplete (($pimIndex / [math]::Max(1, $pimCandidates.Count)) * 100)

    $filter = [uri]::EscapeDataString("scopeId eq '$id' and scopeType eq 'Group'")
    $uri = "https://graph.microsoft.com/v1.0/policies/roleManagementPolicyAssignments?`$filter=$filter&`$select=id,scopeId,scopeType,policyId,roleDefinitionId&`$top=100"
    $policyResult = Get-PagedResult -Uri $uri -Stage 'Discovery' -Area 'PimPolicyAssignments' `
        -GroupName ([string]$g.displayName) -GroupId $id
    $pimPolicyResultByGroup[$id] = $policyResult

    if ($policyResult.Succeeded -and $policyResult.Count -gt 0) {
        Add-SelectedGroup -Group $g -Reason 'PimManagedByPolicy'
        foreach ($policyAssignment in @($policyResult.Items)) {
            $pimPolicyRows.Add([pscustomobject]@{
                TenantId              = $tenantId
                CapturedUtc            = $stamp
                GroupName              = [string]$g.displayName
                GroupId                = $id
                PolicyAssignmentId     = [string]$policyAssignment.id
                PolicyId               = [string]$policyAssignment.policyId
                RoleDefinitionId       = [string]$policyAssignment.roleDefinitionId
                ScopeType              = [string]$policyAssignment.scopeType
            })
        }
    }
}
Write-Progress -Activity 'Discovering PIM-managed groups' -Completed

# Add explicit NotApplicable discovery status for group types that PIM for Groups doesn't support.
foreach ($g in @($groups | Where-Object { -not (Test-PimSupportedGroup -Group $_) })) {
    Add-RetrievalStatus -Stage 'Discovery' -Area 'PimPolicyAssignments' `
        -GroupName ([string]$g.displayName) -GroupId ([string]$g.id) `
        -Status 'NotApplicable' -ResultCount 0 `
        -Error 'PIM for Groups does not support this dynamic, synchronized, or non-security/non-Microsoft-365 group type.'
}

Write-Host "Stage 3 of 3: Retrieving members, owners, and PIM instances for $($selected.Count) selected groups..."
$memberRows = [System.Collections.Generic.List[object]]::new()
$pimAssignmentRows = [System.Collections.Generic.List[object]]::new()
$groupRows = [System.Collections.Generic.List[object]]::new()

$selectedGroups = @($selected.Values | Sort-Object displayName)
$index = 0
foreach ($g in $selectedGroups) {
    $index++
    $id = [string]$g.id
    $groupName = [string]$g.displayName
    Write-Progress -Activity 'Retrieving privileged group details' `
        -Status "$index / $($selectedGroups.Count): $groupName" `
        -PercentComplete (($index / [math]::Max(1, $selectedGroups.Count)) * 100)

    $membersResult = Get-PagedResult `
        -Uri "https://graph.microsoft.com/v1.0/groups/$id/members?`$select=id,displayName,userPrincipalName&`$top=999" `
        -Stage 'Detail' -Area 'GroupMembers' -GroupName $groupName -GroupId $id
    $ownersResult = Get-PagedResult `
        -Uri "https://graph.microsoft.com/v1.0/groups/$id/owners?`$select=id,displayName,userPrincipalName&`$top=999" `
        -Stage 'Detail' -Area 'GroupOwners' -GroupName $groupName -GroupId $id

    foreach ($relationship in @(
        [pscustomobject]@{ Name='Member'; Result=$membersResult },
        [pscustomobject]@{ Name='Owner'; Result=$ownersResult }
    )) {
        if (-not $relationship.Result.Succeeded) { continue }
        foreach ($principal in @($relationship.Result.Items)) {
            $memberRows.Add([pscustomobject]@{
                TenantId          = $tenantId
                CapturedUtc        = $stamp
                GroupName          = $groupName
                GroupId            = $id
                Relationship       = $relationship.Name
                PrincipalName      = [string]$principal.displayName
                UserPrincipalName  = [string]$principal.userPrincipalName
                PrincipalId        = [string]$principal.id
                PrincipalType      = Get-TypeName -Object $principal
            })
        }
    }

    $policyResult = if ($pimPolicyResultByGroup.ContainsKey($id)) {
        $pimPolicyResultByGroup[$id]
    } else {
        [pscustomobject]@{ Succeeded=$true; Status='NotApplicable'; Count=0; Items=@(); Error='' }
    }

    $pimResults = @{}
    if ($policyResult.Succeeded -and $policyResult.Count -gt 0) {
        foreach ($kind in @('Active','Eligible')) {
            $segment = if ($kind -eq 'Active') { 'assignmentScheduleInstances' } else { 'eligibilityScheduleInstances' }
            $filter = [uri]::EscapeDataString("groupId eq '$id'")
            $uri = "https://graph.microsoft.com/v1.0/identityGovernance/privilegedAccess/group/$segment?`$filter=$filter&`$top=999"
            $result = Get-PagedResult -Uri $uri -Stage 'Detail' -Area "Pim$kind" `
                -GroupName $groupName -GroupId $id
            $pimResults[$kind] = $result

            if (-not $result.Succeeded) { continue }
            foreach ($record in @($result.Items)) {
                $principal = Get-Principal -Id ([string]$record.principalId) -Stage 'PimPrincipalResolution'
                $pimAssignmentRows.Add([pscustomobject]@{
                    TenantId              = $tenantId
                    CapturedUtc            = $stamp
                    GroupName              = $groupName
                    GroupId                = $id
                    AssignmentType         = $kind
                    AccessId               = [string]$record.accessId
                    PrincipalName          = $principal.DisplayName
                    UserPrincipalName      = $principal.UserPrincipalName
                    AppId                  = $principal.AppId
                    PrincipalType          = $principal.Type
                    PrincipalId            = [string]$record.principalId
                    PrincipalLookupStatus  = $principal.LookupStatus
                    StartDateTime          = [string]$record.startDateTime
                    EndDateTime            = [string]$record.endDateTime
                    AssignmentInstanceId   = [string]$record.id
                })
            }
        }
    } else {
        $pimStatus = if ($policyResult.Succeeded) { 'NotApplicable' } else { 'SkippedDueToDiscoveryFailure' }
        $pimCount = if ($policyResult.Succeeded) { 0 } else { $null }
        $pimError = if ($policyResult.Succeeded) { '' } else { $policyResult.Error }
        foreach ($kind in @('Active','Eligible')) {
            $pimResults[$kind] = [pscustomobject]@{
                Succeeded = $policyResult.Succeeded
                Status    = $pimStatus
                Count     = $pimCount
                Items     = @()
                Error     = $pimError
            }
            Add-RetrievalStatus -Stage 'Detail' -Area "Pim$kind" -GroupName $groupName -GroupId $id `
                -Status $pimStatus -ResultCount $pimCount -Error $pimError
        }
    }
    $pimTotal = if ($pimResults['Active'].Succeeded -and $pimResults['Eligible'].Succeeded) {
        [int]$pimResults['Active'].Count + [int]$pimResults['Eligible'].Count
    } else { $null }

    $groupRows.Add([pscustomobject]@{
        TenantId                        = $tenantId
        CapturedUtc                      = $stamp
        GroupName                        = $groupName
        GroupId                          = $id
        Mail                             = [string]$g.mail
        IsAssignableToRole               = [bool]$g.isAssignableToRole
        SelectionReasons                 = (@($selectionReasons[$id]) | Sort-Object) -join ';'
        PimManagedByPolicy               = if ($policyResult.Succeeded) { $policyResult.Count -gt 0 } else { $null }
        PimPolicyDiscoveryStatus         = $policyResult.Status
        PimPolicyAssignmentCount         = if ($policyResult.Succeeded) { $policyResult.Count } else { $null }
        DirectMemberRetrievalStatus      = $membersResult.Status
        DirectMemberCount                = if ($membersResult.Succeeded) { $membersResult.Count } else { $null }
        DirectOwnerRetrievalStatus       = $ownersResult.Status
        DirectOwnerCount                 = if ($ownersResult.Succeeded) { $ownersResult.Count } else { $null }
        PimActiveRetrievalStatus         = $pimResults['Active'].Status
        PimActiveAssignmentCount         = if ($pimResults['Active'].Succeeded) { $pimResults['Active'].Count } else { $null }
        PimEligibleRetrievalStatus       = $pimResults['Eligible'].Status
        PimEligibleAssignmentCount       = if ($pimResults['Eligible'].Succeeded) { $pimResults['Eligible'].Count } else { $null }
        PimTotalAssignmentInstanceCount  = $pimTotal
    })
}
Write-Progress -Activity 'Retrieving privileged group details' -Completed

$roleCommonColumns = @(
    'TenantId','CapturedUtc','AssignmentType','RoleName','RoleDefinitionId','DirectoryScopeId',
    'AppScopeId','StartDateTime','EndDateTime','AssignmentInstanceId'
)
$principalRoleColumns = $roleCommonColumns + @(
    'PrincipalName','UserPrincipalName','AppId','PrincipalId','PrincipalType','PrincipalLookupStatus'
)

Save-Csv -Rows @($groupRows) -Name 'Groups.csv' -Columns @(
    'TenantId','CapturedUtc','GroupName','GroupId','Mail','IsAssignableToRole','SelectionReasons',
    'PimManagedByPolicy','PimPolicyDiscoveryStatus','PimPolicyAssignmentCount',
    'DirectMemberRetrievalStatus','DirectMemberCount','DirectOwnerRetrievalStatus','DirectOwnerCount',
    'PimActiveRetrievalStatus','PimActiveAssignmentCount','PimEligibleRetrievalStatus',
    'PimEligibleAssignmentCount','PimTotalAssignmentInstanceCount'
)
Save-Csv -Rows @($groupRoleRows) -Name 'EntraGroupRoleAssignments.csv' -Columns ($roleCommonColumns + @('GroupName','GroupId'))
Save-Csv -Rows @($userRoleRows) -Name 'DirectUserRoleAssignments.csv' -Columns $principalRoleColumns
Save-Csv -Rows @($servicePrincipalRoleRows) -Name 'DirectServicePrincipalRoleAssignments.csv' -Columns $principalRoleColumns
Save-Csv -Rows @($otherRoleRows) -Name 'OtherDirectoryRoleAssignments.csv' -Columns $principalRoleColumns
Save-Csv -Rows @($memberRows) -Name 'DirectMembersAndOwners.csv' -Columns @(
    'TenantId','CapturedUtc','GroupName','GroupId','Relationship','PrincipalName',
    'UserPrincipalName','PrincipalId','PrincipalType'
)
Save-Csv -Rows @($pimAssignmentRows) -Name 'PimGroupAssignments.csv' -Columns @(
    'TenantId','CapturedUtc','GroupName','GroupId','AssignmentType','AccessId','PrincipalName',
    'UserPrincipalName','AppId','PrincipalType','PrincipalId','PrincipalLookupStatus',
    'StartDateTime','EndDateTime','AssignmentInstanceId'
)
Save-Csv -Rows @($pimPolicyRows) -Name 'PimGroupPolicyAssignments.csv' -Columns @(
    'TenantId','CapturedUtc','GroupName','GroupId','PolicyAssignmentId','PolicyId',
    'RoleDefinitionId','ScopeType'
)
Save-Csv -Rows @($retrievalRows) -Name 'RetrievalStatus.csv' -Columns @(
    'TenantId','CapturedUtc','Stage','Area','GroupName','GroupId','PrincipalId',
    'Status','ResultCount','PartialItemCount','Error'
)
Save-Csv -Rows @($errors) -Name 'Errors.csv' -Columns @(
    'TenantId','CapturedUtc','Stage','Area','GroupName','GroupId','PrincipalId',
    'Uri','PartialItemCount','Error'
)

$completedUtc = (Get-Date).ToUniversalTime()
$runStatus = if ($errors.Count -eq 0) { 'Complete' } else { 'Incomplete' }
$exitCode = if ($errors.Count -eq 0) { 0 } else { 2 }
$manifest = [pscustomobject]@{
    ScriptVersion                    = $scriptVersion
    TenantId                        = $tenantId
    ClientId                        = $clientId
    StartedUtc                      = $stamp
    CompletedUtc                    = $completedUtc.ToString('yyyy-MM-ddTHH:mm:ssZ')
    DurationSeconds                 = [math]::Round(($completedUtc - $runStartedUtc).TotalSeconds, 2)
    RunStatus                       = $runStatus
    ExitCode                        = $exitCode
    DiscoveredGroupCount            = $groups.Count
    PimPolicyCandidateCount         = $pimCandidates.Count
    SelectedPrivilegedGroupCount    = $groupRows.Count
    GroupRoleAssignmentCount        = $groupRoleRows.Count
    DirectUserRoleAssignmentCount   = $userRoleRows.Count
    DirectServicePrincipalRoleCount = $servicePrincipalRoleRows.Count
    OtherRoleAssignmentCount        = $otherRoleRows.Count
    DirectRelationshipCount         = $memberRows.Count
    PimGroupAssignmentCount         = $pimAssignmentRows.Count
    PimPolicyAssignmentCount        = $pimPolicyRows.Count
    ErrorCount                      = $errors.Count
}
Save-Csv -Rows @($manifest) -Name 'Manifest.csv' -Columns @(
    'ScriptVersion','TenantId','ClientId','StartedUtc','CompletedUtc','DurationSeconds',
    'RunStatus','ExitCode','DiscoveredGroupCount','PimPolicyCandidateCount',
    'SelectedPrivilegedGroupCount','GroupRoleAssignmentCount','DirectUserRoleAssignmentCount',
    'DirectServicePrincipalRoleCount','OtherRoleAssignmentCount','DirectRelationshipCount',
    'PimGroupAssignmentCount','PimPolicyAssignmentCount','ErrorCount'
)

Write-Host "Tenant: $tenantId | Captured UTC: $stamp"
Write-Host "Run status: $runStatus | Selected groups: $($groupRows.Count) | Errors: $($errors.Count)"
Write-Host "Output folder: $OutputFolder"
Disconnect-MgGraph -ErrorAction SilentlyContinue | Out-Null

if ($exitCode -ne 0) {
    Write-Warning 'The audit completed with retrieval failures. Counts are blank where retrieval failed. Review RetrievalStatus.csv and Errors.csv.'
    exit $exitCode
}
