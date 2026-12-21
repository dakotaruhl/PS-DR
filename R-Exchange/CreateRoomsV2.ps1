<#

# This script automates the creation and configuration of Exchange room mailboxes
# and room lists based on an input Excel spreadsheet.
# The spreadsheet must contain the following columns:
# RoomName, RoomEmail, RoomCapacity, Password, Building, RoomList, OfficeLocation, EmployeeId, Update
# The Update column should be set to "Yes" for rows that need to be processed.

# Use the -WhatIf parameter to preview changes without making them.
# Example:
# .\R-Exchange\CreateRoomsV2.ps1 -WhatIf

JC Post Oak

#>


#Requires -Modules ExchangeOnlineManagement, Microsoft.Graph.Users, ImportExcel

[CmdletBinding(SupportsShouldProcess)]
param(
    [Parameter()]
    [string]$InputPath = ".\Input Data\RoomList.xlsx"
)

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

# ------------------------------------------------------------
# Prerequisites
# ------------------------------------------------------------

if (-not (Test-Path -LiteralPath $InputPath)) {
    throw "Input workbook was not found: $InputPath"
}

# Connect to Microsoft Graph using the app registration credentials, if not already connected. For password expiration. 
Write-Host "Connecting to Microsoft Graph..." -ForegroundColor Cyan
$GraphConnection = Get-MgContext -ErrorAction SilentlyContinue

$NeedsGraphConnection = (
    -not $GraphConnection -or
    $GraphConnection.ClientId -ne $env:AZURE_CLIENT_ID
)

if ($NeedsGraphConnection) {
    Disconnect-MgGraph -ErrorAction SilentlyContinue

    Connect-MgGraph `
        -ClientId $env:AZURE_CLIENT_ID `
        -TenantId $env:AZURE_TENANT_ID `
        -CertificateThumbprint $env:AZURE_CLIENT_CERTIFICATE_THUMBPRINT
}
else {
    Write-Host "Already connected to Microsoft Graph." `
        -ForegroundColor Green
}

#Connect Exchange if not already connected
Write-Host "Connecting to Exchange Online..." -ForegroundColor Cyan
try {
    $ExchangeConnection = @(
        Get-ConnectionInformation -ErrorAction SilentlyContinue |
            Where-Object {
                $_.State -eq "Connected"
            }
    )

    if ($ExchangeConnection.Count -eq 0) {
        Connect-ExchangeOnline `
            -CertificateThumbprint $env:AZURE_CLIENT_CERTIFICATE_THUMBPRINT `
            -AppId $env:AZURE_CLIENT_ID `
            -Organization $env:AZURE_TENANT_DOMAIN
    }
    else {
        Write-Host "Already connected to Exchange Online." `
            -ForegroundColor Green
    }
}
catch {
    Connect-ExchangeOnline -CertificateThumbprint $env:AZURE_CLIENT_CERTIFICATE_THUMBPRINT  -AppId $env:AZURE_CLIENT_ID -Organization $env:AZURE_TENANT_DOMAIN
}

# ------------------------------------------------------------
# Import and validate spreadsheet
# ------------------------------------------------------------

$RoomList = @(Import-Excel -Path $InputPath)

if ($RoomList.Count -eq 0) {
    throw "The input workbook does not contain any room rows."
}

$RequiredColumns = @(
    "RoomName",
    "RoomEmail",
    "RoomCapacity",
    "Password",
    "Building",
    "RoomList",
    "OfficeLocation",
    "EmployeeId",
    "Update"
)

$ActualColumns = @(
    $RoomList[0].PSObject.Properties.Name
)

$MissingColumns = @(
    $RequiredColumns | Where-Object {
        $_ -notin $ActualColumns
    }
)

if ($MissingColumns.Count -gt 0) {
    throw "The workbook is missing required columns: $($MissingColumns -join ', ')"
}

# Process only rows explicitly marked for update.
$RoomsToProcess = @(
    $RoomList | Where-Object {
        $UpdateValue = [string]$_.Update

        -not [string]::IsNullOrWhiteSpace($UpdateValue) -and
        $UpdateValue.Trim() -match "^(yes|true|1)$"
    }
)

