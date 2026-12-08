## Preview the results for rows that would be added
<# 

# Preview query for adding guest users to the group
    .\R-Exchange\MESG-Add-GuestUsers.ps1 `
        -CsvPath "C:\Users\DakotaRuhl\Downloads\InviteUsersTemplate.csv" `
        -GroupEmailAddress "IR-ExternalParticipants@erock.com"

# Run
    .\R-Exchange\MESG-Add-GuestUsers.ps1 `
        -CsvPath "C:\Users\DakotaRuhl\Downloads\InviteUsersTemplate.csv" `
        -GroupEmailAddress "IR-ExternalParticipants@erock.com" `
        -Apply
 #>

#Requires -Modules ExchangeOnlineManagement, Microsoft.Graph.Authentication, Microsoft.Graph.Users

param (
    [Parameter(Mandatory)]
    [ValidateScript({ Test-Path $_ -PathType Leaf })]
    [string]$CsvPath,

    [Parameter(Mandatory)]
    [string]$GroupEmailAddress,

    [switch]$Apply
)

$ErrorActionPreference = 'Stop'

# Authentication
Connect-ExchangeOnline `
    -AppId $env:AZURE_CLIENT_ID `
    -CertificateThumbprint $env:AZURE_CLIENT_CERTIFICATE_THUMBPRINT `
    -Organization $env:AZURE_TENANT_DOMAIN `
    -ShowBanner:$false

Connect-MgGraph `
    -ClientId $env:AZURE_CLIENT_ID `
    -TenantId $env:AZURE_TENANT_ID `
    -CertificateThumbprint $env:AZURE_CLIENT_CERTIFICATE_THUMBPRINT `
    -NoWelcome





# Import original CSV
$CsvPath = (Resolve-Path $CsvPath).Path
$Users = @(Import-Csv -Path $CsvPath)

# Locate email column
$EmailColumn = @(
    'inviteeEmail') | Where-Object {
    $Users.Count -gt 0 -and
    $Users[0].PSObject.Properties.Name -contains $_
} | Select-Object -First 1

if (-not $EmailColumn) {
    throw "No supported email column found."
}

Write-Host "Using CSV column: $EmailColumn" -ForegroundColor Cyan

# Validate target group
$Group = Get-DistributionGroup `
    -Identity $GroupEmailAddress

if ($Group.RecipientTypeDetails -ne 'MailUniversalSecurityGroup') {
    throw "Target is not a mail-enabled security group."
}

# Load guest accounts
Write-Host "Retrieving Entra guest accounts..." -ForegroundColor Cyan

