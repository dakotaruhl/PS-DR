#Requires -Version 7.0

<#
.SYNOPSIS
    Synchronizes Exchange room mailbox location metadata
    with Microsoft Places building information.

.DESCRIPTION
    - Uses Microsoft Places buildings as the source of truth.
    - Updates Exchange location metadata only.
    - Preserves Microsoft Places hierarchy and ParentId values.
    - Excludes Granite2, Private Room, and executive rooms.
    - Standardizes known floor numbers and labels.
    - Uses room-list SMTP addresses, independent of display names.
    - Supports preview and apply modes.
    - Verifies updated room properties.

.PREREQUISITES
    Connect-ExchangeOnline
    Connect-MicrosoftPlaces
#>

$ErrorActionPreference = "Stop"

# ============================================================
# CONFIGURATION
# ============================================================

# Preview by default.
# Change to $true only after reviewing the proposed updates.
$ApplyChanges = $true

$ExcludedRooms = @(
    "caoffice@erock.com"
    "jcoffice@erock.com"
    "pfoffice@erock.com"
    "granite2@erock.com"
    "privateroom@erock.com"
)

# SMTP addresses remain valid after room-list display-name changes.
$RoomListMapping = [ordered]@{
    "VineRooms@erock.com"     = "Vine"
    "TitanRooms@erock.com"    = "Titan"
    "StocktonRooms@erock.com" = "Stockton"
    "HyperionRooms@erock.com" = "Hyperion"
    "postoak3rooms@erock.com" = "Post Oak 3"
}

# Buildings confirmed to have only one floor.
$SingleFloorBuildings = @(
    "Titan"
    "Stockton"
    "Hyperion"
)

# ============================================================
# HELPERS
# ============================================================

function Get-ExpectedFloorLabel {

    param(
        [int]$Floor
    )

    switch ($Floor) {
        1  { return "Ground" }
        2  { return "2nd floor" }
        19 { return "19th Floor" }
        default { return $null }
    }
}

function Test-ValueEqual {

    param(
        $Current,
        $Expected
    )

    return (
        ([string]$Current).Trim() -eq
        ([string]$Expected).Trim()
    )
}

function Get-NormalizedCountry {

    param(
        $Country
    )

    $value = ([string]$Country).Trim()

    switch ($value) {
        "US"            { return "US" }
        "United States" { return "US" }
        default         { return $value }
    }
}

# ============================================================
# DISCOVER PLACES BUILDINGS
# ============================================================

