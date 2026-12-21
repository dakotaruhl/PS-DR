<#
Property	Value
Name	Test Desk
Building	Post Oak 3
Floor	19
Section	Room 0000
Resource type	Desk
Booking mode	Reservable
Mailbox	Automatically provisioned
Availability	Bookable in advance

Explicit load of MSAL 
# Locate the DLL
$nativeDll = "$HOME\LocalModules\Microsoft.Graph.Authentication\2.42.0\Dependencies\msalruntime.dll"

# Verify it exists
if (-not (Test-Path $nativeDll)) {
    throw "DLL not found: $nativeDll"
}

# Explicitly load the DLL
$handle = [System.Runtime.InteropServices.NativeLibrary]::Load($nativeDll)

Write-Host "DLL loaded successfully: $handle" -ForegroundColor Green

# Import MicrosoftPlaces
Import-Module MicrosoftPlaces -RequiredVersion 2.1.13 -ErrorAction Stop

# Connect
Connect-MicrosoftPlaces
#>

# Connect and discover location
Install-Module MicrosoftPlaces -Scope CurrentUser

Import-Module MicrosoftPlaces
Connect-LocalMicrosoftPlaces

# Find the building
Get-PlaceV3 -Type Building |
    Format-Table DisplayName, PlaceId

# Find floor 19 and existing sections
$building = Get-PlaceV3 -Type Building |
    Where-Object DisplayName -eq "Post Oak 3"

if ($building) {
    Get-PlaceV3 -AncestorId $building.PlaceId |
        Format-Table DisplayName, Type, PlaceId, ParentId
}

# Create desk
# Assumes $floor contains the verified floor 19 object
$floor = Get-PlaceV3 -AncestorId $building.PlaceId |
    Where-Object DisplayName -eq "19th Floor"

$section = New-Place `
    -Type Section `
    -DisplayName "Visitor Area" `
    -ParentId $floor.PlaceId

$desk = New-Place `
    -Type Desk `
    -DisplayName "Visitor 2" `
    -ParentId $section.PlaceId `
    -Mode @{Name = "Reservable"}

$desk | Format-List *

# Remove desk 
Remove-Place -Identity "4212728f-7a5e-44e1-9a6e-6413b76e001e"
Remove-Place -Identity "d07bcc54-02c3-4847-a3a2-992f2a5eb0d7"

###############################
# Map Correlation
###############################
$path = "C:\Users\DakotaRuhl\OneDrive - Enchanted Rock\Projects\Exchange"

# Inspect Files
$MapPath = "$path\Hyperion_IMDF.zip"

Add-Type -AssemblyName System.IO.Compression

$Zip = [System.IO.Compression.ZipFile]::OpenRead($MapPath)

try {
    $Zip.Entries |
        Select-Object FullName, Length |
        Format-Table -AutoSize
}
finally {
    $Zip.Dispose()
}

## Validate JSON
$MapPath = "$path\Hyperion_IMDF.zip"

$RequiredFiles = @(
    "building.geojson"
    "footprint.geojson"
    "level.geojson"
    "unit.geojson"
)

Add-Type -AssemblyName System.IO.Compression

$Zip = [System.IO.Compression.ZipFile]::OpenRead($MapPath)

try {
    foreach ($File in $RequiredFiles) {

        $Entry = $Zip.GetEntry($File)

        if (-not $Entry) {
            Write-Host "FAIL: $File missing" -ForegroundColor Red
            continue
        }

        $Reader = [System.IO.StreamReader]::new($Entry.Open())

        try {
            $Json = $Reader.ReadToEnd() |
                ConvertFrom-Json -ErrorAction Stop

            if ($Json.type -ne "FeatureCollection") {
                throw "Invalid GeoJSON collection type"
            }

            if (@($Json.features).Count -eq 0) {
                throw "No map features found"
            }

            Write-Host "PASS: $File" -ForegroundColor Green
        }
        catch {
            Write-Host "FAIL: $File - $_" -ForegroundColor Red
        }
        finally {
            $Reader.Dispose()
        }
    }
}
finally {
    $Zip.Dispose()
}

## Import Map Correlations
Import-MapCorrelations -MapFilePath "$path\Hyperion_IMDF.zip"

Get-PlaceV3 -Type Building |
    Where-Object DisplayName -eq "Hyperion" |
    Format-List DisplayName,PlaceId

Get-PlaceV3 -Type Floor |
    Format-Table DisplayName,PlaceId,ParentId

# Complete the generated mapfeatures.csv with Hyperion PlaceIds.

Import-MapCorrelations `
  -MapFilePath "$path\Hyperion_IMDF.zip" `
  -CorrelationsFilePath "$path\mapfeatures.csv"

New-Map `
  -BuildingId "9ab8452b-b870-45dc-bbc8-ea58bb5797af" `
  -FilePath "$path\imdf_correlated.zip"

#Test the experience

# Post Oak 3
$group = Get-Recipient "roomcalendareditors@erock.com"

$groupId = $group.ExternalDirectoryObjectId

$tenantId = $env:AZURE_TENANT_ID

Set-PlacesSettings `
    -PlacesFinderEnabled "Default:false,OID:$groupId@$tenantId`:true"

