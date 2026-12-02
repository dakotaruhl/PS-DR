$Thumbprint = "C47B91EB62634CA61FA8146DDA83B8BF605C0962"
$ClientID   = "ea2ca49b-d0df-4774-b611-86cf9dc9629f"
$TenantId = "0bdf0e1f-a359-4b5c-9b79-9357e35ff8c6"

# Connect to Microsoft Graph using the app registration credentials, if not already connected. For password expiration. 
$graphConnection = Get-MgContext -ErrorAction SilentlyContinue
if (-not $graphConnection) {
    Connect-MgGraph `
        -ClientId $ClientID `
        -TenantId $TenantId `
        -CertificateThumbprint $Thumbprint
}
else {
    Write-Host "Already connected to Microsoft Graph." -ForegroundColor Green
}

#Connect Exchange if not already connected
try {
    $Connection = Get-ConnectionInformation -ErrorAction SilentlyContinue

    if (-not $Connection -or $Connection.State -ne "Connected") {
        Connect-ExchangeOnline
    }
    else {
        Write-Host "Already connected to Exchange Online." -ForegroundColor Green
    }
}
catch {
    Connect-ExchangeOnline
}

#Get room info from Excel
$roomList = @()
$roomList = Import-Excel -Path ".\Input Data\RoomList.xlsx"
    
ForEach ($room in $roomList) {
    $RoomName = $room.RoomName.Trim()
    $RoomEmail = $room.RoomEmail.Trim()
    [int]$RoomCapacity = $room.RoomCapacity
    $RoomPassword = ConvertTo-SecureString -String $room.Password -AsPlainText -Force

    Write-Host "Preparing to create room mailbox: $RoomName ($RoomEmail) with capacity: $RoomCapacity" -ForegroundColor Yellow

    New-Mailbox -MicrosoftOnlineServicesID $RoomEmail `
                -Name $RoomName `
                -Room -EnableRoomMailboxAccount $true `
                -ResetPasswordOnNextLogon $false `
                -RoomMailboxPassword $RoomPassword | Out-Null

    Write-Host "Created room mailbox: $RoomName ($RoomEmail) with capacity: $RoomCapacity"

    # Wait for mailbox to be prepared 
    $Mailbox = $null
    for ($i = 1; $i -le 30; $i++) {
        $Mailbox = Get-EXOMailbox $RoomEmail -ErrorAction SilentlyContinue

        if ($Mailbox) {
            break
        }

        Start-Sleep -Seconds 5
    }

    if (-not $Mailbox) {
        throw "Mailbox failed to become available."
    }
    
    # Set place
    Set-Place $RoomEmail -CountryOrRegion "US" -State "Texas" -City "Houston" -Floor 1 -FloorLabel "Ground" -Capacity $RoomCapacity

    # Add to room list
    Add-DistributionGroupMember -Identity "Hyperion Rooms" -Member $RoomEmail

    # Set the Calendar Processing settings for the room mailbox
    Set-CalendarProcessing -Identity $RoomEmail `
        -AutomateProcessing AutoAccept `
        -AddOrganizerToSubject $false `
        -AllowRecurringMeetings $true `
        -DeleteAttachments $true `
        -DeleteComments $false `
        -DeleteSubject $false `
        -ProcessExternalMeetingMessages $true `
        -RemovePrivateProperty $false

    # Update to Central Time
    Set-MailboxCalendarConfiguration -Identity $RoomEmail -WorkingHoursTimeZone "Central Standard Time" `
        -WorkingHoursStartTime "00:00:00" -WorkingHoursEndTime "23:59:00" `
        -WorkDays AllDays

    # Set password to never expire for the room mailbox, remove change password flag
    Update-MgUser -UserId $RoomEmail -PasswordPolicies "DisablePasswordExpiration"

    # update a few attributes for the room mailbox
    Update-MgUser -UserId $RoomEmail `
        -OfficeLocation $room.location.trim() `
        -JobTitle "Teams Room" `
        -GivenName $RoomName `
        -Surname "Room" `
        -EmployeeID $room.employeeId.trim() `
        -UsageLocation "US"
}

<# 
## Hyp updates
$FormatEnumerationLimit=-1

Get-DistributionGroup -Identity "Vine Rooms"

Get-DistributionGroupMember -Identity "Vine Rooms"

$members = Get-DistributionGroupMember -Identity "Vine Rooms"
foreach ($member in $members) {
    $place = Get-Place -Identity $member.Name
    if ($place.Building -ne "Hyperion") {
        Write-Host "Updating building for $($member.Name) to Hyperion" -ForegroundColor Green
        Set-Place -Identity $member.Name -Building "Hyperion"
    }
    else {
        Write-Host "$($member.Name) is already set to building Hyperion" -ForegroundColor Yellow
    }
}
$members



## Vine Updates
Add-DistributionGroup
$FormatEnumerationLimit=-1

Get-DistributionGroup -Identity "Vine Rooms"

Get-DistributionGroupMember -Identity "Vine Rooms"

$members = Get-DistributionGroupMember -Identity "Vine Rooms"
$member = $members[0]
foreach ($member in $members) {
    $place = Get-Place -Identity $member.Name
    if ($place.Building -ne "Vine") {
        Write-Host "Updating building for $($member.Name) to Vine" -ForegroundColor Green
        Set-Place -Identity $member.Name -Building "Vine"
    }
    else {
        Write-Host "$($member.Name) is already set to building Vine" -ForegroundColor Yellow
    }
}
$members

$firstfloor = @("Big Bend", "Castle Rock", "Death Valley", "Rocky Mountain", 
                "Red Rock", "Basaltic Prism", "El Captain", "Los Arcos", 
                "Plymouth Rock", "Eagle Rock", "Owl Rock", "Mount Rushmore")
$secondfloor = @("Grand Canyon", "Yellowstone", "Beacon Rock", "Granite2")
$firstfloorrooms = Get-DistributionGroupMember -Identity "Vine Rooms" | Where-Object { $firstfloor -contains $_.Name }
$secondfloorrooms = Get-DistributionGroupMember -Identity "Vine Rooms" | Where-Object { $secondfloor -contains $_.Name }

$Quiet = Get-CalendarProcessing quietspace@erock.com
$Aspen = Get-CalendarProcessing aspen@erock.com

$Quiet.PSObject.Properties.Name |
    ForEach-Object {
        $Property = $_

        [PSCustomObject]@{
            Property   = $Property
            QuietSpace = $Quiet.$Property
            Aspen      = $Aspen.$Property
        }
    } |
    Where-Object { $_.QuietSpace -ne $_.Aspen } |
    Format-Table -AutoSize

Connect-ExchangeOnline
Set-CalendarProcessing -Identity "quietspace@erock.com" `
        -AutomateProcessing AutoAccept `
        -AddOrganizerToSubject $false `
        -AllowRecurringMeetings $true `
        -DeleteAttachments $true `
        -DeleteComments $false `
        -DeleteSubject $false `
        -RemovePrivateProperty $false

## Swing Space Updates

# Connect to Microsoft Graph using the app registration credentials, if not already connected. For password expiration. 
$graphConnection = Get-MgContext -ErrorAction SilentlyContinue
if (-not $graphConnection) {
    Connect-MgGraph `
        -ClientId $env:AZURE_CLIENT_ID `
        -TenantId $env:AZURE_TENANT_DOMAIN `
        -CertificateThumbprint $env:AZURE_CLIENT_CERTIFICATE_THUMBPRINT
}
else {
    Write-Host "Already connected to Microsoft Graph." -ForegroundColor Green
}

#Connect Exchange if not already connected
try {
    $Connection = Get-ConnectionInformation -ErrorAction SilentlyContinue

    if (-not $Connection -or $Connection.State -ne "Connected") {
        Connect-ExchangeOnline -CertificateThumbprint $env:AZURE_CLIENT_CERTIFICATE_THUMBPRINT  -AppId $env:AZURE_CLIENT_ID -Organization $env:AZURE_TENANT_DOMAIN
    }
    else {
        Write-Host "Already connected to Exchange Online." -ForegroundColor Green
    }
}
catch {
    Connect-ExchangeOnline -CertificateThumbprint $env:AZURE_CLIENT_CERTIFICATE_THUMBPRINT  -AppId $env:AZURE_CLIENT_ID -Organization $env:AZURE_TENANT_DOMAIN
}

$RoomListName = "Swing Space Rooms"
$BuildingName = "Swing Space"

$Rooms = @(
    @{
        Name  = "Acadia"
        Email = "acadia@erock.com"
    },
    @{
        Name  = "Everglades"
        Email = "everglades@erock.com"
    },
    @{
        Name  = "Sequoia"
        Email = "sequoia@erock.com"
    }
)

# ------------------------------------------------------------
# Create the three room mailboxes
# ------------------------------------------------------------

foreach ($Room in $Rooms) {

    $ExistingRoom = Get-Mailbox `
        -Identity $Room.Email `
        -ErrorAction SilentlyContinue

    if (-not $ExistingRoom) {

        Write-Host "Creating room mailbox: $($Room.Name)" `
            -ForegroundColor Green

        New-Mailbox `
            -Name $Room.Name `
            -DisplayName $Room.Name `
            -Alias ($Room.Email.Split("@")[0]) `
            -PrimarySmtpAddress $Room.Email `
            -Room
    }
    else {

        Write-Host "$($Room.Name) already exists. Skipping mailbox creation." `
            -ForegroundColor Yellow
    }
}

