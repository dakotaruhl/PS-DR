# Create the two resources (desks) in Exchange 

$desks = @(
    @{
        Name  = "Post Oak 3 Visitor 1"
        Alias = "postoak3visitor1"
        Email = "postoak3visitor1@erock.com"
    },
    @{
        Name  = "Post Oak 3 Visitor 2"
        Alias = "postoak3visitor2"
        Email = "postoak3visitor2@erock.com"
    }
)

foreach ($desk in $desks) {

    New-Mailbox -Room `
        -Name $desk.Name `
        -DisplayName $desk.Name `
        -Alias $desk.Alias `
        -PrimarySmtpAddress $desk.Email
}


# Configure calendar processing
foreach ($desk in $desks) {

    Set-CalendarProcessing -Identity $desk.Email `
        -AutomateProcessing AutoAccept `
        -AllBookInPolicy $true `
        -AllRequestInPolicy $false `
        -AllRequestOutOfPolicy $false `
        -AllowConflicts $false `
        -AllowRecurringMeetings $false `
        -BookingWindowInDays 30 `
        -MaximumDurationInMinutes 600 `
        -EnforceSchedulingHorizon $true `
        -ScheduleOnlyDuringWorkHours $false `
        -ProcessExternalMeetingMessages $false `
        -DeleteSubject $false `
        -AddOrganizerToSubject $false `
        -RemovePrivateProperty $false
}


# Set mailbox and room properties
foreach ($desk in $desks) {

    Set-Place -Identity $desk.Email `
        -Capacity 1
}


# Add them to Post Oak 3
Get-DistributionGroup -RecipientTypeDetails RoomList |
    Where-Object DisplayName -like "*Post Oak 3*" |
    Select-Object DisplayName,PrimarySmtpAddress

$roomList = "postoak3room@erock.com"

foreach ($desk in $desks) {
    Add-DistributionGroupMember `
        -Identity $roomList `
        -Member $desk.Email
}

# Verify
foreach ($desk in $desks) {

    Write-Host "`n$($desk.Name)" -ForegroundColor Cyan

    Get-Mailbox $desk.Email |
        Format-List DisplayName,PrimarySmtpAddress,RecipientTypeDetails

    Get-CalendarProcessing $desk.Email |
        Format-List AutomateProcessing,
                    AllBookInPolicy,
                    AllowConflicts,
                    AllowRecurringMeetings,
                    BookingWindowInDays,
                    MaximumDurationInMinutes
}