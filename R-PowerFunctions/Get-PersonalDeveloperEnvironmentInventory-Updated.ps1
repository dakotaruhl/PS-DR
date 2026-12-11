#requires -Version 5.1
<#
.SYNOPSIS
Creates a read-only inventory of personal Power Platform developer environments.

.DESCRIPTION
Discovers Power Platform environments whose SKU/type identifies them as Developer,
resolves the recorded creator/owner when present, inventories canvas/model-driven apps,
cloud flows, Dataverse solutions, and Dataverse custom tables, and writes CSV reports.

The script performs no tenant mutations. It calls Power Platform administrative GET
cmdlets and Dataverse Web API GET requests only. The only writes are CSV/log files in
OutputDirectory.

An environment is never flagged IsEmpty=True until all resource categories are covered. Previously, it was flagged only when inventories completed
successfully and it has:
  * zero apps;
  * zero cloud flows;
  * zero user-created unmanaged solutions (excluding the built-in Default/Active
    solution containers); and
  * zero unmanaged custom Dataverse tables.

If Dataverse exists but cannot be read, a zero-resource environment is marked
IsEmpty=Unknown rather than being reported as empty.

.PARAMETER AuthenticationMode
Interactive, or ServicePrincipalCertificate. Certificate mode is used only if the
installed Add-PowerAppsAccount command supports CertificateThumbprint.

.PARAMETER TenantId
Microsoft Entra tenant ID. It can also be supplied through PP_TENANT_ID or
AZURE_TENANT_ID.

.PARAMETER ApplicationId
Application (client) ID for certificate authentication. It can also be supplied through
PP_APPLICATION_ID, PP_CLIENT_ID, or AZURE_CLIENT_ID.

.PARAMETER CertificateThumbprint
Certificate thumbprint in the current user or local machine certificate store. It can
also be supplied through PP_CERTIFICATE_THUMBPRINT or AZURE_CLIENT_CERTIFICATE_THUMBPRINT.

.PARAMETER ResolveOwnersWithGraph
Optionally resolve environment owner IDs using the separate AZURE_CLIENT_ID Graph app.
Requires Graph User.Read.All application permission.
.PARAMETER OutputDirectory
Local directory for the CSV output. Defaults to a timestamped directory under the
current directory.

.PARAMETER ExcludeEnvironment
Optional environment IDs or display names to exclude. Matching is case-insensitive.

.PARAMETER IncludeManagedSolutions
Include Microsoft/third-party managed solutions in the solution detail CSV. Managed
solutions never make an environment non-empty for this report.

.PARAMETER IncludeStandardTables
Include standard Dataverse tables in the table detail CSV. Standard tables never make
an environment non-empty for this report.

.PARAMETER CountDataverseRows
Request an exact OData row count for each listed Dataverse table. This is read-only but
can be slow and may be unsupported for virtual or restricted tables. Row counts do not
change the empty-environment decision; the presence of an unmanaged custom table does.

.EXAMPLE
./R-PowerFunctions/Get-PersonalDeveloperEnvironmentInventory.ps1 -AuthenticationMode Interactive

.EXAMPLE
./R-PowerFunctions/Get-PersonalDeveloperEnvironmentInventory.ps1 `
  -AuthenticationMode ServicePrincipalCertificate `
  -TenantId $env:AZURE_TENANT_ID `
  -ApplicationId $env:AZURE_CLIENT_ID `
  -CertificateThumbprint $env:AZURE_CLIENT_CERTIFICATE_THUMBPRINT

.EXAMPLE
./R-PowerFunctions/Get-PersonalDeveloperEnvironmentInventory.ps1 `
  -AuthenticationMode Interactive `
  -ExcludeEnvironment 'Approved Developer','00000000-0000-0000-0000-000000000000'

.NOTES
Required PowerShell modules:
  Microsoft.PowerApps.Administration.PowerShell
  Microsoft.PowerApps.PowerShell
  Az.Accounts (only for Dataverse solution/table inventory)
  Microsoft.Graph.Authentication (optional, for -ResolveOwnersWithGraph)

The signed-in identity must have Power Platform administrative read access. Dataverse
solution/table inventory additionally requires read access to each environment's
Dataverse organization. The script never grants itself access. If that access is absent,
the summary records the Dataverse status and IsEmpty remains Unknown when appropriate.

For service-principal use, the application must already be authorized for Power Platform
administration and already exist as an application user with suitable read privileges in
each Dataverse environment. This script does not register the application, add users,
assign roles, or change permissions.
#>

[CmdletBinding()]
param(
    [ValidateSet('Interactive', 'ServicePrincipalCertificate')]
    [string]$AuthenticationMode = 'Interactive',

    [string]$TenantId = $(
        if ($env:PP_TENANT_ID) { $env:PP_TENANT_ID }
        elseif ($env:AZURE_TENANT_ID) { $env:AZURE_TENANT_ID }
        else { '' }
    ),

    [string]$ApplicationId = $(
        if ($env:PP_APPLICATION_ID) { $env:PP_APPLICATION_ID }
        elseif ($env:PP_CLIENT_ID) { $env:PP_CLIENT_ID }
        elseif ($env:POWERPLATFORM_CLIENT_ID) { $env:POWERPLATFORM_CLIENT_ID }
        else { '' }
    ),

    [string]$CertificateThumbprint = $(
        if ($env:PP_CERTIFICATE_THUMBPRINT) { $env:PP_CERTIFICATE_THUMBPRINT }
        elseif ($env:POWERPLATFORM_CERTIFICATE_THUMBPRINT) { $env:POWERPLATFORM_CERTIFICATE_THUMBPRINT }
        else { '' }
    ),

    # Separate credentials for directory lookups and Dataverse API access.
    [string]$GraphClientId = $env:AZURE_CLIENT_ID,
    [string]$GraphCertificateThumbprint = $env:AZURE_CLIENT_CERTIFICATE_THUMBPRINT,
    [string]$DataverseClientId = $(if ($env:DATAVERSE_CLIENT_ID) { $env:DATAVERSE_CLIENT_ID } else { $env:AZURE_CLIENT_ID }),
    [string]$DataverseCertificateThumbprint = $(if ($env:DATAVERSE_CERTIFICATE_THUMBPRINT) { $env:DATAVERSE_CERTIFICATE_THUMBPRINT } else { $env:AZURE_CLIENT_CERTIFICATE_THUMBPRINT }),
    [switch]$ResolveOwnersWithGraph,
    [ValidateSet('prod', 'preview', 'tip1', 'tip2', 'usgov', 'usgovhigh', 'dod', 'china')]
    [string]$Endpoint = 'prod',

    [string]$OutputDirectory = $(
        Join-Path -Path (Get-Location) -ChildPath (
            'PowerPlatform-DeveloperInventory-{0}' -f (Get-Date -Format 'yyyyMMdd-HHmmss')
        )
    ),

    [string[]]$ExcludeEnvironment = @(),

    [switch]$IncludeManagedSolutions,

    [switch]$IncludeStandardTables,

    [switch]$CountDataverseRows
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'
$ProgressPreference = 'SilentlyContinue'

$script:AzConnected = $false
$script:GraphConnected = $false
$script:DataverseTokenCache = @{}

function Get-FirstPropertyValue {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)]
        [AllowNull()]
        [object]$InputObject,

        [Parameter(Mandatory)]
        [string[]]$Path
    )

    foreach ($candidatePath in $Path) {
        $current = $InputObject
        $found = $true

        foreach ($segment in ($candidatePath -split '\.')) {
            if ($null -eq $current) {
                $found = $false
                break
            }

            if ($current -is [System.Collections.IDictionary]) {
                $key = @($current.Keys | Where-Object {
                    [string]$_ -ieq $segment
                } | Select-Object -First 1)

                if ($key.Count -eq 0) {
                    $found = $false
                    break
                }

                $current = $current[$key[0]]
            }
            else {
                $property = @($current.PSObject.Properties | Where-Object {
                    $_.Name -ieq $segment
                } | Select-Object -First 1)

                if ($property.Count -eq 0) {
                    $found = $false
                    break
                }

                $current = $property[0].Value
            }
        }

        if ($found -and $null -ne $current) {
            if ($current -is [string]) {
                if (-not [string]::IsNullOrWhiteSpace($current)) {
                    return $current
                }
            }
            else {
                return $current
            }
        }
    }

    return $null
}