$Guests = @(
    Get-MgUser `
        -Filter "userType eq 'Guest'" `
        -All `
        -Property Id,DisplayName,UserPrincipalName,Mail,OtherMails,UserType
)

# Index guests by their actual external email addresses
$GuestLookup = @{}

foreach ($Guest in $Guests) {

    # Collect all known external email addresses.
    $Addresses = @(
        $Guest.Mail
        $Guest.OtherMails
    ) |
    Where-Object {
        -not [string]::IsNullOrWhiteSpace($_)
    } |
    ForEach-Object {
        $_.Trim().ToLowerInvariant()
    } |
    Sort-Object -Unique

    foreach ($Address in $Addresses) {

        if (-not $GuestLookup.ContainsKey($Address)) {
            $GuestLookup[$Address] = @{}
        }

        # Use Entra Object ID as the unique identifier.
        # Prevents the same guest from being counted twice.
        $GuestLookup[$Address][$Guest.Id] = $Guest
    }
}

# Retrieve existing members once
$ExistingMembers = @(
    Get-DistributionGroupMember `
        -Identity $GroupEmailAddress `
        -ResultSize Unlimited
)

$MemberIds = [System.Collections.Generic.HashSet[string]]::new(
    [System.StringComparer]::OrdinalIgnoreCase
)

foreach ($Member in $ExistingMembers) {

    if ($Member.ExternalDirectoryObjectId) {
        [void]$MemberIds.Add(
            [string]$Member.ExternalDirectoryObjectId
        )
    }
}

$Results = [System.Collections.Generic.List[object]]::new()

foreach ($Row in $Users) {

    $Email = [string]$Row.$EmailColumn
    $Email = $Email.Trim().ToLowerInvariant()

    $UPN = ''
    $Status = ''
    $Details = ''

    Write-Host "`nProcessing: $Email" -ForegroundColor Cyan

    if ([string]::IsNullOrWhiteSpace($Email)) {
        $Status = 'InvalidEmail'
    }
    elseif (-not $GuestLookup.ContainsKey($Email)) {
        $Status = 'GuestNotFound'
        $Details = 'No matching Entra guest account.'
    }
    elseif ($GuestLookup[$Email].Count -ne 1) {

        $Status = 'AmbiguousGuest'

        $MatchingGuests = @(
            $GuestLookup[$Email].Values
        )

        $Details = (
            $MatchingGuests |
            ForEach-Object {
                "UPN=$($_.UserPrincipalName); ObjectId=$($_.Id)"
            }
        ) -join ' | '

        Write-Warning "Multiple distinct guest accounts found for $Email"
        Write-Warning $Details
    }
    else {

        $Guest = @($GuestLookup[$Email].Values)[0]
        $UPN = $Guest.UserPrincipalName

        try {

            # Resolve actual Exchange recipient
            $Recipient = Get-Recipient `
                -Identity $UPN `
                -ErrorAction Stop

            if (
                $Recipient.ExternalDirectoryObjectId -ne
                $Guest.Id
            ) {
                throw "Exchange recipient identity does not match Entra guest."
            }

            if ($MemberIds.Contains([string]$Guest.Id)) {

                $Status = 'AlreadyMember'

                Write-Host "Already a member: $UPN" `
                    -ForegroundColor Yellow
            }
            elseif (-not $Apply) {

                $Status = 'ReadyToAdd'

                Write-Host "Would add: $UPN" `
                    -ForegroundColor Cyan
            }
            else {

                Add-DistributionGroupMember `
                    -Identity $GroupEmailAddress `
                    -Member $Recipient.Identity `
                    -BypassSecurityGroupManagerCheck `
                    -ErrorAction Stop

                # Confirm membership from Exchange
                $Verified = @(
                    Get-DistributionGroupMember `
                        -Identity $GroupEmailAddress `
                        -ResultSize Unlimited |
                    Where-Object {
                        $_.ExternalDirectoryObjectId -eq $Guest.Id
                    }
                )

                if ($Verified.Count -gt 0) {

                    $Status = 'Added'

                    [void]$MemberIds.Add([string]$Guest.Id)

                    Write-Host "Added and verified: $UPN" `
                        -ForegroundColor Green
                }
                else {

                    $Status = 'VerificationPending'
                    $Details = 'Add succeeded but membership was not yet visible.'
                }
            }
        }
        catch {

            $Status = 'Failed'
            $Details = $_.Exception.Message

            Write-Warning "${Email}: $Details"
        }
    }

    $Results.Add(
        [PSCustomObject]@{
            Email  = $Email
            UPN    = $UPN
            Status = $Status
            Detail = $Details
        }
    )
}

# Export separate report
$ReportPath = Join-Path `
    (Split-Path $CsvPath -Parent) `
    ("MESG-Results-{0}.csv" -f (Get-Date -Format 'yyyyMMdd-HHmmss'))

$Results | Export-Csv `
    -Path $ReportPath `
    -NoTypeInformation `
    -Encoding UTF8

Write-Host "`n====================================" -ForegroundColor Cyan
Write-Host "Processing complete"
Write-Host "===================================="

$Results |
    Group-Object Status |
    Select-Object Name, Count |
    Format-Table -AutoSize

Write-Host "Report: $ReportPath" -ForegroundColor Green

if (-not $Apply) {
    Write-Host "PREVIEW ONLY. No membership changes made." `
        -ForegroundColor Yellow
}



Set-CalendarProcessing `
    -Identity "everglades@erock.com" `
    -AutomateProcessing AutoAccept `
    -AllBookInPolicy $false `
    -BookInPolicy "OwlRockSG20@erock.com" `
    -AllRequestInPolicy $true `
    -AllRequestOutOfPolicy $false `
    -ForwardRequestsToDelegates $true `
    -TentativePendingApproval $true

$Delegates = @(
    "Aimee Middleton"
    "Holli Evans"
    "Jessica Rohrbaugh"
    "Tiffany Amaya"
)

$Delegates | ForEach-Object {
    Get-Recipient -Identity $_ |
        Select-Object DisplayName, PrimarySmtpAddress
}

Set-CalendarProcessing `
    -Identity "everglades@erock.com" `
    -ResourceDelegates $Delegates

    Get-CalendarProcessing -Identity "everglades@erock.com" |
    Format-List AutomateProcessing,
                AllBookInPolicy,
                BookInPolicy,
                AllRequestInPolicy,
                AllRequestOutOfPolicy,
                ResourceDelegates,
                ForwardRequestsToDelegates,
                TentativePendingApproval

Get-Recipient -Identity "OwlRockSG@erock.com" |
    Format-List Name,DisplayName,PrimarySmtpAddress,RecipientTypeDetails,DistinguishedName

$Room = "everglades@erock.com"
$Group = Get-Recipient -Identity "owlrocksg@erock.com" -ErrorAction Stop

Set-CalendarProcessing `
    -Identity $Room `
    -BookInPolicy $Group.DistinguishedName `
    -ErrorAction Stop