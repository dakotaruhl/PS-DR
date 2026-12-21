<#
  Creates the Hyperion sections, the three bookable flex-office desks and the three
  drop-in desk pools in Microsoft Places.
  Safe to re-run: anything that already exists (matched by name / alias) is skipped,
  and pool settings are simply applied again.

  Needs PowerShell 7.4+ with the MicrosoftPlaces and ExchangeOnlineManagement modules,
  run as an Exchange administrator (pools are workspace mailboxes, so Places admin alone is not enough).
      .\1-Create-Desks.ps1 -Preview     # show what would be created, change nothing
      .\1-Create-Desks.ps1              # create
#>
param([switch]$Preview)
$ErrorActionPreference = 'Stop'

$BuildingId = '9ab8452b-b870-45dc-bbc8-ea58bb5797af'   # Hyperion
$FloorId    = '05d53884-9b71-4f38-9c96-6f08b0ae5abe'   # Ground

# Individual desks (the three flex offices). The map uses the same names.
$DeskSection = 'Flex Offices'
$DeskMode    = 'Reservable'
$Desks       = 'HYP-Flex1', 'HYP-Flex2', 'HYP-Flex3'

# Drop-in desk pools on the open floor. Capacity = number of seats in the pool.
#   HYP-R&D Flex   : seats B-1, B-13, B-14, C-1, C-2
#   HYP-S Flex     : seats G-6, G-7
#   HYP-Flex Desks : seats G-3, G-4, G-5, G-8, G-9, G-10, G-11, G-12
$PoolSection = 'Open Floor Flex'
$PoolMode    = 'DropIn'
$Pools = @(
    @{ Name = 'HYP-R&D Flex';   Alias = 'hyp-rdflex';    Capacity = 5 }
    @{ Name = 'HYP-S Flex';     Alias = 'hyp-sflex';     Capacity = 2 }
    @{ Name = 'HYP-Flex Desks'; Alias = 'hyp-flexdesks'; Capacity = 8 }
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

function Get-OrCreateSection([string]$SectionName) {
    $s = $existing | Where-Object { "$($_.Type)" -eq 'Section' -and $_.DisplayName -eq $SectionName } | Select-Object -First 1
    if ($s) { Write-Host "Section '$SectionName' already exists." -ForegroundColor DarkGray; return $s }
    if ($Preview) { Write-Host "[preview] would create section '$SectionName'" -ForegroundColor Cyan; return $null }
    $p = @{ $nameParam = $SectionName; Type = 'Section'; ParentId = $FloorId }
    $s = New-Place @p
    Write-Host "Created section '$SectionName'" -ForegroundColor Green
    return $s
}

# ---- Individual desks ------------------------------------------------------------------------
$section = Get-OrCreateSection $DeskSection
foreach ($desk in $Desks) {
    if ($existing | Where-Object { "$($_.Type)" -eq 'Desk' -and $_.DisplayName -eq $desk }) {
        Write-Host "  Desk '$desk' already exists." -ForegroundColor DarkGray
    }
    elseif ($Preview) {
        Write-Host "  [preview] would create desk '$desk' ($DeskMode)" -ForegroundColor Cyan
    }
    else {
        $p = @{ $nameParam = $desk; Type = 'Desk'; ParentId = $section.PlaceId; Mode = @{ Name = $DeskMode } }
        New-Place @p | Out-Null
        Write-Host "  Created desk '$desk' ($DeskMode)" -ForegroundColor Green
    }
}

# ---- Desk pools (workspace mailboxes) -----------------------------------------------------------
$poolSec = Get-OrCreateSection $PoolSection
$pending = @()
foreach ($pool in $Pools) {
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
        Set-PlaceV3 -Identity "$($mbx.PrimarySmtpAddress)" -ParentId $poolSec.PlaceId -Capacity $pool.Capacity -Mode @{ Name = $PoolMode }
        Write-Host "  Pool '$($pool.Name)': capacity $($pool.Capacity), $PoolMode, under '$PoolSection'" -ForegroundColor Green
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
Write-Host "`nSections, desks and pools now in Hyperion:"
Get-PlaceV3 -AncestorId $BuildingId |
    Where-Object { "$($_.Type)" -notin 'Building', 'Floor', 'Room' } |
    Sort-Object Type, DisplayName |
    Format-Table DisplayName, Type, Capacity, Mode, PlaceId -AutoSize