# ------------------------------------------------------------
# Create the Swing Space Room List
# ------------------------------------------------------------

$ExistingRoomList = Get-DistributionGroup `
    -Identity $RoomListName `
    -ErrorAction SilentlyContinue

if (-not $ExistingRoomList) {

    Write-Host "Creating Room List: $RoomListName" `
        -ForegroundColor Green

    New-DistributionGroup `
        -Name $RoomListName `
        -primarysmtpaddress "$RoomListName@erock.com" `
        -RoomList
}
else {

    Write-Host "$RoomListName already exists." `
        -ForegroundColor Yellow
}

# ------------------------------------------------------------
# Add the rooms to the Room List
# ------------------------------------------------------------

$ExistingMembers = @(
    Get-DistributionGroupMember `
        -Identity $RoomListName |
        Select-Object -ExpandProperty PrimarySmtpAddress
)

foreach ($Room in $Rooms) {

    if ($Room.Email -notin $ExistingMembers) {

        Write-Host "Adding $($Room.Name) to $RoomListName" `
            -ForegroundColor Green

        Add-DistributionGroupMember `
            -Identity $RoomListName `
            -Member $Room.Email
    }
    else {

        Write-Host "$($Room.Name) is already in $RoomListName" `
            -ForegroundColor Yellow
    }
}

# ------------------------------------------------------------
# Set the Building property
# ------------------------------------------------------------

foreach ($Room in $Rooms) {

    $Place = Get-Place -Identity $Room.Email

    if ($Place.Building -ne $BuildingName) {

        Write-Host "Setting $($Room.Name) building to $BuildingName" `
            -ForegroundColor Green

        Set-Place `
            -Identity $Room.Email `
            -Building $BuildingName
    }
    else {

        Write-Host "$($Room.Name) is already assigned to $BuildingName" `
            -ForegroundColor Yellow
    }
}

# ------------------------------------------------------------
# Verification
# ------------------------------------------------------------

Write-Host "`n--- Room List ---" -ForegroundColor Cyan

Get-DistributionGroup -Identity $RoomListName |
    Format-List DisplayName,PrimarySmtpAddress,RecipientTypeDetails


Write-Host "`n--- Room List Members ---" -ForegroundColor Cyan

Get-DistributionGroupMember -Identity $RoomListName |
    Select-Object DisplayName,PrimarySmtpAddress


Write-Host "`n--- Place Configuration ---" -ForegroundColor Cyan

foreach ($Room in $Rooms) {

    Get-Place -Identity $Room.Email |
        Select-Object DisplayName,Building,Floor,Capacity
}
 #>