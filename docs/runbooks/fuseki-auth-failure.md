# fuseki-auth-failure

**Trigger**: a tool backend log line `Fuseki HTTP error (status 401)` in a 10-min window. Sev1.

**What it means**: Fuseki rejected the backend's credential. The backend and Fuseki are both up and
probes are green (`/$/ping` is anonymous), but every RDF read and write fails. Outbox rows may go
`FAILED` and stay blocked until an admin retry.

**First look**:
1. Revisions of both apps: did one get a new revision recently and the other not?
   `az containerapp revision list -n ismd-tool-backend-<env> -g ismd-tool-<env> -o table`
   (same for `ismd-tool-fuseki-<env>`).
2. Secret versions: has `fuseki-password` in `ismd-kv-<env>` changed since those revisions?
   `az keyvault secret list-versions --vault-name ismd-kv-<env> -n fuseki-password --query "[].{v:id,updated:attributes.updated}" -o table`
3. The backend's env: is `FUSEKI_USERNAME` set, and does it match Fuseki's? (Names only, never values.)

**Common causes**:
- **Half-done rotation**: Key Vault references resolve when a revision is created, and a restart
  keeps the old value. One app got a new revision, the other didn't.
- **Backend without credentials** while Fuseki enforces (wrong order, or the tfvars pointer cleared).
- **Someone else probing Fuseki** doesn't trigger this: only backend calls are logged.

**Resolution**:
- Give the app on the old value a new revision so both resolve the current secret version (see the
  rotation procedure). Fuseki: deactivate its old revision first (TDB2 lock).
- If urgent, set `tool_fuseki_auth_enforced = false` and apply: Fuseki goes open again, the backend's
  credentials are harmless.
- Afterwards, check for `FAILED` outbox rows and retry them (`docs/PG_TDB2_CONSISTENCY.md` in
  ismd-tool-backend).