function ConvertTo-PlainToken {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)]
        [object]$Token
    )

    if ($Token -is [System.Security.SecureString]) {
        return [System.Net.NetworkCredential]::new('', $Token).Password
    }

    return [string]$Token
}

function Invoke-ReadOnlyOperation {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)]
        [scriptblock]$Operation,

        [Parameter(Mandatory)]
        [string]$Name,

        [ValidateRange(1, 5)]
        [int]$MaximumAttempts = 3
    )

    for ($attempt = 1; $attempt -le $MaximumAttempts; $attempt++) {
        try {
            return & $Operation
        }
        catch {
            $message = $_.Exception.Message
            $isTransient = $message -match '(?i)(429|throttl|temporar|timeout|timed out|502|503|504|connection.*closed|connection.*reset)'

            if (-not $isTransient -or $attempt -eq $MaximumAttempts) {
                throw "Read-only operation '$Name' failed: $message"
            }

            Start-Sleep -Seconds ([math]::Pow(2, $attempt - 1))
        }
    }
}

function Export-InventoryCsv {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)]
        [string]$Path,

        [Parameter(Mandatory)]
        [AllowEmptyCollection()]
        [object[]]$Rows,

        [Parameter(Mandatory)]
        [string[]]$Columns
    )

    if ($Rows.Count -gt 0) {
        $Rows |
            Select-Object -Property $Columns |
            Export-Csv -LiteralPath $Path -NoTypeInformation -Encoding utf8
    }
    else {
        $header = ($Columns | ForEach-Object {
            '"{0}"' -f ($_.Replace('"', '""'))
        }) -join ','
        Set-Content -LiteralPath $Path -Value $header -Encoding utf8
    }
}

function Add-ErrorRecordRow {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)]
        [AllowEmptyCollection()]
        [System.Collections.Generic.List[object]]$Collection,

        [string]$EnvironmentId,
        [string]$EnvironmentDisplayName,

        [Parameter(Mandatory)]
        [string]$Area,

        [Parameter(Mandatory)]
        [string]$Message
    )

    $Collection.Add([pscustomobject]@{
        EnvironmentId          = $EnvironmentId
        EnvironmentDisplayName = $EnvironmentDisplayName
        Area                   = $Area
        Message                = $Message
        CapturedUtc            = (Get-Date).ToUniversalTime().ToString('o')
    })
}

function Connect-PowerPlatformReadOnly {
    [CmdletBinding()]
    param()

    Import-Module Microsoft.PowerApps.Administration.PowerShell -ErrorAction Stop
    Import-Module Microsoft.PowerApps.PowerShell -ErrorAction Stop

    $addAccount = Get-Command Add-PowerAppsAccount -ErrorAction Stop

    if ($AuthenticationMode -eq 'Interactive') {
        Add-PowerAppsAccount -Endpoint $Endpoint | Out-Null
        return
    }

    foreach ($requiredValue in @(
        @{ Name = 'TenantId'; Value = $TenantId },
        @{ Name = 'ApplicationId'; Value = $ApplicationId },
        @{ Name = 'CertificateThumbprint'; Value = $CertificateThumbprint }
    )) {
        if ([string]::IsNullOrWhiteSpace([string]$requiredValue.Value)) {
            throw "$($requiredValue.Name) is required for ServicePrincipalCertificate authentication."
        }
    }

    if (-not $addAccount.Parameters.ContainsKey('CertificateThumbprint')) {
        throw @"
The installed Add-PowerAppsAccount command does not support CertificateThumbprint.
Install a module version that exposes certificate authentication, or run with
-AuthenticationMode Interactive. No tenant changes were made.
"@
    }

    $connectParameters = @{
        Endpoint              = $Endpoint
        TenantID              = $TenantId
        ApplicationId         = $ApplicationId
        CertificateThumbprint = $CertificateThumbprint
    }
    Add-PowerAppsAccount @connectParameters | Out-Null
}

