<#
  Correlates Vine-IMDF.zip with the Places directory and uploads it as the building map.

  Run Vine-1-Create-Pools.ps1 first so the sections and pools exist.
  Run in PowerShell 7.4+ as a Places or Exchange administrator, from the folder holding the zip:
      .\R-Exchange\Vine-2-Upload-Map.ps1 -NoUpload     # build and check the correlated zip only
      .\R-Exchange\Vine-2-Upload-Map.ps1               # ...then ask before replacing the map

  Map features are matched to Places by name: a room, desk pool or section on the map
  correlates to the place in Vine with the same DisplayName.
#>
param(
    [string]$Zip = (Join-Path $PSScriptRoot 'Vine-IMDF.zip'),
    [switch]$NoUpload
)
$ErrorActionPreference = 'Stop'
$BuildingId = '53d6cfde-e8a5-49d3-9dac-e28a05dcb3d8'   # Vine

# Everything that should end up correlated. Used only to report what was missed.
$Expected = @(
    'Vine', 'Ground', '2nd Floor',
    'Big Bend', 'Castlerock', 'Owl Rock', 'Eagle Rock', 'El Capitan', 'Los Arcos', 'Mount Rushmore',
    'Grand Canyon', 'YellowStone', 'Granite2', 'Beacon Rock',
    'Suite 140', 'Suite 101', 'Suite 200', 'Suite 215',
    'VINE-Suite 140', 'VINE-Suite 101', 'VINE-Suite 200', 'VINE-Suite 215'
)
# Which Places types each kind of map feature may correlate to.
$Compatible = @{
    building = 'Building'
    level    = 'Floor'
    unit     = 'Room', 'Workspace', 'Space', 'DeskPool'
    section  = 'Section'
    fixture  = 'Desk'
}

if (-not (Test-Path $Zip)) { throw "Map package not found: $Zip" }
$Zip = (Resolve-Path $Zip).Path
$workDir = Split-Path $Zip

Import-Module MicrosoftPlaces
#Connect-MicrosoftPlaces

# ---- 1. Places directory for the building -------------------------------------------------
$places = @(Get-PlaceV3 -AncestorId $BuildingId)
if (-not ($places | Where-Object { $_.PlaceId -eq $BuildingId })) {
    $places += Get-PlaceV3 -Identity $BuildingId
}
$building = $places | Where-Object { $_.PlaceId -eq $BuildingId } | Select-Object -First 1
Write-Host "Places directory: $($places.Count) places under '$($building.DisplayName)'."

