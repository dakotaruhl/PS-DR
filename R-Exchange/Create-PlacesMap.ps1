
$source = "$HOME\Downloads\mapfeatures.csv"
$output = "$HOME\Downloads\mapfeatures_correlated.csv"

$correlations = @{
    "Building|My Map" = @(
        "3f2d70e8-e0c3-4687-8550-5512c7b74e9e",
        "Post Oak 3",
        "Building"
    )
    "Level|19th Floor" = @(
        "b76a4845-f0b7-48bd-874a-f806f00b8051",
        "19th Floor",
        "Floor"
    )
    "Unit|Yosemite" = @(
        "fdc67e71-640b-43e5-9421-26d91a8b23b5",
        "Yosemite",
        "Room"
    )
    "Unit|Everglades" = @(
        "dc465d09-7bbb-473e-8774-658af2f1b6f9",
        "Everglades",
        "Room"
    )
    "Unit|JC Post Oak" = @(
        "e5db76c0-aca9-4103-9d22-7359729ed920",
        "JC Post Oak",
        "Room"
    )
    "Section|Visitor Area" = @(
        "88302d72-6a52-4035-9222-e2797243e0d0",
        "Visitor Area",
        "Section"
    )
    "Fixture|Visitor 1" = @(
        "f5213e16-eedd-4e37-a681-aa243472e6a4",
        "Visitor 1",
        "Desk"
    )
    "Fixture|Visitor 2" = @(
        "f2c48576-6db5-403d-b18b-47f85fbdcfaa",
        "Visitor 2",
        "Desk"
    )
}

$rows = @(Import-Csv -Path $source)

foreach ($row in $rows) {
    $key = "$($row.FeatureType)|$($row.FeatureName)"

    if ($correlations.ContainsKey($key)) {
        $values = $correlations[$key]

        $row.PlaceId = $values[0]
        $row.Name    = $values[1]
        $row.Type    = $values[2]
    }
}

# Verify each expected correlation appears exactly once
foreach ($key in $correlations.Keys) {
    $matchesFound = @(
        $rows | Where-Object {
            "$($_.FeatureType)|$($_.FeatureName)" -eq $key
        }
    )

    if ($matchesFound.Count -ne 1) {
        throw "Expected one map feature for '$key', found $($matchesFound.Count)."
    }
}

$rows |
    Export-Csv -Path $output -NoTypeInformation -Encoding utf8

Write-Host "Correlated CSV created: $output" -ForegroundColor Green