function Connect-DataverseTokenProvider {
    [CmdletBinding()]
    param()

    if ($script:AzConnected) {
        return
    }

    Import-Module Az.Accounts -ErrorAction Stop

    if ($AuthenticationMode -eq 'ServicePrincipalCertificate' -and
        ([string]::IsNullOrWhiteSpace($DataverseClientId) -or [string]::IsNullOrWhiteSpace($DataverseCertificateThumbprint))) {
        throw 'Dataverse requires DATAVERSE_CLIENT_ID/DATAVERSE_CERTIFICATE_THUMBPRINT or AZURE_CLIENT_ID/AZURE_CLIENT_CERTIFICATE_THUMBPRINT.'
    }
    if ($AuthenticationMode -eq 'ServicePrincipalCertificate') {
        Connect-AzAccount `
            -ServicePrincipal `
            -Tenant $TenantId `
            -ApplicationId $DataverseClientId `
            -CertificateThumbprint $DataverseCertificateThumbprint `
            -Scope Process -SkipContextPopulation | Out-Null
    }
    else {
        $parameters = @{ Scope = 'Process' }
        if (-not [string]::IsNullOrWhiteSpace($TenantId)) {
            $parameters.Tenant = $TenantId
        }
        Connect-AzAccount @parameters | Out-Null
    }

    $script:AzConnected = $true
}

function Connect-GraphReadOnly {
    [CmdletBinding()]
    param()
    if (-not $ResolveOwnersWithGraph) { return }
    if ([string]::IsNullOrWhiteSpace($TenantId) -or
        [string]::IsNullOrWhiteSpace($GraphClientId) -or
        [string]::IsNullOrWhiteSpace($GraphCertificateThumbprint)) {
        throw 'Graph owner resolution requires AZURE_TENANT_ID, AZURE_CLIENT_ID and AZURE_CLIENT_CERTIFICATE_THUMBPRINT.'
    }
    Import-Module Microsoft.Graph.Authentication -ErrorAction Stop
    Connect-MgGraph -TenantId $TenantId -ClientId $GraphClientId `
        -CertificateThumbprint $GraphCertificateThumbprint -NoWelcome -ContextScope Process -ErrorAction Stop | Out-Null
    $script:GraphConnected = $true
}
function Resolve-GraphOwner {
    [CmdletBinding()]
    param([string]$OwnerId)
    if (-not $script:GraphConnected -or $OwnerId -notmatch '^[0-9a-fA-F]{8}(-[0-9a-fA-F]{4}){3}-[0-9a-fA-F]{12}$') { return $null }
    # Read-only Graph request; permissions must include User.Read.All application permission.
    try {
        $user = Invoke-MgGraphRequest -Method GET -Uri ("https://graph.microsoft.com/v1.0/users/{0}?`$select=id,displayName,userPrincipalName,mail" -f $OwnerId) -ErrorAction Stop
        return [pscustomobject]@{ Id = $user.id; DisplayName = $user.displayName; Email = $(if ($user.mail) { $user.mail } else { $user.userPrincipalName }) }
    }
    catch {
        Write-Warning ("Graph could not resolve owner {0}: {1}" -f $OwnerId, $_.Exception.Message)
        return $null
    }
}
function Get-DataverseAccessToken {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)]
        [uri]$EnvironmentUrl
    )

    Connect-DataverseTokenProvider

    $resourceUrl = '{0}://{1}/' -f $EnvironmentUrl.Scheme, $EnvironmentUrl.Host
    $cacheKey = $resourceUrl.ToLowerInvariant()

    if ($script:DataverseTokenCache.ContainsKey($cacheKey)) {
        $cached = $script:DataverseTokenCache[$cacheKey]
        if ($cached.ExpiresOn -gt (Get-Date).AddMinutes(5)) {
            return $cached.Token
        }
    }

    $tokenResponse = Get-AzAccessToken -ResourceUrl $resourceUrl
    $plainToken = ConvertTo-PlainToken -Token $tokenResponse.Token
    $expiresOn = if ($tokenResponse.ExpiresOn) {
        [datetimeoffset]$tokenResponse.ExpiresOn
    }
    else {
        (Get-Date).AddMinutes(30)
    }

    $script:DataverseTokenCache[$cacheKey] = @{
        Token     = $plainToken
        ExpiresOn = $expiresOn
    }

    return $plainToken
}

function Invoke-DataverseGet {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)]
        [uri]$EnvironmentUrl,

        [Parameter(Mandatory)]
        [string]$RequestUrl,

        [Parameter(Mandatory)]
        [string]$OperationName
    )

    return Invoke-ReadOnlyOperation -Name $OperationName -Operation {
        $token = Get-DataverseAccessToken -EnvironmentUrl $EnvironmentUrl
        $headers = @{
            Authorization      = "Bearer $token"
            Accept             = 'application/json'
            'OData-MaxVersion' = '4.0'
            'OData-Version'    = '4.0'
        }
        Invoke-RestMethod -Method Get -Uri $RequestUrl -Headers $headers
    }
}

