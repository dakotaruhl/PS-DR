Connect-MgGraph `
        -TenantId $env:AZURE_TENANT_ID `
        -ClientId $env:AZURE_CLIENT_ID `
        -CertificateThumbprint $env:AZURE_CLIENT_CERTIFICATE_THUMBPRINT `
        -NoWelcome

# Set the application ID for the app authentication
$AppId = "e3503880-5415-485c-8163-e6bde18d83b3"

# Get site information for the Titan site
# Replace YOURTENANT with your actual tenant name in the URL
$Site = Invoke-MgGraphRequest `
    -Method GET `
    -Uri "https://graph.microsoft.com/v1.0/sites/enchantedrock.sharepoint.com:/sites/quality"

$Site.id

$SiteId = $Site.id

# Find library
$Lists = Invoke-MgGraphRequest `
    -Method GET `
    -Uri "https://graph.microsoft.com/v1.0/sites/$SiteId/lists"

$Lists.value | Select-Object id, displayName

# set library id 
$ListId = "b24508d3-31ff-47a6-980c-4d7554d0ad3d"

# Construct permission 
$Body = @{
    roles = @(
        "read"
    )
    grantedTo = @{
        application = @{
            id = $AppId
        }
    }
} | ConvertTo-Json -Depth 10

# Assign permission to the library
Invoke-MgGraphRequest `
    -Method POST `
    -Uri "https://graph.microsoft.com/v1.0/sites/$SiteId/lists/$ListId/permissions" `
    -Body $Body `
    -ContentType "application/json"

# Output the result of the permission assignment
$Permissions = Invoke-MgGraphRequest `
    -Method GET `
    -Uri "https://graph.microsoft.com/v1.0/sites/$SiteId/lists/$ListId/permissions"

$Permissions.value |
    ConvertTo-Json -Depth 10



## Notes
<#
## User create local cert
$CertName = "Titan-SharePoint-SQL-Ingest"

$Cert = New-SelfSignedCertificate `
    -Subject "CN=$CertName" `
    -CertStoreLocation "Cert:\CurrentUser\My" `
    -KeyExportPolicy Exportable `
    -KeySpec Signature `
    -KeyLength 2048 `
    -KeyAlgorithm RSA `
    -HashAlgorithm SHA256 `
    -NotAfter (Get-Date).AddYears(1)

## Export the certificate to a file (optional)
Export-Certificate `
    -Cert $Cert `
    -FilePath "$env:USERPROFILE\Desktop\$CertName.cer"

Upload that .cer to the Entra app registration.

## Import to AKV
$Password = Read-Host "Enter a temporary PFX password" -AsSecureString

Export-PfxCertificate `
    -Cert $Cert `
    -FilePath "C:\Users\DakotaRuhl\Downloads\Titan-SharePoint-SQL-Ingest.pfx" `
    -Password $Password


## Python example:
def get_credential():
    # Retrieve certificate/private key from Azure Key Vault
    ...

def get_graph_token():
    certificate = get_credential()

    # MSAL certificate authentication
    ...

def read_titan_library():
    token = get_graph_token()

    # Microsoft Graph calls
    ...

pip install azure-identity azure-keyvault-secrets msal

from azure.identity import DefaultAzureCredential
credential = DefaultAzureCredential()

credential = get_credential()
token = get_graph_token(credential)
data = read_titan_library(token)

## Locally:
get_credential()
    -> Windows certificate store

## Fabric:
get_credential()
    -> Azure Key Vault

notebookutils.credentials.getSecret(...)
# LOCAL

def get_credential():
    credential = DefaultAzureCredential()

    # Retrieve from Key Vault
    ...

# FABRIC

def get_credential():
    value = notebookutils.credentials.getSecret(
        "https://YOUR-VAULT.vault.azure.net/",
        "Titan-SharePoint-SQL-Ingest"
    )

    return value
#>

