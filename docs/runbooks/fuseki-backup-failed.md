# fuseki-backup-failed

**Means:** the `ismd-fuseki-backup-<env>` job (daily 01:30 UTC) logged a failure, or no run logged `uploaded to daily` or `skipped: Fuseki ping returned` in the last 26 hours. The rule runs once a day and never sends a "resolved" card. A skipped run (Fuseki not answering its ping, expected while dev is switched off) counts as fine.

**Look first:**
1. `az containerapp job execution list -n ismd-fuseki-backup-<env> -g ismd-tool-<env> -o table`
2. Log Analytics: `ContainerAppConsoleLogs_CL | where ContainerGroupName_s startswith "ismd-fuseki-backup-<env>-" | project TimeGenerated, ContainerName_s, Log_s`
3. The `daily` container in storage account `ismdfusekibackup<env>`.

**Common causes:** the Fuseki password was rotated without a new job revision (the dump gets 401, logged as `dump returned 401`); Fuseki unreachable or down while not switched off (`Fuseki ping returned ...`); empty dump (`dump is empty`); storage key rotated or blob already exists (`ERROR` from the upload); job removed or its schedule changed.

**Resolve:** fix the cause, then `az containerapp job start -n ismd-fuseki-backup-<env> -g ismd-tool-<env>` and confirm a new blob in `daily`. Never inspect the job's secrets.
