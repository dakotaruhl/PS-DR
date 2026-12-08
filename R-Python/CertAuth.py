# Make sure you have installed these packages 

pip install azure-identity azure-keyvault-secrets cryptography msal requests

# Sign in to Azure
az login

# Put this at the top of the notebook
import base64
import msal

from azure.identity import DefaultAzureCredential
from azure.keyvault.secrets import SecretClient
from cryptography.hazmat.primitives import hashes, serialization
from cryptography.hazmat.primitives.serialization import pkcs12


# ============================================================
# CONFIGURATION
# ============================================================

#Erock
TENANT_ID = "0bdf0e1f-a359-4b5c-9b79-9357e35ff8c6"
CLIENT_ID = "e3503880-5415-485c-8163-e6bde18d83b3"

#Granite
KEY_VAULT_URL = "https://granite-devops.vault.azure.net/"
CERTIFICATE_NAME = "Titan-SharePoint-SQL-Ingest-Priv"


# ============================================================
# KEY VAULT SECRET RETRIEVAL
#
# This is the only function that will substantially change
# when this notebook moves to Microsoft Fabric.
# ============================================================

def get_key_vault_secret():
    credential = DefaultAzureCredential()

    secret_client = SecretClient(
        vault_url=KEY_VAULT_URL,
        credential=credential
    )

    secret = secret_client.get_secret(CERTIFICATE_NAME)

    if not secret.value:
        raise RuntimeError(
            f"Could not retrieve '{CERTIFICATE_NAME}' from Key Vault."
        )

    return secret.value


# ============================================================
# CERTIFICATE
# ============================================================

def get_certificate():
    pfx_base64 = get_key_vault_secret()
    pfx_bytes = base64.b64decode(pfx_base64)

    private_key, certificate, _ = (
        pkcs12.load_key_and_certificates(
            pfx_bytes,
            password=None
        )
    )

    if private_key is None or certificate is None:
        raise RuntimeError(
            "Certificate or private key was not found in Key Vault."
        )

    private_key_pem = private_key.private_bytes(
        encoding=serialization.Encoding.PEM,
        format=serialization.PrivateFormat.PKCS8,
        encryption_algorithm=serialization.NoEncryption()
    ).decode("utf-8")

    certificate_pem = certificate.public_bytes(
        serialization.Encoding.PEM
    ).decode("utf-8")

    thumbprint = certificate.fingerprint(
        hashes.SHA1()
    ).hex().upper()

    return {
        "private_key": private_key_pem,
        "public_certificate": certificate_pem,
        "thumbprint": thumbprint
    }


# ============================================================
# MICROSOFT GRAPH AUTHENTICATION
# ============================================================

def get_graph_token():
    cert = get_certificate()

    app = msal.ConfidentialClientApplication(
        client_id=CLIENT_ID,
        authority=f"https://login.microsoftonline.com/{TENANT_ID}",
        client_credential={
            "private_key": cert["private_key"],
            "thumbprint": cert["thumbprint"],
            "public_certificate": cert["public_certificate"]
        }
    )

    result = app.acquire_token_for_client(
        scopes=["https://graph.microsoft.com/.default"]
    )

    if "access_token" not in result:
        raise RuntimeError(
            f"Graph authentication failed: "
            f"{result.get('error')} - "
            f"{result.get('error_description')}"
        )

    return result["access_token"]

# Test it
token = get_graph_token()

print("Graph authentication successful.")



#### MOVED TO FABRIC ####
# When you move to fabric replace this function: def get_key_vault_secret():
def get_key_vault_secret():
    return notebookutils.credentials.getSecret(
        KEY_VAULT_URL,
        CERTIFICATE_NAME
    )