function Get-DataversePagedRows {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)]
        [uri]$EnvironmentUrl,

        [Parameter(Mandatory)]
        [string]$RequestUrl,

        [Parameter(Mandatory)]
        [string]$OperationName
    )

    $rows = [System.Collections.Generic.List[object]]::new()
    $nextUrl = $RequestUrl
    $page = 0

    while (-not [string]::IsNullOrWhiteSpace($nextUrl)) {
        $page++
        $response = Invoke-DataverseGet `
            -EnvironmentUrl $EnvironmentUrl `
            -RequestUrl $nextUrl `
            -OperationName "$OperationName (page $page)"

        foreach ($row in @($response.value)) {
            $rows.Add($row)
        }

        $nextLinkProperty = @($response.PSObject.Properties | Where-Object {
            $_.Name -eq '@odata.nextLink'
        } | Select-Object -First 1)

        if ($nextLinkProperty.Count -eq 1) {
            $nextUrl = [string]$nextLinkProperty[0].Value
        }
        else {
            $nextUrl = $null
        }
    }

    return $rows.ToArray()
}

function Get-NormalizedDataverseUrl {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)]
        [object]$Environment
    )

    $candidate = Get-FirstPropertyValue -InputObject $Environment -Path @(
        'Internal.properties.linkedEnvironmentMetadata.instanceUrl',
        'Internal.properties.linkedEnvironmentMetadata.instanceApiUrl',
        'Internal.properties.linkedEnvironmentMetadata.environmentUrl',
        'properties.linkedEnvironmentMetadata.instanceUrl',
        'properties.linkedEnvironmentMetadata.instanceApiUrl',
        'EnvironmentUrl',
        'InstanceUrl'
    )

    if ([string]::IsNullOrWhiteSpace([string]$candidate)) {
        return $null
    }

    try {
        $uri = [uri]$candidate
        return [uri]('{0}://{1}' -f $uri.Scheme, $uri.Host)
    }
    catch {
        return $null
    }
}

function Test-IsDeveloperEnvironment {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)]
        [object]$Environment
    )

    $candidatePaths = @(
        'EnvironmentSku',
        'EnvironmentType',
        'Type',
        'Internal.properties.environmentSku',
        'Internal.properties.environmentType',
        'properties.environmentSku',
        'properties.environmentType'
    )
    $values = @($candidatePaths | ForEach-Object {
        Get-FirstPropertyValue -InputObject $Environment -Path @($_)
    }) | Where-Object { $null -ne $_ }

    return [bool]($values | Where-Object {
        ([string]$_) -match '(?i)^(Developer|DeveloperPlan|PersonalDeveloper)$'
    } | Select-Object -First 1)
}

function Get-DataverseTableRowCount {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)]
        [uri]$EnvironmentUrl,

        [Parameter(Mandatory)]
        [string]$EntitySetName,

        [Parameter(Mandatory)]
        [string]$PrimaryIdAttribute,

        [Parameter(Mandatory)]
        [string]$TableLogicalName
    )

    $baseUrl = ('{0}://{1}' -f $EnvironmentUrl.Scheme, $EnvironmentUrl.Host).TrimEnd('/')
    $requestUrl = "${baseUrl}/api/data/v9.2/${EntitySetName}?`$select=${PrimaryIdAttribute}&`$top=1&`$count=true"
    $response = Invoke-DataverseGet `
        -EnvironmentUrl $EnvironmentUrl `
        -RequestUrl $requestUrl `
        -OperationName "Count rows in Dataverse table $TableLogicalName"

    $countProperty = @($response.PSObject.Properties | Where-Object {
        $_.Name -eq '@odata.count'
    } | Select-Object -First 1)

    if ($countProperty.Count -eq 1) {
        return [long]$countProperty[0].Value
    }

    return $null
}

$summaryRows = [System.Collections.Generic.List[object]]::new()
$appRows = [System.Collections.Generic.List[object]]::new()
$flowRows = [System.Collections.Generic.List[object]]::new()
$solutionRows = [System.Collections.Generic.List[object]]::new()
$tableRows = [System.Collections.Generic.List[object]]::new()
$resourceRows = [System.Collections.Generic.List[object]]::new()
$errorRows = [System.Collections.Generic.List[object]]::new()

$runStartedUtc = (Get-Date).ToUniversalTime()
New-Item -ItemType Directory -Path $OutputDirectory -Force | Out-Null

Write-Host 'Connecting to Power Platform with read-only inventory commands...'
Connect-PowerPlatformReadOnly
if ($ResolveOwnersWithGraph) { Connect-GraphReadOnly }
Write-Host 'Discovering Power Platform environments...'
$allEnvironments = @(Invoke-ReadOnlyOperation -Name 'List Power Platform environments' -Operation {
    Get-AdminPowerAppEnvironment
})

if ($allEnvironments.Count -eq 0) {
    throw @"
Environment discovery returned zero results.

This is not considered a successful inventory.

Possible causes:
- Service principal lacks Power Platform access.
- Incorrect tenant.
- Authentication failure.
- API or module failure.

No environments have been classified as empty.
"@
}

$developerEnvironments = @($allEnvironments | Where-Object {
    Test-IsDeveloperEnvironment -Environment $_
})

if ($ExcludeEnvironment.Count -gt 0) {
    $developerEnvironments = @($developerEnvironments | Where-Object {
        $environmentId = [string](Get-FirstPropertyValue -InputObject $_ -Path @(
            'EnvironmentName', 'Name', 'Id'
        ))
        $displayName = [string](Get-FirstPropertyValue -InputObject $_ -Path @(
            'DisplayName', 'Internal.properties.displayName', 'properties.displayName'
        ))

        -not ($ExcludeEnvironment | Where-Object {
            $_ -ieq $environmentId -or $_ -ieq $displayName
        } | Select-Object -First 1)
    })
}

Write-Host ("Found {0} developer environment(s) in scope." -f $developerEnvironments.Count)

$environmentNumber = 0
foreach ($environment in $developerEnvironments) {
    $environmentNumber++

    $environmentId = [string](Get-FirstPropertyValue -InputObject $environment -Path @(
        'EnvironmentName', 'Name', 'Id'
    ))
    $displayName = [string](Get-FirstPropertyValue -InputObject $environment -Path @(
        'DisplayName', 'Internal.properties.displayName', 'properties.displayName'
    ))
    $environmentSku = [string](Get-FirstPropertyValue -InputObject $environment -Path @(
        'EnvironmentSku', 'Internal.properties.environmentSku', 'properties.environmentSku'
    ))
    $environmentType = [string](Get-FirstPropertyValue -InputObject $environment -Path @(
        'EnvironmentType', 'Type', 'Internal.properties.environmentType', 'properties.environmentType'
    ))
    $createdUtc = Get-FirstPropertyValue -InputObject $environment -Path @(
        'CreatedTime', 'CreatedTimeUtc', 'Internal.properties.createdTime',
        'properties.createdTime', 'Internal.properties.linkedEnvironmentMetadata.createdTime'
    )
    $explicitOwnerId = [string](Get-FirstPropertyValue -InputObject $environment -Path @(
        'Owner.id', 'Owner.objectId', 'Owner.userId', 'Internal.properties.owner.id',
        'Internal.properties.owner.objectId', 'Internal.properties.owner.userId',
        'properties.owner.id', 'properties.owner.objectId', 'properties.owner.userId'
    ))
    $explicitOwnerDisplayName = [string](Get-FirstPropertyValue -InputObject $environment -Path @(
        'Owner.displayName', 'Owner.name', 'Internal.properties.owner.displayName',
        'Internal.properties.owner.name', 'properties.owner.displayName', 'properties.owner.name'
    ))
    $explicitOwnerEmail = [string](Get-FirstPropertyValue -InputObject $environment -Path @(
        'Owner.email', 'Owner.userPrincipalName', 'Internal.properties.owner.email',
        'Internal.properties.owner.userPrincipalName', 'properties.owner.email',
        'properties.owner.userPrincipalName'
    ))
    $creatorId = [string](Get-FirstPropertyValue -InputObject $environment -Path @(
        'CreatedBy.id', 'CreatedBy.objectId', 'CreatedBy.userId',
        'Internal.properties.createdBy.id', 'Internal.properties.createdBy.objectId',
        'Internal.properties.createdBy.userId', 'properties.createdBy.id',
        'Internal.properties.creator.id', 'Internal.properties.creator.userId',
        'properties.creator.id', 'properties.creator.userId',
        'Internal.properties.linkedEnvironmentMetadata.createdBy.id',
        'Internal.properties.linkedEnvironmentMetadata.createdBy.userId'
    ))
    $creatorDisplayName = [string](Get-FirstPropertyValue -InputObject $environment -Path @(
        'CreatedBy.displayName', 'CreatedBy.name', 'Internal.properties.createdBy.displayName',
        'Internal.properties.createdBy.name', 'properties.createdBy.displayName',
        'Internal.properties.creator.displayName', 'properties.creator.displayName',
        'Internal.properties.linkedEnvironmentMetadata.createdBy.displayName'
    ))
    $creatorEmail = [string](Get-FirstPropertyValue -InputObject $environment -Path @(
        'CreatedBy.email', 'CreatedBy.userPrincipalName', 'Internal.properties.createdBy.email',
        'Internal.properties.createdBy.userPrincipalName', 'properties.createdBy.email',
        'properties.createdBy.userPrincipalName', 'Internal.properties.creator.email',
        'Internal.properties.creator.userPrincipalName',
        'Internal.properties.linkedEnvironmentMetadata.createdBy.email',
        'Internal.properties.linkedEnvironmentMetadata.createdBy.userPrincipalName'
    ))
    $hasExplicitOwner = -not [string]::IsNullOrWhiteSpace($explicitOwnerId) -or
        -not [string]::IsNullOrWhiteSpace($explicitOwnerDisplayName) -or
        -not [string]::IsNullOrWhiteSpace($explicitOwnerEmail)
    $ownerId = if ($hasExplicitOwner) { $explicitOwnerId } else { $creatorId }
    $ownerDisplayName = if ($hasExplicitOwner) { $explicitOwnerDisplayName } else { $creatorDisplayName }
    $ownerEmail = if ($hasExplicitOwner) { $explicitOwnerEmail } else { $creatorEmail }
    $ownerSource = if ($hasExplicitOwner) {
        'Environment owner metadata'
    }
    elseif (-not [string]::IsNullOrWhiteSpace($creatorId) -or
            -not [string]::IsNullOrWhiteSpace($creatorDisplayName) -or
            -not [string]::IsNullOrWhiteSpace($creatorEmail)) {
        'Environment created-by metadata'
    }
    else {
        'Unavailable'
    }
    if ($ResolveOwnersWithGraph -and -not [string]::IsNullOrWhiteSpace($ownerId)) {
        $resolvedOwner = Resolve-GraphOwner -OwnerId $ownerId
        if ($null -ne $resolvedOwner) {
            $ownerDisplayName = $resolvedOwner.DisplayName
            $ownerEmail = $resolvedOwner.Email
            $ownerSource = "$ownerSource; Graph resolved"
        }
    }
    $dataverseUrl = Get-NormalizedDataverseUrl -Environment $environment

    if ([string]::IsNullOrWhiteSpace($displayName)) {
        $displayName = $environmentId
    }

    Write-Host ("[{0}/{1}] Inventorying {2}" -f $environmentNumber, $developerEnvironments.Count, $displayName)

    $appsStatus = 'Succeeded'
    $flowsStatus = 'Succeeded'
    $solutionsStatus = if ($null -eq $dataverseUrl) { 'NotApplicable' } else { 'Pending' }
    $tablesStatus = if ($null -eq $dataverseUrl) { 'NotApplicable' } else { 'Pending' }

    $environmentAppRows = [System.Collections.Generic.List[object]]::new()
    $environmentFlowRows = [System.Collections.Generic.List[object]]::new()
    $environmentSolutionRows = [System.Collections.Generic.List[object]]::new()
    $environmentTableRows = [System.Collections.Generic.List[object]]::new()

    try {
        $apps = @(Invoke-ReadOnlyOperation -Name "List apps in $displayName" -Operation {
            Get-AdminPowerApp -EnvironmentName $environmentId
        })

        foreach ($app in $apps) {
            $row = [pscustomobject]@{
                EnvironmentId          = $environmentId
                EnvironmentDisplayName = $displayName
                AppId                  = [string](Get-FirstPropertyValue -InputObject $app -Path @('AppName', 'Name', 'Id'))
                AppDisplayName         = [string](Get-FirstPropertyValue -InputObject $app -Path @('DisplayName', 'Internal.properties.displayName', 'properties.displayName'))
                AppType                = [string](Get-FirstPropertyValue -InputObject $app -Path @('AppType', 'Internal.properties.appType', 'properties.appType'))
                OwnerId                = [string](Get-FirstPropertyValue -InputObject $app -Path @('Owner.id', 'Owner.objectId', 'Internal.properties.owner.id', 'properties.owner.id'))
                OwnerDisplayName       = [string](Get-FirstPropertyValue -InputObject $app -Path @('Owner.displayName', 'Internal.properties.owner.displayName', 'properties.owner.displayName'))
                OwnerEmail             = [string](Get-FirstPropertyValue -InputObject $app -Path @('Owner.email', 'Owner.userPrincipalName', 'Internal.properties.owner.email', 'properties.owner.email'))
                CreatedUtc             = Get-FirstPropertyValue -InputObject $app -Path @('CreatedTime', 'Internal.properties.createdTime', 'properties.createdTime')
                ModifiedUtc            = Get-FirstPropertyValue -InputObject $app -Path @('LastModifiedTime', 'Internal.properties.lastModifiedTime', 'properties.lastModifiedTime')
            }
            $environmentAppRows.Add($row)
            $appRows.Add($row)
            $resourceRows.Add([pscustomobject]@{
                EnvironmentId          = $environmentId
                EnvironmentDisplayName = $displayName
                ResourceType           = 'App'
                ResourceId             = $row.AppId
                ResourceName           = $row.AppDisplayName
                ResourceSubtype        = $row.AppType
                OwnerId                = $row.OwnerId
                OwnerDisplayName       = $row.OwnerDisplayName
                OwnerEmail             = $row.OwnerEmail
                IsManaged              = ''
                IsUserCreated          = 'True'
                CreatedUtc             = $row.CreatedUtc
                ModifiedUtc            = $row.ModifiedUtc
                RecordCount            = ''
                InventoryStatus        = 'Succeeded'
            })
        }
    }
    catch {
        $appsStatus = 'Failed'
        Add-ErrorRecordRow -Collection $errorRows -EnvironmentId $environmentId `
            -EnvironmentDisplayName $displayName -Area 'Apps' -Message $_.Exception.Message
    }

    try {
        $flows = @(Invoke-ReadOnlyOperation -Name "List cloud flows in $displayName" -Operation {
            Get-AdminFlow -EnvironmentName $environmentId
        })

        foreach ($flow in $flows) {
            $row = [pscustomobject]@{
                EnvironmentId          = $environmentId
                EnvironmentDisplayName = $displayName
                FlowId                 = [string](Get-FirstPropertyValue -InputObject $flow -Path @('FlowName', 'Name', 'Id'))
                FlowDisplayName        = [string](Get-FirstPropertyValue -InputObject $flow -Path @('DisplayName', 'Internal.properties.displayName', 'properties.displayName'))
                State                  = [string](Get-FirstPropertyValue -InputObject $flow -Path @('State', 'Enabled', 'Internal.properties.state', 'properties.state'))
                OwnerId                = [string](Get-FirstPropertyValue -InputObject $flow -Path @('Owner.id', 'Owner.objectId', 'Internal.properties.owner.id', 'properties.owner.id', 'CreatedBy.id'))
                OwnerDisplayName       = [string](Get-FirstPropertyValue -InputObject $flow -Path @('Owner.displayName', 'Internal.properties.owner.displayName', 'properties.owner.displayName', 'CreatedBy.displayName'))
                OwnerEmail             = [string](Get-FirstPropertyValue -InputObject $flow -Path @('Owner.email', 'Owner.userPrincipalName', 'Internal.properties.owner.email', 'properties.owner.email', 'CreatedBy.email'))
                CreatedUtc             = Get-FirstPropertyValue -InputObject $flow -Path @('CreatedTime', 'Internal.properties.createdTime', 'properties.createdTime')
                ModifiedUtc            = Get-FirstPropertyValue -InputObject $flow -Path @('LastModifiedTime', 'Internal.properties.lastModifiedTime', 'properties.lastModifiedTime')
            }
            $environmentFlowRows.Add($row)
            $flowRows.Add($row)
            $resourceRows.Add([pscustomobject]@{
                EnvironmentId          = $environmentId
                EnvironmentDisplayName = $displayName
                ResourceType           = 'CloudFlow'
                ResourceId             = $row.FlowId
                ResourceName           = $row.FlowDisplayName
                ResourceSubtype        = $row.State
                OwnerId                = $row.OwnerId
                OwnerDisplayName       = $row.OwnerDisplayName
                OwnerEmail             = $row.OwnerEmail
                IsManaged              = ''
                IsUserCreated          = 'True'
                CreatedUtc             = $row.CreatedUtc
                ModifiedUtc            = $row.ModifiedUtc
                RecordCount            = ''
                InventoryStatus        = 'Succeeded'
            })
        }
    }
    catch {
        $flowsStatus = 'Failed'
        Add-ErrorRecordRow -Collection $errorRows -EnvironmentId $environmentId `
            -EnvironmentDisplayName $displayName -Area 'CloudFlows' -Message $_.Exception.Message
    }

    if ($null -ne $dataverseUrl) {
        $baseUrl = ('{0}://{1}' -f $dataverseUrl.Scheme, $dataverseUrl.Host).TrimEnd('/')

        try {
            $solutionRequestUrl = "${baseUrl}/api/data/v9.2/solutions?`$select=solutionid,uniquename,friendlyname,version,ismanaged,isvisible,createdon,modifiedon&`$orderby=friendlyname asc"
            $solutions = @(Get-DataversePagedRows `
                -EnvironmentUrl $dataverseUrl `
                -RequestUrl $solutionRequestUrl `
                -OperationName "List Dataverse solutions in $displayName")

            $baselineSolutionNames = @(
                'active',
                'basic',
                'default',
                'system',
                'systemcustomizations',
                'commondataservicesdefaultsolution'
            )

            foreach ($solution in $solutions) {
                $uniqueName = [string]$solution.uniquename
                $isManaged = [bool]$solution.ismanaged
                $isBaseline = $baselineSolutionNames -contains $uniqueName.ToLowerInvariant()
                $isUserCreated = (-not $isManaged) -and (-not $isBaseline)

                if ($isManaged -and -not $IncludeManagedSolutions) {
                    continue
                }

                $row = [pscustomobject]@{
                    EnvironmentId          = $environmentId
                    EnvironmentDisplayName = $displayName
                    SolutionId             = [string]$solution.solutionid
                    UniqueName             = $uniqueName
                    FriendlyName           = [string]$solution.friendlyname
                    Version                = [string]$solution.version
                    IsManaged              = $isManaged
                    IsVisible              = [bool]$solution.isvisible
                    IsBaselineSolution     = $isBaseline
                    IsUserCreated          = $isUserCreated
                    CreatedUtc             = $solution.createdon
                    ModifiedUtc            = $solution.modifiedon
                }
                $environmentSolutionRows.Add($row)
                $solutionRows.Add($row)
                $resourceRows.Add([pscustomobject]@{
                    EnvironmentId          = $environmentId
                    EnvironmentDisplayName = $displayName
                    ResourceType           = 'Solution'
                    ResourceId             = $row.SolutionId
                    ResourceName           = $row.FriendlyName
                    ResourceSubtype        = $row.UniqueName
                    OwnerId                = ''
                    OwnerDisplayName       = ''
                    OwnerEmail             = ''
                    IsManaged              = $row.IsManaged
                    IsUserCreated          = $row.IsUserCreated
                    CreatedUtc             = $row.CreatedUtc
                    ModifiedUtc            = $row.ModifiedUtc
                    RecordCount            = ''
                    InventoryStatus        = 'Succeeded'
                })
            }
            $solutionsStatus = 'Succeeded'
        }
        catch {
            $solutionsStatus = 'Failed'
            Add-ErrorRecordRow -Collection $errorRows -EnvironmentId $environmentId `
                -EnvironmentDisplayName $displayName -Area 'DataverseSolutions' -Message $_.Exception.Message
        }

        try {
            $tableFilter = if ($IncludeStandardTables) { '' } else { '&$filter=IsCustomEntity eq true' }
            $tableRequestUrl = "${baseUrl}/api/data/v9.2/EntityDefinitions?`$select=MetadataId,LogicalName,SchemaName,EntitySetName,PrimaryIdAttribute,IsCustomEntity,IsManaged${tableFilter}&`$orderby=LogicalName asc"
            $tables = @(Get-DataversePagedRows `
                -EnvironmentUrl $dataverseUrl `
                -RequestUrl $tableRequestUrl `
                -OperationName "List Dataverse tables in $displayName")

            foreach ($table in $tables) {
                $isCustomEntity = [bool]$table.IsCustomEntity
                $isManaged = [bool]$table.IsManaged
                $isUserCreated = $isCustomEntity -and (-not $isManaged)
                $recordCount = $null
                $recordCountStatus = if ($CountDataverseRows) { 'Pending' } else { 'NotRequested' }

                if ($CountDataverseRows) {
                    if ([string]::IsNullOrWhiteSpace([string]$table.EntitySetName) -or
                        [string]::IsNullOrWhiteSpace([string]$table.PrimaryIdAttribute)) {
                        $recordCountStatus = 'Unavailable'
                    }
                    else {
                        try {
                            $recordCount = Get-DataverseTableRowCount `
                                -EnvironmentUrl $dataverseUrl `
                                -EntitySetName ([string]$table.EntitySetName) `
                                -PrimaryIdAttribute ([string]$table.PrimaryIdAttribute) `
                                -TableLogicalName ([string]$table.LogicalName)
                            $recordCountStatus = if ($null -eq $recordCount) { 'Unavailable' } else { 'Succeeded' }
                        }
                        catch {
                            $recordCountStatus = 'Failed'
                            Add-ErrorRecordRow -Collection $errorRows -EnvironmentId $environmentId `
                                -EnvironmentDisplayName $displayName `
                                -Area ("DataverseTableRowCount:{0}" -f $table.LogicalName) `
                                -Message $_.Exception.Message
                        }
                    }
                }

                $row = [pscustomobject]@{
                    EnvironmentId          = $environmentId
                    EnvironmentDisplayName = $displayName
                    MetadataId             = [string]$table.MetadataId
                    LogicalName            = [string]$table.LogicalName
                    SchemaName             = [string]$table.SchemaName
                    EntitySetName          = [string]$table.EntitySetName
                    PrimaryIdAttribute     = [string]$table.PrimaryIdAttribute
                    IsCustomEntity         = $isCustomEntity
                    IsManaged              = $isManaged
                    IsUserCreated          = $isUserCreated
                    RecordCount            = $recordCount
                    RecordCountStatus      = $recordCountStatus
                }
                $environmentTableRows.Add($row)
                $tableRows.Add($row)
                $resourceRows.Add([pscustomobject]@{
                    EnvironmentId          = $environmentId
                    EnvironmentDisplayName = $displayName
                    ResourceType           = 'DataverseTable'
                    ResourceId             = $row.MetadataId
                    ResourceName           = $row.LogicalName
                    ResourceSubtype        = $row.SchemaName
                    OwnerId                = ''
                    OwnerDisplayName       = ''
                    OwnerEmail             = ''
                    IsManaged              = $row.IsManaged
                    IsUserCreated          = $row.IsUserCreated
                    CreatedUtc             = ''
                    ModifiedUtc            = ''
                    RecordCount            = $row.RecordCount
                    InventoryStatus        = if ($row.RecordCountStatus -eq 'Failed') { 'Partial' } else { 'Succeeded' }
                })
            }
            $tablesStatus = 'Succeeded'
        }
        catch {
            $tablesStatus = 'Failed'
            Add-ErrorRecordRow -Collection $errorRows -EnvironmentId $environmentId `
                -EnvironmentDisplayName $displayName -Area 'DataverseTables' -Message $_.Exception.Message
        }
    }

    $appCount = $environmentAppRows.Count
    $flowCount = $environmentFlowRows.Count
    $userSolutionCount = @($environmentSolutionRows | Where-Object { $_.IsUserCreated }).Count
    $managedSolutionCount = @($environmentSolutionRows | Where-Object { $_.IsManaged }).Count
    $customTableCount = @($environmentTableRows | Where-Object { $_.IsCustomEntity }).Count
    $userCustomTableCount = @($environmentTableRows | Where-Object { $_.IsUserCreated }).Count

    $confirmedResourceCount = $appCount + $flowCount + $userSolutionCount + $userCustomTableCount
    $requiredInventoryStatuses = @($appsStatus, $flowsStatus)
    if ($null -ne $dataverseUrl) {
        $requiredInventoryStatuses += @($solutionsStatus, $tablesStatus)
    }
    $allApplicableInventoriesSucceeded = -not ($requiredInventoryStatuses | Where-Object {
        $_ -ne 'Succeeded'
    } | Select-Object -First 1)

    if ($confirmedResourceCount -gt 0) {
        $isEmpty = 'False'
        $emptyAssessment = 'At least one app, flow, user solution, or unmanaged custom Dataverse table was found.'
    }
    else {
        $isEmpty = 'Unknown'
        $emptyAssessment = 'Not deletion-safe: unverified Dataverse presence/data, agents, desktop flows, connections, and other resource categories, or a failed inventory.'
    }

    $summaryRows.Add([pscustomobject]@{
        EnvironmentId               = $environmentId
        EnvironmentDisplayName      = $displayName
        EnvironmentSku              = $environmentSku
        EnvironmentType             = $environmentType
        CreatedUtc                  = $createdUtc
        OwnerId                     = $ownerId
        OwnerDisplayName            = $ownerDisplayName
        OwnerEmail                  = $ownerEmail
        OwnerSource                 = $ownerSource
        DataverseUrl                = if ($null -eq $dataverseUrl) { '' } else { $dataverseUrl.AbsoluteUri }
        HasDataverse                = [bool]($null -ne $dataverseUrl)
        AppCount                    = $appCount
        CloudFlowCount              = $flowCount
        UserSolutionCount           = $userSolutionCount
        ManagedSolutionCountInReport = $managedSolutionCount
        CustomTableCount            = $customTableCount
        UserCustomTableCount        = $userCustomTableCount
        ConfirmedUserResourceCount  = $confirmedResourceCount
        AppsInventoryStatus         = $appsStatus
        FlowsInventoryStatus        = $flowsStatus
        SolutionsInventoryStatus    = $solutionsStatus
        DataverseTablesStatus       = $tablesStatus
        IsEmpty                     = $isEmpty
        EmptyAssessment             = $emptyAssessment
        InventoryCapturedUtc        = (Get-Date).ToUniversalTime().ToString('o')
    })
}

$summaryColumns = @(
    'EnvironmentId', 'EnvironmentDisplayName', 'EnvironmentSku', 'EnvironmentType',
    'CreatedUtc', 'OwnerId', 'OwnerDisplayName', 'OwnerEmail', 'OwnerSource', 'DataverseUrl',
    'HasDataverse', 'AppCount', 'CloudFlowCount', 'UserSolutionCount',
    'ManagedSolutionCountInReport', 'CustomTableCount', 'UserCustomTableCount',
    'ConfirmedUserResourceCount', 'AppsInventoryStatus', 'FlowsInventoryStatus',
    'SolutionsInventoryStatus', 'DataverseTablesStatus', 'IsEmpty',
    'EmptyAssessment', 'InventoryCapturedUtc'
)
$appColumns = @(
    'EnvironmentId', 'EnvironmentDisplayName', 'AppId', 'AppDisplayName', 'AppType',
    'OwnerId', 'OwnerDisplayName', 'OwnerEmail', 'CreatedUtc', 'ModifiedUtc'
)
$flowColumns = @(
    'EnvironmentId', 'EnvironmentDisplayName', 'FlowId', 'FlowDisplayName', 'State',
    'OwnerId', 'OwnerDisplayName', 'OwnerEmail', 'CreatedUtc', 'ModifiedUtc'
)
$solutionColumns = @(
    'EnvironmentId', 'EnvironmentDisplayName', 'SolutionId', 'UniqueName',
    'FriendlyName', 'Version', 'IsManaged', 'IsVisible', 'IsBaselineSolution',
    'IsUserCreated', 'CreatedUtc', 'ModifiedUtc'
)
$tableColumns = @(
    'EnvironmentId', 'EnvironmentDisplayName', 'MetadataId', 'LogicalName',
    'SchemaName', 'EntitySetName', 'PrimaryIdAttribute', 'IsCustomEntity',
    'IsManaged', 'IsUserCreated', 'RecordCount', 'RecordCountStatus'
)
$resourceColumns = @(
    'EnvironmentId', 'EnvironmentDisplayName', 'ResourceType', 'ResourceId',
    'ResourceName', 'ResourceSubtype', 'OwnerId', 'OwnerDisplayName', 'OwnerEmail',
    'IsManaged', 'IsUserCreated', 'CreatedUtc', 'ModifiedUtc', 'RecordCount',
    'InventoryStatus'
)
$errorColumns = @(
    'EnvironmentId', 'EnvironmentDisplayName', 'Area', 'Message', 'CapturedUtc'
)

$summaryPath = Join-Path $OutputDirectory 'DeveloperEnvironmentInventory.csv'
$appPath = Join-Path $OutputDirectory 'DeveloperEnvironmentApps.csv'
$flowPath = Join-Path $OutputDirectory 'DeveloperEnvironmentFlows.csv'
$solutionPath = Join-Path $OutputDirectory 'DeveloperEnvironmentSolutions.csv'
$tablePath = Join-Path $OutputDirectory 'DeveloperEnvironmentDataverseTables.csv'
$resourcePath = Join-Path $OutputDirectory 'DeveloperEnvironmentResources.csv'
$errorPath = Join-Path $OutputDirectory 'DeveloperEnvironmentInventoryErrors.csv'

Export-InventoryCsv -Path $summaryPath -Rows $summaryRows.ToArray() -Columns $summaryColumns
Export-InventoryCsv -Path $appPath -Rows $appRows.ToArray() -Columns $appColumns
Export-InventoryCsv -Path $flowPath -Rows $flowRows.ToArray() -Columns $flowColumns
Export-InventoryCsv -Path $solutionPath -Rows $solutionRows.ToArray() -Columns $solutionColumns
Export-InventoryCsv -Path $tablePath -Rows $tableRows.ToArray() -Columns $tableColumns
Export-InventoryCsv -Path $resourcePath -Rows $resourceRows.ToArray() -Columns $resourceColumns
Export-InventoryCsv -Path $errorPath -Rows $errorRows.ToArray() -Columns $errorColumns

$runFinishedUtc = (Get-Date).ToUniversalTime()
$manifest = [ordered]@{
    Script                         = $MyInvocation.MyCommand.Name
    RunStartedUtc                  = $runStartedUtc.ToString('o')
    RunFinishedUtc                 = $runFinishedUtc.ToString('o')
    AuthenticationMode            = $AuthenticationMode
    PowerPlatformClientId         = $ApplicationId
    GraphOwnerResolutionEnabled   = [bool]$ResolveOwnersWithGraph
    GraphClientId                 = $(if ($ResolveOwnersWithGraph) { $GraphClientId } else { '' })
    DataverseClientId             = $DataverseClientId
    Endpoint                       = $Endpoint
    TenantId                       = $TenantId
    DeveloperEnvironmentsInScope   = $developerEnvironments.Count
    EnvironmentsConfirmedEmpty     = @($summaryRows | Where-Object { $_.IsEmpty -eq 'True' }).Count
    EnvironmentsConfirmedNonEmpty  = @($summaryRows | Where-Object { $_.IsEmpty -eq 'False' }).Count
    EnvironmentsWithUnknownStatus  = @($summaryRows | Where-Object { $_.IsEmpty -eq 'Unknown' }).Count
    Apps                           = $appRows.Count
    CloudFlows                     = $flowRows.Count
    SolutionsInReport              = $solutionRows.Count
    DataverseTablesInReport        = $tableRows.Count
    Errors                         = $errorRows.Count
    OutputDirectory                = (Resolve-Path -LiteralPath $OutputDirectory).Path
    TenantChangesMade              = $false
    ReadOnlyTenantOperations       = @(
        'Get-AdminPowerAppEnvironment',
        'Get-AdminPowerApp',
        'Get-AdminFlow',
        'Dataverse Web API GET'
    )
    Files                          = @(
        (Split-Path $summaryPath -Leaf),
        (Split-Path $resourcePath -Leaf),
        (Split-Path $appPath -Leaf),
        (Split-Path $flowPath -Leaf),
        (Split-Path $solutionPath -Leaf),
        (Split-Path $tablePath -Leaf),
        (Split-Path $errorPath -Leaf)
    )
}
$manifestPath = Join-Path $OutputDirectory 'InventoryRunManifest.json'
$manifest | ConvertTo-Json -Depth 5 | Set-Content -LiteralPath $manifestPath -Encoding utf8

Write-Host ''
Write-Host 'Read-only inventory complete.' -ForegroundColor Green
Write-Host ("Summary: {0}" -f $summaryPath)
Write-Host ("Combined resources: {0}" -f $resourcePath)
Write-Host ("Errors/coverage gaps: {0}" -f $errorPath)
Write-Host ("Tenant changes made: False")

$summaryRows.ToArray()