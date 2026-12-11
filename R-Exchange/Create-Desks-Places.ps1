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
#>

# Connect and discover location
Install-Module MicrosoftPlaces -Scope CurrentUser

Import-Module MicrosoftPlaces
Connect-MicrosoftPlaces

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

# Create test desk
# Assumes $floor contains the verified floor 19 object
$floor = Get-PlaceV3 -AncestorId $building.PlaceId |
    Where-Object DisplayName -eq "19th Floor"

$section = New-Place `
    -Type Section `
    -DisplayName "Room 0000" `
    -ParentId $floor.PlaceId

$desk = New-Place `
    -Type Desk `
    -DisplayName "Test Desk" `
    -ParentId $section.PlaceId `
    -Mode @{Name = "Reservable"}

$desk | Format-List *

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