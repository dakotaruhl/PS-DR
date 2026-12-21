#Requires -Version 7.0

<#
.SYNOPSIS
    Validates Exchange room-list membership against
    the Microsoft Places hierarchy.

.DESCRIPTION
    Read-only validation.

    Checks:
    - Room-list building against actual Places building
    - Room ParentId
    - Floor and section hierarchy
    - Floor number consistency
    - Exchange building metadata
    - Missing or invalid hierarchy relationships

    Does not modify any configuration.
#>

$ErrorActionPreference = "Stop"

# ============================================================
# CONFIGURATION
# ============================================================

$RoomListMapping = [ordered]@{
    "VineRooms@erock.com"     = "Vine"
    "TitanRooms@erock.com"    = "Titan"
    "StocktonRooms@erock.com" = "Stockton"
    "HyperionRooms@erock.com" = "Hyperion"
    "postoak3rooms@erock.com" = "Post Oak 3"
}

$ExcludedRooms = @(
    "caoffice@erock.com"
    "jcoffice@erock.com"
    "pfoffice@erock.com"
)

# ============================================================
# DISCOVER BUILDINGS
# ============================================================

$Buildings = @(
    Get-PlaceV3 -Type Building -ErrorAction Stop
)

$BuildingById = @{}

foreach ($building in $Buildings) {
    $BuildingById[[string]$building.PlaceId] = $building
}

# Cache Places objects to reduce repeated lookups.
$PlaceCache = @{}

function Get-CachedPlace {

    param(
        [Parameter(Mandatory)]
        [string]$Identity
    )

    if (-not $PlaceCache.ContainsKey($Identity)) {

        $PlaceCache[$Identity] = Get-PlaceV3 `
            -Identity $Identity `
            -ErrorAction Stop
    }

    return $PlaceCache[$Identity]
}

# ============================================================
# VALIDATE ROOM HIERARCHY
# ============================================================

$Results = [System.Collections.Generic.List[object]]::new()

foreach ($roomListEmail in $RoomListMapping.Keys) {

    $expectedBuilding = $RoomListMapping[$roomListEmail]

    Write-Host "Checking $roomListEmail..." `
        -ForegroundColor Cyan

    $rooms = @(
        Get-DistributionGroupMember `
            -Identity $roomListEmail `
            -ResultSize Unlimited `
            -ErrorAction Stop
    )

    foreach ($room in $rooms) {

        $email = $room.PrimarySmtpAddress.ToString().ToLowerInvariant()

        if ($email -in $ExcludedRooms) {
            continue
        }

        $actualBuilding = $null
        $floorName = $null
        $floorId = $null
        $exchangeBuilding = $null
        $exchangeFloor = $null
        $status = "OK"
        $issues = [System.Collections.Generic.List[string]]::new()

        try {

            $place = Get-CachedPlace -Identity $email
            $exchange = Get-Place -Identity $email -ErrorAction Stop

            $exchangeBuilding = $exchange.Building
            $exchangeFloor = $exchange.Floor

            if (-not $place.ParentId) {
                throw "Room has no Places ParentId."
            }

            # Traverse hierarchy until reaching a building.
            $currentId = [string]$place.ParentId

            $visitedIds = [System.Collections.Generic.HashSet[string]]::new()

            $depth = 0

            while ($currentId) {

                $depth++

                if ($depth -gt 10) {
                    throw "Hierarchy exceeds maximum depth."
                }

                if (-not $visitedIds.Add($currentId)) {
                    throw "Circular Places hierarchy detected."
                }

                $parent = Get-CachedPlace -Identity $currentId

                switch ([string]$parent.Type) {

                    "Floor" {

                        if ($floorId) {
                            throw "Multiple floor ancestors detected."
                        }

                        $floorId = $parent.PlaceId
                        $floorName = $parent.DisplayName
                    }

                    "Building" {

                        $actualBuilding = $parent.DisplayName

                        if (-not $BuildingById.ContainsKey(
                            [string]$parent.PlaceId
                        )) {
                            $issues.Add("Building missing from building inventory")
                        }

                        break
                    }

                    "Section" {
                        # Continue traversing.
                    }

                    default {
                        throw "Unexpected parent type: $($parent.Type)"
                    }
                }

                if ($parent.Type -eq "Building") {
                    break
                }

                $currentId = [string]$parent.ParentId
            }

            if (-not $actualBuilding) {
                $issues.Add("No building ancestor found")
            }

            if (-not $floorId) {
                $issues.Add("No floor ancestor found")
            }

            if (
                $actualBuilding -and
                $actualBuilding -ne $expectedBuilding
            ) {
                $issues.Add(
                    "Wrong Places building: $actualBuilding"
                )
            }

            if (
                $exchangeBuilding -ne $expectedBuilding
            ) {
                $issues.Add(
                    "Exchange building mismatch: $exchangeBuilding"
                )
            }

            # Compare floor labels when numeric floor is known.
            if ($floorName -and $null -ne $exchangeFloor) {

                $expectedFloorName = switch ([int]$exchangeFloor) {
                    1  { "Ground" }
                    2  { "2nd Floor" }
                    19 { "19th Floor" }
                    default { $null }
                }

                if (
                    $expectedFloorName -and
                    $floorName -ne $expectedFloorName
                ) {
                    $issues.Add(
                        "Floor mismatch: Places=$floorName; Exchange=$exchangeFloor"
                    )
                }
            }

            if ($issues.Count -gt 0) {
                $status = "REVIEW"
            }

        }
        catch {

            $status = "ERROR"
            $issues.Add($_.Exception.Message)
        }

        $Results.Add([PSCustomObject]@{
            Room = $room.DisplayName
            Email = $email
            ExpectedBuilding = $expectedBuilding
            PlacesBuilding = $actualBuilding
            PlacesFloor = $floorName
            PlacesFloorId = $floorId
            ExchangeBuilding = $exchangeBuilding
            ExchangeFloor = $exchangeFloor
            Status = $status
            Issues = ($issues -join "; ")
        })
    }
}

# ============================================================
# RESULTS
# ============================================================

Write-Host "`nValidation results:" -ForegroundColor Cyan

$Results |
    Sort-Object ExpectedBuilding,Room |
    Format-Table `
        Room,
        ExpectedBuilding,
        PlacesBuilding,
        PlacesFloor,
        ExchangeFloor,
        Status,
        Issues `
        -AutoSize -Wrap

Write-Host "`nSummary:" -ForegroundColor Cyan

$Results |
    Group-Object Status |
    Select-Object Name,Count |
    Format-Table -AutoSize

Write-Host "`nRooms requiring attention:" -ForegroundColor Yellow

$Results |
    Where-Object Status -ne "OK" |
    Format-Table `
        Room,
        Email,
        ExpectedBuilding,
        PlacesBuilding,
        PlacesFloor,
        Issues `
        -AutoSize -Wrap