Get-PlacesSettings -ReadFromPrimary |
    Format-List

$group = Get-Recipient "enterpriseautomations@erock.com"

$groupId = $group.ExternalDirectoryObjectId
$tenantId = $env:AZURE_TENANT_ID

$scope = "Default:false,OID:${groupId}@${tenantId}:true"

Set-PlacesSettings -EnableBuildings $scope

Set-PlacesSettings -PlacesFinderEnabled $scope

# testing why buildings don't show
Connect-MicrosoftPlaces

# Places Settings
Get-PlacesSettings -ReadFromPrimary |
    Where-Object Name -in @(
        "Places.EnableBuildings",
        "Places.PlacesFinderEnabled"
    ) |
    Format-List Name,ScopedValues

# Check Room Lists
Get-DistributionGroup -RecipientTypeDetails RoomList |
    Select-Object DisplayName,PrimarySmtpAddress

# Inspect room list membership
Get-DistributionGroup -RecipientTypeDetails RoomList |
    ForEach-Object {
        $roomList = $_

        Get-DistributionGroupMember -Identity $roomList.Identity |
            Select-Object @{
                Name = "RoomList"
                Expression = { $roomList.DisplayName }
            }, DisplayName, PrimarySmtpAddress
    } |
    Format-Table -AutoSize

# Room location metadata 
Get-Place -Identity "aspen@erock.com" |
    Format-List DisplayName,Building,City,Floor,FloorLabel,Capacity

# Verify building hierarchy
Get-PlaceV3 -Type Building |
    Format-Table DisplayName,PlaceId -AutoSize

# Inspect hypertion
Get-PlaceV3 -Identity "Hyperion" |
    Format-List *

# Verify rooms are associated 
Get-PlaceV3 -Type Room |
    Where-Object DisplayName -eq "Aspen" |
    Format-List *

# Verify that the Aspen room is correctly associated with its building and floor
Get-PlaceV3 -Identity "05d53884-9b71-4f38-9c96-6f08b0ae5abe" |
    Format-List DisplayName,Type,PlaceId,ParentId,Floor,FloorLabel

# Check the city mismatches 
Get-DistributionGroupMember -Identity "HyperionRooms@erock.com" |
    ForEach-Object {
        Get-Place -Identity $_.PrimarySmtpAddress
    } |
    Select-Object DisplayName,City,State,CountryOrRegion,Building |
    Format-Table -AutoSize

# Update for all rooms in hyp to Cypress
$rooms = Get-DistributionGroupMember -Identity "HyperionRooms@erock.com"

foreach ($room in $rooms) {
    Set-Place `
        -Identity $room.PrimarySmtpAddress `
        -City "Cypress" `
        -State "Texas" `
        -CountryOrRegion "US"

    Write-Host "Updated: $($room.DisplayName)"
}

# Verify
Get-DistributionGroupMember -Identity "HyperionRooms@erock.com" |
    ForEach-Object {
        Get-Place -Identity $_.PrimarySmtpAddress
    } |
    Select-Object DisplayName,City,State,CountryOrRegion,Building |
    Format-Table -AutoSize

# Audit rooms 
$roomLists = Get-DistributionGroup -RecipientTypeDetails RoomList

$report = foreach ($list in $roomLists) {

    $rooms = Get-DistributionGroupMember -Identity $list.Identity

    foreach ($room in $rooms) {

        $place = Get-Place -Identity $room.PrimarySmtpAddress

        [PSCustomObject]@{
            Room     = $room.DisplayName
            Email    = $room.PrimarySmtpAddress
            RoomList = $list.DisplayName
            Building = $place.Building
            City     = $place.City
            State    = $place.State
            Country  = $place.CountryOrRegion
            Floor    = $place.Floor
            FloorLabel = $place.FloorLabel
            Capacity = $place.Capacity
        }
    }
}

$report | Format-Table -AutoSize

$desk = "Visitor1096a7d751797016591006@erock.com"

Set-CalendarProcessing -Identity $desk `
    -AutomateProcessing AutoAccept `
    -AllBookInPolicy $false `
    -BookInPolicy "EmployeeServicesDeskBooking@erock.com" `
    -AllRequestInPolicy $true `
    -AllRequestOutOfPolicy $false `
    -ResourceDelegates "employeeservices@erock.com" `
    -ForwardRequestsToDelegates $true `
    -TentativePendingApproval $true

