Get-DistributionGroup -RecipientTypeDetails RoomList -ResultSize Unlimited |
ForEach-Object {
    $roomList = $_
    
    Write-Host "`nRoom List: $($roomList.DisplayName)" -ForegroundColor Cyan
    Write-Host "Email: $($roomList.PrimarySmtpAddress)"
    Write-Host "Alias: $($roomList.Alias)"
    Write-Host "Managed By: $($roomList.ManagedBy)"
    Write-Host "Members:" -ForegroundColor Yellow

    Get-DistributionGroupMember -Identity $roomList.Identity -ResultSize Unlimited |
        Select-Object DisplayName, PrimarySmtpAddress
}