# ---- 2. First pass: extract map features ---------------------------------------------------
Push-Location $workDir
try {
    $startedAt = Get-Date
    Remove-Item (Join-Path $workDir 'mapfeatures.csv'), (Join-Path $workDir 'imdf_correlated.zip') -ErrorAction SilentlyContinue
    Import-MapCorrelations -MapFilePath $Zip

    $csvPath = Get-ChildItem -Path $workDir, (Get-Location).Path, $HOME -Filter 'mapfeatures.csv' -File -ErrorAction SilentlyContinue |
        Where-Object LastWriteTime -ge $startedAt.AddSeconds(-5) | Sort-Object LastWriteTime -Descending | Select-Object -First 1 -ExpandProperty FullName
    if (-not $csvPath) { throw "Import-MapCorrelations ran but mapfeatures.csv was not found in $workDir. Check its output above for where it wrote the file." }
    Write-Host "Feature list: $csvPath"

    # ---- 3. Fill in the correlations by name ----------------------------------------------
    $rows = @(Import-Csv $csvPath)
    $headers = $rows[0].PSObject.Properties.Name
    $colId   = $headers | Where-Object { $_ -match '^Place_?Id$' } | Select-Object -First 1
    $colName = $headers | Where-Object { $_ -match '^(Place_?)?Name$' } | Select-Object -First 1
    $colType = $headers | Where-Object { $_ -match '^(Place_?)?Type$' } | Select-Object -First 1
    $fill = @($colId, $colName, $colType)
    # The column holding the map feature's own name is the one (other than the three above) that contains a known room.
    $colFeatName = $headers | Where-Object { $_ -notin $fill } | Where-Object { $h = $_; $rows | Where-Object { $_.$h -eq 'Big Bend' } } | Select-Object -First 1
    $colFeatType = $headers | Where-Object { $_ -notin $fill } | Where-Object { $h = $_; $rows | Where-Object { $_.$h -match '^(unit|fixture|level)$' } } | Select-Object -First 1
    if (-not ($colId -and $colName -and $colType -and $colFeatName)) {
        Write-Host "mapfeatures.csv columns: $($headers -join ', ')" -ForegroundColor Yellow
        throw "The layout of mapfeatures.csv is not what this script expects. Send the column list above (and a few rows) to Claude, or fill PlaceId/Name/Type by hand as in Microsoft's guide."
    }
    Write-Host "Columns - feature name: '$colFeatName', feature type: '$colFeatType', filling: $($fill -join ', ')"

    $matched = [System.Collections.Generic.List[string]]::new()
    foreach ($row in $rows) {
        $featName = $row.$colFeatName
        if ([string]::IsNullOrWhiteSpace($featName)) { continue }
        $candidates = @($places | Where-Object { $_.DisplayName -eq $featName })
        if ($colFeatType) {
            $allowed = $Compatible["$($row.$colFeatType)".ToLower()]
            if ($allowed) { $candidates = @($candidates | Where-Object { "$($_.Type)" -in $allowed }) }
        }
        if ($candidates.Count -eq 1) {
            $row.$colId   = $candidates[0].PlaceId
            $row.$colName = $candidates[0].DisplayName
            $row.$colType = "$($candidates[0].Type)"
            $matched.Add($featName)
        }
        elseif ($candidates.Count -gt 1) {
            Write-Warning "'$featName' matches $($candidates.Count) places - left uncorrelated."
        }
    }
    $rows | Export-Csv $csvPath -NoTypeInformation -Encoding utf8

    $missing = @($Expected | Where-Object { $_ -notin $matched })
    Write-Host "Correlated $($matched.Count) map features." -ForegroundColor Green
    if ($missing) {
        Write-Warning "Not correlated: $($missing -join ', ')"
        Write-Warning "These either do not exist in Places yet (run Vine-1-Create-Pools.ps1) or are named differently there."
        if ($missing | Where-Object { $_ -in 'Vine', 'Ground', '2nd Floor' }) {
            throw "The building and both floors must be correlated or the upload fails. Open $csvPath to see why they did not match."
        }
    }

    # ---- 4. Second pass: write the correlated package --------------------------------------
    $startedAt = Get-Date
    Import-MapCorrelations -MapFilePath $Zip -CorrelationsFilePath $csvPath
    $correlated = Get-ChildItem -Path $workDir, (Get-Location).Path, $HOME -Filter 'imdf_correlated.zip' -File -ErrorAction SilentlyContinue |
        Where-Object LastWriteTime -ge $startedAt.AddSeconds(-5) | Sort-Object LastWriteTime -Descending | Select-Object -First 1 -ExpandProperty FullName
    if (-not $correlated) { throw "imdf_correlated.zip was not produced. Check the Import-MapCorrelations output above." }
    Write-Host "Correlated package: $correlated" -ForegroundColor Green
}
finally { Pop-Location }

if ($NoUpload) { Write-Host "`n-NoUpload given: stopping before the upload." -ForegroundColor Yellow; return }

# ---- 5. Upload -------------------------------------------------------------------------------
$hasMap = "$($building.HasMap)" -eq 'True'
if ($hasMap) {
    Write-Host "`n'$($building.DisplayName)' already has a map. Places requires removing it before a new one can be uploaded." -ForegroundColor Yellow
    $answer = Read-Host "Type YES to delete the existing map and upload the new one"
}
else {
    $answer = Read-Host "`nType YES to upload the map to '$($building.DisplayName)'"
}
if ($answer -cne 'YES') { Write-Host "Nothing uploaded."; return }

if ($hasMap) {
    Remove-Map -BuildingId $BuildingId
    Write-Host "Existing map removed."
}
New-Map -BuildingId $BuildingId -FilePath $correlated
Write-Host "`nUploaded. New maps can take up to an hour to appear in Places." -ForegroundColor Green