if ($RoomsToProcess.Count -eq 0) {
    Write-Warning "No rows are marked Update = Yes. Nothing will be changed."
    return
}

# ------------------------------------------------------------
# Create required Room Lists
# ------------------------------------------------------------

$RoomListNames = @(
    $RoomsToProcess |
        ForEach-Object {
            ([string]$_.RoomList).Trim()
        } |
        Where-Object {
            -not [string]::IsNullOrWhiteSpace($_)
        } |
        Sort-Object -Unique
)

foreach ($RoomListName in $RoomListNames) {
    $ExistingRoomList = Get-DistributionGroup `
        -Identity $RoomListName `
        -ErrorAction SilentlyContinue

    if (-not $ExistingRoomList) {
        if ($PSCmdlet.ShouldProcess(
            $RoomListName,
            "Create Exchange Room List"
        )) {
            Write-Host "Creating Room List: $RoomListName" `
                -ForegroundColor Green

            New-DistributionGroup `
                -Name $RoomListName `
                -RoomList |
                Out-Null
        }
    }
    elseif ($ExistingRoomList.RecipientTypeDetails -ne "RoomList") {
        throw "$RoomListName exists, but it is not an Exchange Room List."
    }
    else {
        Write-Host "$RoomListName already exists." `
            -ForegroundColor Yellow
    }
}

# ------------------------------------------------------------
# Create and configure rooms
# ------------------------------------------------------------

foreach ($Room in $RoomsToProcess) {
    $RoomName       = ([string]$Room.RoomName).Trim()
    $RoomEmail      = ([string]$Room.RoomEmail).Trim().ToLowerInvariant()
    $RoomListName   = ([string]$Room.RoomList).Trim()
    $Building       = ([string]$Room.Building).Trim()
    $OfficeLocation = ([string]$Room.OfficeLocation).Trim()
    $EmployeeId     = ([string]$Room.EmployeeId).Trim()
    $PasswordText   = [string]$Room.Password

    $RoomCapacity = 0

    if (-not [int]::TryParse(
        [string]$Room.RoomCapacity,
        [ref]$RoomCapacity
    )) {
        throw "RoomCapacity must be a whole number for $RoomName."
    }

    if ([string]::IsNullOrWhiteSpace($RoomName)) {
        throw "A row contains a blank RoomName."
    }

    if ([string]::IsNullOrWhiteSpace($RoomEmail)) {
        throw "A row contains a blank RoomEmail for $RoomName."
    }

    if ([string]::IsNullOrWhiteSpace($Building)) {
        throw "Building is blank for $RoomName."
    }

    if ([string]::IsNullOrWhiteSpace($RoomListName)) {
        throw "RoomList is blank for $RoomName."
    }

    Write-Host ""
    Write-Host "Processing $RoomName ($RoomEmail)..." `
        -ForegroundColor Cyan

    # --------------------------------------------------------
    # Create room mailbox if it does not exist
    # --------------------------------------------------------

    $Mailbox = Get-EXOMailbox `
        -Identity $RoomEmail `
        -ErrorAction SilentlyContinue

    if (-not $Mailbox) {
        if ([string]::IsNullOrWhiteSpace($PasswordText)) {
            throw "Password is required to create $RoomName."
        }

        $RoomPassword = ConvertTo-SecureString `
            -String $PasswordText `
            -AsPlainText `
            -Force

        $NewMailboxParameters = @{
            MicrosoftOnlineServicesID = $RoomEmail
            Name                      = $RoomName
            DisplayName               = $RoomName
            Alias                     = $RoomEmail.Split("@")[0]
            Room                      = $true
            EnableRoomMailboxAccount  = $true
            ResetPasswordOnNextLogon  = $false
            RoomMailboxPassword       = $RoomPassword
        }

        if ($PSCmdlet.ShouldProcess(
            $RoomEmail,
            "Create Teams Rooms mailbox and account"
        )) {
            Write-Host "Creating room mailbox: $RoomName" `
                -ForegroundColor Green

            New-Mailbox @NewMailboxParameters | Out-Null
        }
        else {
            # ShouldProcess returns false under -WhatIf.
            # Do not wait for an object that was not created.
            continue
        }

        # Give exchange 30 seconds
        Write-Host "Waiting for initial Exchange provisioning..." `
            -ForegroundColor Yellow

        Start-Sleep -Seconds 30

        Write-Host "Waiting for $RoomName mailbox to become ready..." `
            -ForegroundColor Yellow

        $MailboxReady = $false

        for ($Attempt = 1; $Attempt -le 30; $Attempt++) {

            try {
                $Mailbox = Get-EXOMailbox `
                    -Identity $RoomEmail `
                    -Properties RecipientTypeDetails `
                    -ErrorAction Stop

                if ($Mailbox.RecipientTypeDetails -eq "RoomMailbox") {

                    # Test an Exchange operation that requires the
                    # mailbox to actually be usable.
                    $null = Get-CalendarProcessing `
                        -Identity $RoomEmail `
                        -ErrorAction Stop

                    $MailboxReady = $true

                    Write-Host "$RoomName mailbox is ready." `
                        -ForegroundColor Green

                    break
                }
            }
            catch {
                Write-Host (
                    "Mailbox not fully ready yet. " +
                    "Attempt $Attempt of 30..."
                ) -ForegroundColor Yellow
            }

            Start-Sleep -Seconds 10
        }

        if (-not $MailboxReady) {
            throw "$RoomEmail did not become fully available within five minutes."
        }
    }
    elseif ($Mailbox.RecipientTypeDetails -ne "RoomMailbox") {
        throw "$RoomEmail exists, but it is not a room mailbox."
    }
    else {
        Write-Host "$RoomName already exists. Applying configuration." `
            -ForegroundColor Yellow
    }

    # --------------------------------------------------------
    # Wait for the Microsoft Entra user to become available
    # --------------------------------------------------------

    $GraphUser = $null

    for ($Attempt = 1; $Attempt -le 30; $Attempt++) {
        $GraphUser = Get-MgUser `
            -UserId $RoomEmail `
            -Property @(
                "Id",
                "DisplayName",
                "UserPrincipalName"
            ) `
            -ErrorAction SilentlyContinue

        if ($GraphUser) {
            break
        }

        Start-Sleep -Seconds 10
    }

    if (-not $GraphUser) {
        throw "Microsoft Entra user $RoomEmail did not become available within five minutes."
    }

    # --------------------------------------------------------
    # Resolve optional spreadsheet values
    # --------------------------------------------------------

    $CountryOrRegion = if (
        -not [string]::IsNullOrWhiteSpace([string]$Room.CountryOrRegion)
    ) {
        ([string]$Room.CountryOrRegion).Trim()
    }
    else {
        "US"
    }

    $State = if (
        -not [string]::IsNullOrWhiteSpace([string]$Room.State)
    ) {
        ([string]$Room.State).Trim()
    }
    else {
        "Texas"
    }

    $City = if (
        -not [string]::IsNullOrWhiteSpace([string]$Room.City)
    ) {
        ([string]$Room.City).Trim()
    }
    else {
        "Houston"
    }

    $Floor = 1

    if (
        -not [string]::IsNullOrWhiteSpace([string]$Room.Floor) -and
        -not [int]::TryParse([string]$Room.Floor, [ref]$Floor)
    ) {
        throw "Floor must be a whole number for $RoomName."
    }

    $FloorLabel = if (
        -not [string]::IsNullOrWhiteSpace([string]$Room.FloorLabel)
    ) {
        ([string]$Room.FloorLabel).Trim()
    }
    else {
        "Ground"
    }

    $TimeZone = if (
        -not [string]::IsNullOrWhiteSpace([string]$Room.TimeZone)
    ) {
        ([string]$Room.TimeZone).Trim()
    }
    else {
        "Central Standard Time"
    }

    $UsageLocation = if (
        -not [string]::IsNullOrWhiteSpace([string]$Room.UsageLocation)
    ) {
        ([string]$Room.UsageLocation).Trim()
    }
    else {
        "US"
    }

    $JobTitle = if (
        -not [string]::IsNullOrWhiteSpace([string]$Room.JobTitle)
    ) {
        ([string]$Room.JobTitle).Trim()
    }
    else {
        "Teams Room"
    }

    $MTREnabled = $true

    if (-not [string]::IsNullOrWhiteSpace([string]$Room.MTREnabled)) {
        $MTREnabled = ([string]$Room.MTREnabled).Trim() `
            -match "^(yes|true|1)$"
    }

    # --------------------------------------------------------
    # Configure Exchange Places
    # --------------------------------------------------------

    if ($PSCmdlet.ShouldProcess(
        $RoomEmail,
        "Configure Exchange Place metadata"
    )) {
        $PlaceParameters = @{
            Identity        = $RoomEmail
            Building        = $Building
            CountryOrRegion = $CountryOrRegion
            State           = $State
            City            = $City
            Floor           = $Floor
            FloorLabel      = $FloorLabel
            Capacity        = $RoomCapacity
            MTREnabled      = $MTREnabled
        }

        Set-Place @PlaceParameters
    }

    # --------------------------------------------------------
    # Add room to its Room List
    # --------------------------------------------------------

    $ExistingMember = Get-DistributionGroupMember `
        -Identity $RoomListName `
        -ResultSize Unlimited |
        Where-Object {
            [string]$_.PrimarySmtpAddress -ieq $RoomEmail
        }

    if (-not $ExistingMember) {
        if ($PSCmdlet.ShouldProcess(
            $RoomEmail,
            "Add to Room List $RoomListName"
        )) {
            Write-Host "Adding $RoomName to $RoomListName" `
                -ForegroundColor Green

            Add-DistributionGroupMember `
                -Identity $RoomListName `
                -Member $RoomEmail
        }
    }
    else {
        Write-Host "$RoomName is already in $RoomListName." `
            -ForegroundColor Yellow
    }

    # --------------------------------------------------------
    # Configure calendar processing
    # --------------------------------------------------------

    if ($PSCmdlet.ShouldProcess(
        $RoomEmail,
        "Configure automatic calendar processing"
    )) {
        $CalendarProcessingParameters = @{
            Identity                              = $RoomEmail
            AutomateProcessing                    = "AutoAccept"
            AddOrganizerToSubject                 = $false
            AllowRecurringMeetings                = $true
            DeleteAttachments                     = $true
            DeleteComments                        = $false
            DeleteSubject                         = $false
            ProcessExternalMeetingMessages        = $true
            RemovePrivateProperty                 = $false
            EnableAutoRelease                     = $true
            PostReservationMaxClaimTimeInMinutes  = 20
        }

        Set-CalendarProcessing @CalendarProcessingParameters
    }

    # --------------------------------------------------------
    # Configure calendar time zone and working hours
    # --------------------------------------------------------

    if ($PSCmdlet.ShouldProcess(
        $RoomEmail,
        "Configure calendar time zone and working hours"
    )) {
        $CalendarConfigurationParameters = @{
            Identity             = $RoomEmail
            WorkingHoursTimeZone = $TimeZone
            WorkingHoursStartTime = "00:00:00"
            WorkingHoursEndTime   = "23:59:00"
            WorkDays              = "AllDays"
        }

        Set-MailboxCalendarConfiguration `
            @CalendarConfigurationParameters
    }

    # --------------------------------------------------------
    # Configure Microsoft Entra account
    # --------------------------------------------------------

    if ($PSCmdlet.ShouldProcess(
        $RoomEmail,
        "Configure Microsoft Entra account attributes"
    )) {
        $GraphUserParameters = @{
            UserId           = $GraphUser.Id
            PasswordPolicies = "DisablePasswordExpiration"
            OfficeLocation   = $OfficeLocation
            JobTitle         = $JobTitle
            GivenName        = $RoomName
            Surname          = "Room"
            EmployeeId       = $EmployeeId
            UsageLocation    = $UsageLocation
        }

        Update-MgUser @GraphUserParameters
    }

    Write-Host "Completed configuration for $RoomName." `
        -ForegroundColor Green
}

# ------------------------------------------------------------
# Verification
# ------------------------------------------------------------

Write-Host ""
if ($WhatIfPreference) {
    Write-Host ""
    Write-Host "WhatIf preview completed. Verification was skipped because no changes were made." `
        -ForegroundColor Yellow

    return
}
Write-Host "Verification results" -ForegroundColor Cyan

$VerificationResults = foreach ($Room in $RoomsToProcess) {
    $RoomName     = ([string]$Room.RoomName).Trim()
    $RoomEmail    = ([string]$Room.RoomEmail).Trim().ToLowerInvariant()
    $RoomListName = ([string]$Room.RoomList).Trim()

    $Mailbox = Get-EXOMailbox `
        -Identity $RoomEmail `
        -Properties ResourceCapacity

    $Place = Get-Place -Identity $RoomEmail

    $CalendarProcessing = Get-CalendarProcessing `
        -Identity $RoomEmail

    $CalendarConfiguration = Get-MailboxCalendarConfiguration `
        -Identity $RoomEmail

    $GraphUser = Get-MgUser `
        -UserId $RoomEmail `
        -Property @(
            "Id",
            "OfficeLocation",
            "JobTitle",
            "EmployeeId",
            "UsageLocation",
            "PasswordPolicies"
        )

    $IsRoomListMember = Get-DistributionGroupMember `
            -Identity $RoomListName `
            -ResultSize Unlimited |
            Where-Object {
                [string]$_.PrimarySmtpAddress -ieq $RoomEmail
            }
    

    [PSCustomObject]@{
        RoomName          = $RoomName
        RoomEmail         = $RoomEmail
        RecipientType     = $Mailbox.RecipientTypeDetails
        Capacity          = $Place.Capacity
        Building          = $Place.Building
        Floor             = $Place.Floor
        FloorLabel        = $Place.FloorLabel
        MTREnabled        = $Place.MTREnabled
        RoomList          = $RoomListName
        InRoomList        = [bool]$IsRoomListMember
        CalendarProcessing = $CalendarProcessing.AutomateProcessing
        TimeZone          = $CalendarConfiguration.WorkingHoursTimeZone
        OfficeLocation    = $GraphUser.OfficeLocation
        JobTitle          = $GraphUser.JobTitle
        EmployeeId        = $GraphUser.EmployeeId
        UsageLocation     = $GraphUser.UsageLocation
        PasswordPolicy    = $GraphUser.PasswordPolicies
        AutoRelease          = $CalendarProcessing.EnableAutoRelease
        AutoReleaseClaimTime = $CalendarProcessing.PostReservationMaxClaimTimeInMinutes
    }
}

$VerificationResults | Format-Table -AutoSize

## Rename Room list
Set-DistributionGroup `
    -Identity "Post Oak" `
    -Name "Post Oak 3" `
    -DisplayName "Post Oak 3" `
    -Alias "PostOak3Rooms" `
    -PrimarySmtpAddress "postoak3rooms@erock.com"

Get-DistributionGroup -Identity "postoak3rooms@erock.com" |
    Format-List Name,DisplayName,Alias,PrimarySmtpAddress,EmailAddresses,RecipientTypeDetails


$source = "owlrock@erock.com"
$target = "JCPostOak@erock.com"

# Retrieve source configuration
$config = Get-CalendarProcessing -Identity $source

# Apply booking and approval settings
Set-CalendarProcessing -Identity $target `
    -AutomateProcessing $config.AutomateProcessing `
    -AllBookInPolicy $config.AllBookInPolicy `
    -BookInPolicy "owlrocksg@erock.com" `
    -AllRequestInPolicy $config.AllRequestInPolicy `
    -RequestInPolicy $config.RequestInPolicy `
    -AllRequestOutOfPolicy $config.AllRequestOutOfPolicy `
    -RequestOutOfPolicy $config.RequestOutOfPolicy `
    -ResourceDelegates @(
        "HEvans@erock.com"
        "AMiddleton@erock.com"
        "Tamaya@erock.com"
        "JRohrbaugh@erock.com"
    ) `
    -ForwardRequestsToDelegates $config.ForwardRequestsToDelegates `
    -TentativePendingApproval $config.TentativePendingApproval