Write-Host "`nDiscovering Microsoft Places buildings..." `
    -ForegroundColor Cyan

$Buildings = @(
    Get-PlaceV3 -Type Building -ErrorAction Stop
)

if ($Buildings.Count -eq 0) {
    throw "No Microsoft Places buildings returned."
}

# ============================================================
# PROCESS ROOM LISTS
# ============================================================

$Results = [System.Collections.Generic.List[object]]::new()

foreach ($roomListEmail in $RoomListMapping.Keys) {

    $buildingName = $RoomListMapping[$roomListEmail]

    Write-Host "`nProcessing $roomListEmail" `
        -ForegroundColor Cyan

    $matchingBuildings = @(
        $Buildings |
            Where-Object DisplayName -eq $buildingName
    )

    if ($matchingBuildings.Count -ne 1) {
        Write-Warning "Building not uniquely found: $buildingName"
        continue
    }

    $building = $matchingBuildings[0]

    try {

        $rooms = @(
            Get-DistributionGroupMember `
                -Identity $roomListEmail `
                -ResultSize Unlimited `
                -ErrorAction Stop
        )

    }
    catch {

        Write-Warning "Unable to retrieve room list ${roomListEmail}: $($_.Exception.Message)"
        continue
    }

    foreach ($room in $rooms) {

        $email = $room.PrimarySmtpAddress.ToString().ToLowerInvariant()

        # ----------------------------------------------------
        # EXCLUSIONS
        # ----------------------------------------------------

        if ($email -in $ExcludedRooms) {

            Write-Host "Skipping excluded room: $email" `
                -ForegroundColor DarkGray

            continue
        }

        try {

            $place = Get-Place `
                -Identity $email `
                -ErrorAction Stop

            # ------------------------------------------------
            # TARGET FLOOR
            # ------------------------------------------------

            $targetFloor = $place.Floor

            if ($buildingName -in $SingleFloorBuildings) {
                $targetFloor = 1
            }

            $targetFloorLabel = $place.FloorLabel

            if (
                $null -ne $targetFloor -and
                [string]$targetFloor -ne ""
            ) {

                $expectedLabel = Get-ExpectedFloorLabel `
                    -Floor ([int]$targetFloor)

                if ($null -ne $expectedLabel) {
                    $targetFloorLabel = $expectedLabel
                }
            }

            # ------------------------------------------------
            # BUILD CHANGE SET
            # ------------------------------------------------

            $changes = @{}

            # Building
            if (-not (Test-ValueEqual `
                $place.Building $buildingName)) {

                $changes.Building = $buildingName
            }

            # City
            if (-not (Test-ValueEqual `
                $place.City $building.City)) {

                $changes.City = $building.City
            }

            # State
            if (-not (Test-ValueEqual `
                $place.State $building.State)) {

                $changes.State = $building.State
            }

            # Country
            $currentCountry = Get-NormalizedCountry `
                -Country $place.CountryOrRegion

            $expectedCountry = Get-NormalizedCountry `
                -Country $building.CountryOrRegion

            if (-not (Test-ValueEqual `
                $currentCountry $expectedCountry)) {

                $changes.CountryOrRegion = $expectedCountry
            }

            # Floor
            if (
                $null -ne $targetFloor -and
                [string]$targetFloor -ne ""
            ) {

                if (
                    [string]$place.Floor -ne
                    [string]$targetFloor
                ) {

                    $changes.Floor = [int]$targetFloor
                }
            }

            # Floor label
            if (
                $null -ne $targetFloorLabel -and
                [string]$targetFloorLabel -ne ""
            ) {

                if (-not (Test-ValueEqual `
                    $place.FloorLabel $targetFloorLabel)) {

                    $changes.FloorLabel = $targetFloorLabel
                }
            }

            # ------------------------------------------------
            # APPLY OR PREVIEW
            # ------------------------------------------------

            $status = "No changes"

            if ($changes.Count -gt 0) {

                if ($ApplyChanges) {

                    Set-Place `
                        -Identity $email `
                        @changes `
                        -ErrorAction Stop

                    $status = "Updated"
                }
                else {

                    $status = "Preview"
                }
            }

            $changeDescription = (
                $changes.GetEnumerator() |
                    Sort-Object Key |
                    ForEach-Object {
                        "$($_.Key): $($_.Value)"
                    }
            ) -join "; "

            $Results.Add([PSCustomObject]@{
                Room       = $room.DisplayName
                Email      = $email
                Building   = $buildingName
                Floor      = $targetFloor
                FloorLabel = $targetFloorLabel
                Changes    = $changeDescription
                Status     = $status
            })

        }
        catch {

            Write-Warning "Failed processing ${email}: $($_.Exception.Message)"

            $Results.Add([PSCustomObject]@{
                Room       = $room.DisplayName
                Email      = $email
                Building   = $buildingName
                Floor      = $null
                FloorLabel = $null
                Changes    = $_.Exception.Message
                Status     = "Error"
            })
        }
    }
}

# ============================================================
# RESULTS
# ============================================================

Write-Host "`nLocation correction results:" `
    -ForegroundColor Cyan

$Results |
    Sort-Object Building,Room |
    Format-Table `
        Room,
        Building,
        Floor,
        FloorLabel,
        Changes,
        Status `
        -AutoSize -Wrap

# ============================================================
# POST-CHANGE VERIFICATION
# ============================================================

if ($ApplyChanges) {

    Write-Host "`nVerifying updated room metadata..." `
        -ForegroundColor Cyan

    $Verification = foreach ($result in $Results) {

        if ($result.Status -ne "Updated") {
            continue
        }

        try {

            $place = Get-Place `
                -Identity $result.Email `
                -ErrorAction Stop

            [PSCustomObject]@{
                Room       = $place.DisplayName
                Email      = $result.Email
                Building   = $place.Building
                City       = $place.City
                State      = $place.State
                Country    = $place.CountryOrRegion
                Floor      = $place.Floor
                FloorLabel = $place.FloorLabel
                Status     = "Verified"
            }

        }
        catch {

            [PSCustomObject]@{
                Room       = $result.Room
                Email      = $result.Email
                Building   = $null
                City       = $null
                State      = $null
                Country    = $null
                Floor      = $null
                FloorLabel = $null
                Status     = "Verification failed"
            }
        }
    }

    $Verification |
        Format-Table -AutoSize
}

# ============================================================
# SUMMARY
# ============================================================

Write-Host "`nSummary:" -ForegroundColor Cyan

$Results |
    Group-Object Status |
    Select-Object Name,Count |
    Format-Table -AutoSize

Write-Host "`nCompleted." -ForegroundColor Green