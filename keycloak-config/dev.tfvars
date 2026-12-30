# DEV example. Copy to a real tfvars (gitignored) or pass via TF_VAR_ env.
# Secrets (keycloak_admin_password, smtp_password) should come from env or a
# secrets file, never committed.

keycloak_url      = "https://oha03.dia.gov.cz"
app_base_url      = "https://oha03.dia.gov.cz/popisujeme"
app_origin        = "https://oha03.dia.gov.cz"
local_dev_origins = ["http://localhost:3000"]

# keycloak_admin_user defaults to "admin"
# keycloak_admin_password = "..."   # prefer TF_VAR_keycloak_admin_password

# DEV-only: 24h sessions so a dev stays logged in across a full day of testing.
# Matches what was already set live. TEST/PROD keep the 10h default.
sso_session_idle_timeout = "24h"
sso_session_max_lifespan = "24h"

realm_display_name      = "Informační systém pro modelování dat"
realm_display_name_html = "Informační systém pro modelování dat"
login_theme             = "ismd"
supported_locales       = ["cs"]

# Registration / email — keep off until decided / SMTP live.
registration_allowed   = false
reset_password_allowed = false
verify_email           = false

# SMTP — flip on only after the supervisor delivers the ACS SMTP username/
# password (Layer A). Until then leave smtp_enabled = false.
smtp_enabled = false
# smtp_from     = "DoNotReply@<guid>.azurecomm.net"
# smtp_username = "ismd-acs.<entra-app-id>.<tenant-id>"   # via TF_VAR_
# smtp_password = "..."                                    # via TF_VAR_

# --- CAAIS (uses the TEST gateway; no separate CAAIS dev environment) ---
# Endpoints are known from the docs and safe to pre-fill.
caais_client_id         = "ISMD_dev" # the AIS shortcut ("zkratka") in CAAIS; not a secret
caais_authorization_url = "https://rest-openidconnectapi.caais-test-ext.gov.cz/oauth2/authorize"
caais_token_url         = "https://cert-openidconnectapi.caais-test-ext.gov.cz/oauth2/token"
caais_jwks_url          = "https://rest-openidconnectapi.caais-test-ext.gov.cz/oauth2/jwks"
caais_logout_url        = "https://rest-openidconnectapi.caais-test-ext.gov.cz/oauth2/endsession"
caais_user_info_url     = "https://rest-openidconnectapi.caais-test-ext.gov.cz/userinfo"
caais_issuer            = "https://rest-openidconnectapi.caais-test-ext.gov.cz/" # trailing slash is significant — must match the `iss` claim

# --- NIA (direct Národní bod registration; uses the TEST národní bod) ---
# Values taken from NIA's discovery document, which lives at a NON-STANDARD path:
#   https://tnia.identita.gov.cz/fpsts/oidc/openid-configuration
# (no .well-known). It supersedes the SeP handbook, which lists only 4 of the 6
# endpoints. Flip enable_nia to true once the "Unikátní URL" below is registered
# and TF_VAR_nia_client_secret is set. See NIA-INTEGRATION-REQUEST.md.
enable_nia            = false
nia_client_id         = "" # = "https://oha03.dia.gov.cz/popisujeme" once registered
nia_authorization_url = "https://tnia.identita.gov.cz/FPSTS/oidc/authorize"
nia_token_url         = "https://tnia.identita.gov.cz/FPSTS/oidc/token"
nia_logout_url        = "https://tnia.identita.gov.cz/FPSTS/oidc/endsession"
nia_user_info_url     = "https://tnia.identita.gov.cz/FPSTS/oidc/userinfo"
nia_jwks_url          = "https://tnia.identita.gov.cz/FPSTS/oidc/openid-configuration-jwks"
# A URN, not a URL — and the SAME on test and prod, so it cannot tell the two apart.
nia_issuer             = "urn:microsoft:cgg2010:fpsts"
nia_validate_signature = true
# "profile" is not a supported NIA scope. LoA is "loalow" — the least level that
# satisfies the service, decided 2026-09-07. It rides on the scope as the floor that
# no caller can forget; acr_values carries the same level from the frontend and is
# what NIA reads first. With no comparison scope, NIA defaults to loamin ("or better").
nia_default_scopes = "openid loalow"
# Same as test. Inert while enable_nia = false; they take effect IF NIA is ever
# registered on dev. nia-oidc needs the ismd-tool-keycloak image running first.
nia_provider_id      = "nia-oidc"
nia_requested_claims = ["PersonIdentifier", "CurrentGivenName", "CurrentFamilyName"]

# User profile — same as test. Email optional and hidden: neither IdP supplies one.
# Names optional: NIA releases them only with consent, and a citizen who consents to
# the identifier alone must get straight in. Username is read-only for users. See
# user_profile.tf.
manage_user_profile         = true
user_profile_email_required = false
user_profile_names_required = false

# Same lockdown as test: realm users get no account console (/realms/ismd/account)
# and no ismd admin console (/admin/ismd/console). Master admins still manage the
# realm from the master console. UUID is dev's own security-admin-console client,
# read live 2026-10-19.
account_console_enabled         = false
disable_realm_admin_console     = true
realm_admin_console_client_uuid = "9531a62a-2164-4fbc-a64b-f3893c313572"
