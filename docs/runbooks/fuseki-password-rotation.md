# Fuseki password: seed, rotate, roll back

> **Draft (2026-11-18), not yet rehearsed.** Rehearse on dev once Fuseki enforces its login there,
> then remove this note.

One shared basic-auth account per environment. User `ismd` (Terraform `fuseki_username`), password in
`ismd-kv-<env>/fuseki-password`. Read by the backend (`ismd-tool-backend-<env>-kv-<env>` identity)
and by Fuseki (`ismd-tool-fuseki-kv-<env>`). Both use versionless references.

**Key Vault references resolve when a revision is created.** A new secret version reaches neither app
until each gets a new revision. A restart keeps the old value.

Commands are WSL bash. None of them puts the value in an argument or prints it.

`az` in WSL is the Windows CLI, so it can't read Linux paths such as `<(...)` or `/tmp`. Values pass
through a short-lived file under `/mnt/c`, readable only by you, checked before the write and deleted after.

## Seed (first time per environment)

Before the apply that sets `tool_fuseki_password_kv_secret_id`. Set `ENV` first:

```bash
ENV=dev; f=/mnt/c/Users/$(cmd.exe /c 'echo %USERNAME%' 2>/dev/null | tr -d '\r')/AppData/Local/Temp/fuseki-pw-$$.txt; ( umask 077; openssl rand -hex 32 | tr -d '\n' > "$f" ); if [ "$(wc -c < "$f")" -eq 64 ]; then az keyvault secret set --vault-name "ismd-kv-$ENV" -n fuseki-password --file "$(wslpath -w "$f")" --query "{name:name,updated:attributes.updated}" -o tsv; else echo "generated value is not 64 chars, nothing written"; fi; rm -f "$f"
```

Check that the value is 64 characters with no trailing newline (the Fuseki image refuses anything outside
`A-Z a-z 0-9 _ -`):

```bash
az keyvault secret show --vault-name ismd-kv-<env> -n fuseki-password --query value -o tsv | tr -d '\n' | wc -c
```

Use a different value in each environment.

## Rotate

The mismatch window is the time between the two apps' new revisions, and every Fuseki call fails during it.
Fuseki needs a short outage anyway (TDB2 single-writer lock), so the backend's switch goes inside it:

1. Tell colleagues: Fuseki is down for a few minutes.
2. New version, same seed command as above.
3. Deactivate Fuseki's running revision. Its replica releases the TDB2 lock.
   ```bash
   az containerapp revision deactivate -n ismd-tool-fuseki-<env> -g ismd-tool-<env> --revision <current>
   ```
4. New backend revision. It resolves the new value now, and fails Fuseki calls only until step 5.
   ```bash
   az containerapp revision copy -n ismd-tool-backend-<env> -g ismd-tool-<env>
   ```
5. New Fuseki revision. Then **check that the revision deactivated in step 3 has stayed inactive**: an
   update can bring it back, and it retakes the lock.
   ```bash
   az containerapp revision copy -n ismd-tool-fuseki-<env> -g ismd-tool-<env>
   az containerapp revision list -n ismd-tool-fuseki-<env> -g ismd-tool-<env> --query "[].{name:name,active:properties.active,replicas:properties.replicas,health:properties.healthState}" -o table
   ```
   Exactly one active revision with one healthy replica.
6. Check:
   - `al-dia-fuseki-auth-failure-<env>` hasn't fired, or has resolved.
   - The backend can read and write through the UI.
   - No new `FAILED` outbox rows. If there are, retry them (`docs/PG_TDB2_CONSISTENCY.md` in ismd-tool-backend).

## Roll back

Put the previous version's value back as a new version, without displaying it, then repeat rotate steps 3 to 6:

```bash
az keyvault secret list-versions --vault-name ismd-kv-<env> -n fuseki-password --query "sort_by([], &attributes.created)[].{id:id,created:attributes.created}" -o table
```

```bash
ENV=dev; ID='<previous version id>'; f=/mnt/c/Users/$(cmd.exe /c 'echo %USERNAME%' 2>/dev/null | tr -d '\r')/AppData/Local/Temp/fuseki-pw-$$.txt; ( umask 077; az keyvault secret show --id "$ID" --query value -o tsv | tr -d '\r\n' > "$f" ); if [ "$(wc -c < "$f")" -eq 64 ]; then az keyvault secret set --vault-name "ismd-kv-$ENV" -n fuseki-password --file "$(wslpath -w "$f")" --query "{name:name,updated:attributes.updated}" -o tsv; else echo "previous value is not 64 chars, nothing written"; fi; rm -f "$f"
```

**Emergency, while Fuseki is enforcing:** set `tool_fuseki_auth_enforced = false` and apply. That's a
Fuseki revision (TDB2 lock), and afterwards Fuseki is open again. The backend's credentials do no harm
against an open Fuseki.
