<#
  Creates the four Vine suite sections and one reservable desk pool per suite in Microsoft Places.
  Safe to re-run: anything that already exists (matched by name / alias) is skipped,
  and pool settings are simply applied again.

  Needs PowerShell 7.4+ with the MicrosoftPlaces and ExchangeOnlineManagement modules,
  run as an Exchange administrator (pools are workspace mailboxes, so Places admin alone is not enough).
      .\Vine-1-Create-Pools.ps1 -Preview     # show what would be created, change nothing
      .\Vine-1-Create-Pools.ps1              # create
#>
param([switch]$Preview)
$ErrorActionPreference = 'Stop'

$BuildingId = '53d6cfde-e8a5-49d3-9dac-e28a05dcb3d8'   # Vine
$Floors = @{
    'Ground'    = 'c1e21555-1ca5-4f38-b83d-3f39b6862641'
    '2nd Floor' = 'b31fb127-5b2b-47a5-ae3b-0d27f3411419'
}

# One pool per suite. The map uses the same pool and section names, so rename in both places or not at all.
# Capacity = number of yellow ("Available") desks drawn in that suite on the 11.23.26 floor map.
# CHECK THESE NUMBERS - change Capacity to the number of desks people may actually book.
#   Suite 200 includes 202, Suite 215 includes 217, Suite 101 includes 100/117/118/121.
$PoolMode = 'Reservable'
$Pools = @(
    @{ Name = 'VINE-Suite 140'; Alias = 'vine-suite140'; Section = 'Suite 140'; Floor = 'Ground';    Capacity = 5 }
    @{ Name = 'VINE-Suite 101'; Alias = 'vine-suite101'; Section = 'Suite 101'; Floor = 'Ground';    Capacity = 23 }
    @{ Name = 'VINE-Suite 200'; Alias = 'vine-suite200'; Section = 'Suite 200'; Floor = '2nd Floor'; Capacity = 4 }
    @{ Name = 'VINE-Suite 215'; Alias = 'vine-suite215'; Section = 'Suite 215'; Floor = '2nd Floor'; Capacity = 6 }
)

foreach ($m in 'MicrosoftPlaces', 'ExchangeOnlineManagement') {
    if (-not (Get-Module -ListAvailable $m)) { throw "The $m module is not installed. Run:  Install-Module $m -Scope CurrentUser" }
}
Import-Module MicrosoftPlaces
#Connect-MicrosoftPlaces
Connect-ExchangeOnline -ShowBanner:$false

# New-Place takes the name as -Name in Microsoft's examples and -DisplayName in the syntax block; use whichever exists.
$nameParam = if ((Get-Command New-Place).Parameters.ContainsKey('Name')) { 'Name' } else { 'DisplayName' }
$existing = @(Get-PlaceV3 -AncestorId $BuildingId)

function Get-OrCreateSection([string]$SectionName, [string]$FloorName) {
    $floorId = $Floors[$FloorName]
    $s = $existing | Where-Object { "$($_.Type)" -eq 'Section' -and $_.DisplayName -eq $SectionName } | Select-Object -First 1
    if ($s) { Write-Host "Section '$SectionName' already exists." -ForegroundColor DarkGray; return $s }
    if ($Preview) { Write-Host "[preview] would create section '$SectionName' on '$FloorName'" -ForegroundColor Cyan; return $null }
    $p = @{ $nameParam = $SectionName; Type = 'Section'; ParentId = $floorId }
    $s = New-Place @p
    Write-Host "Created section '$SectionName' on '$FloorName'" -ForegroundColor Green
    return $s
}

$pending = @()
foreach ($pool in $Pools) {
    $section = Get-OrCreateSection $pool.Section $pool.Floor
    $mbx = Get-Mailbox -Identity $pool.Alias -ErrorAction SilentlyContinue
    if ($Preview) {
        if ($mbx) { Write-Host "  [preview] pool '$($pool.Name)' mailbox exists; would set capacity $($pool.Capacity), $PoolMode" -ForegroundColor Cyan }
        else { Write-Host "  [preview] would create pool '$($pool.Name)' (alias $($pool.Alias), capacity $($pool.Capacity), $PoolMode)" -ForegroundColor Cyan }
        continue
    }
    if (-not $mbx) {
        $mbx = New-Mailbox -Room -Alias $pool.Alias -Name $pool.Name
        Set-Mailbox -Identity $mbx.ExchangeGuid.ToString() -Type Workspace
        Write-Host "  Created pool mailbox '$($pool.Name)' <$($mbx.PrimarySmtpAddress)>" -ForegroundColor Green
    }
    else {
        Write-Host "  Pool mailbox '$($pool.Name)' already exists." -ForegroundColor DarkGray
        if ("$($mbx.RecipientTypeDetails)" -ne 'WorkspaceMailbox' -and "$($mbx.ResourceType)" -ne 'Workspace') {
            Write-Warning "  '$($pool.Alias)' exists but is not a workspace mailbox ($($mbx.RecipientTypeDetails)). Skipping it."
            continue
        }
    }
    # A brand-new mailbox can take a little while before calendar settings can be written.
    $ok = $false
    foreach ($try in 1..6) {
        try { Set-CalendarProcessing -Identity $pool.Alias -AutomateProcessing AutoAccept -EnforceCapacity $true; $ok = $true; break }
        catch { Start-Sleep -Seconds 15 }
    }
    if (-not $ok) { Write-Warning "  Could not set calendar processing on '$($pool.Name)' yet." }

    # Link to the section and set capacity/mode. Places can take up to 24 hours to see a new workspace.
    try {
        Set-PlaceV3 -Identity "$($mbx.PrimarySmtpAddress)" -ParentId $section.PlaceId -Capacity $pool.Capacity -Mode @{ Name = $PoolMode }
        Write-Host "  Pool '$($pool.Name)': capacity $($pool.Capacity), $PoolMode, under '$($pool.Section)'" -ForegroundColor Green
    }
    catch {
        $pending += $pool.Name
        Write-Warning "  Places does not know '$($pool.Name)' yet ($($_.Exception.Message))."
    }
    if (-not $ok) { $pending += $pool.Name }
}

if ($Preview) { Write-Host "`nPreview only - nothing was changed." -ForegroundColor Yellow; return }

if ($pending) {
    Write-Warning "Not finished for: $(($pending | Select-Object -Unique) -join ', '). New workspaces can take up to 24 hours to reach Places - re-run this script later; it only fills in what is missing."
}
Write-Host "`nSections and pools now in Vine:"
Get-PlaceV3 -AncestorId $BuildingId |
    Where-Object { "$($_.Type)" -notin 'Building', 'Floor', 'Room' } |
    Sort-Object Type, DisplayName |
    Format-Table DisplayName, Type, Capacity, Mode, PlaceId -AutoSize
