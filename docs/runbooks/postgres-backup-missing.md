# postgres-backup-missing

**Means:** no `uploaded to weekly` log line from the `ismd-pg-backup-<env>` job for Sunday's run (01:30 UTC). The rule is evaluated once a day and only fires on Mondays (UTC), so it sends one card per missed week and never a "resolved" card.

**Look first:**
1. `az containerapp job execution list -n ismd-pg-backup-<env> -g ismd-shared-<env> -o table`
2. Log Analytics: `ContainerAppConsoleLogs_CL | where ContainerGroupName_s startswith "ismd-pg-backup-<env>-" | project TimeGenerated, ContainerName_s, Log_s`
3. The `weekly` container in storage account `ismdpgbackup<env>`.

**Common causes:** `dump` container cannot log in (admin password rotated without a new job revision) or cannot read its Key Vault secrets; `upload` container fails (storage key rotated); job removed or its schedule changed.

**Resolve:** fix the cause, then `az containerapp job start -n ismd-pg-backup-<env> -g ismd-shared-<env>` and confirm today's blobs are in `weekly`.
