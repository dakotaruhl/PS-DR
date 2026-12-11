Connect-ExchangeOnline

Get-CalendarProcessing -Identity "Owl Rock" | Format-List AllowDistributionGroup,BookInPolicy,RequestInPolicy,RequestOutOfPolicy

Get-DistributionGroup -identity "/o=ExchangeLabs/ou=Exchange Administrative Group (FYDIBOHF23SPDLT)/cn=Recipients/cn=d72ddffa90cb4129afd36639e698c064-OwlRockSG20" | FL
Get-DistributionGroupMember -identity "/o=ExchangeLabs/ou=Exchange Administrative Group (FYDIBOHF23SPDLT)/cn=Recipients/cn=d72ddffa90cb4129afd36639e698c064-OwlRockSG20"


#access to room calendars
$calendarIdentity = "owlrock@enchantedrock.com:\Calendar"
$userIdentityAdd = "kparekh@enchantedrock.com"
$userIdentityRemove = "Nikole Elliott-Harvest"

Add-MailboxFolderPermission -Identity $calendarIdentity -User $userIdentityAdd -AccessRights editor
Get-MailboxFolderPermission -Identity $calendarIdentity | Format-Table User,AccessRights -AutoSize 
Remove-MailboxFolderPermission -Identity $calendarIdentity -User $userIdentityRemove

Get-FocusedInbox -Identity Jcarrington@enchantedrock.com
Set-FocusedInbox -Identity Jcarrington@enchantedrock.com -FocusedInboxOn $false



# Undo the changes
Set-CalendarProcessing -Identity "Everglades@erock.com" `
    -ResourceDelegates @() `
    -BookInPolicy @() `
    -AllBookInPolicy $true `
    -AllRequestInPolicy $false `
    -AllRequestOutOfPolicy $false


# Apply settings
Get-Recipient -Identity "yosemite@erock.com" |
    Format-List Name,DisplayName,Alias,PrimarySmtpAddress,EmailAddresses

Get-Recipient -ResultSize Unlimited |
    Where-Object {
        $_.Name -eq "Yosemite"
    } |
    Format-List Name,DisplayName,Alias,PrimarySmtpAddress,RecipientTypeDetails,DistinguishedName,Guid