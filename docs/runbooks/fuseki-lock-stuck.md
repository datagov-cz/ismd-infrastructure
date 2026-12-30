# fuseki-lock-stuck

**Trigger**: Fuseki logs `Failed to get a lock` or `fuseki-entrypoint: state=failed` in three
consecutive 5-min windows (15+ min). Sev1.

**What it means**: a Fuseki replica can't open the TDB2 dataset because another one holds the lock.
Usually a rollout: the new revision is waiting or crash-looping while the old one still runs. RDF
reads and writes may still go to the old revision, or fail if it has already been stopped.

**First look**:
1. Revisions and replicas:
   `az containerapp revision list -n ismd-tool-fuseki-<env> -g ismd-tool-<env> --query "[].{n:name,active:properties.active,rep:properties.replicas,health:properties.healthState}" -o table`
2. Probe settings: are they on port 3031 (`tool_fuseki_lock_handover = true`) or on `/$/ping` (3030)?
3. The newest replica's log: `state=waiting-lock` lines (handover waiting), `state=failed` (it gave
   up), or plain `Failed to get a lock` with restarts (no handover: deadlock).

**Common causes**:
- **Rollout without the handover** (probes still on `/$/ping`, or an image without
  `fuseki-supervise.sh`): the classic deadlock. The old revision serves, the new one never becomes
  ready.
- **Two active revisions** after a manual fix: `az containerapp update` can reactivate a revision
  that was just deactivated.
- **Lock not released**: the old replica was stopped but the share still holds the lock longer than
  `FUSEKI_LOCK_WAIT_SECONDS`.

**Resolution**:
- Deadlock: tell colleagues, deactivate the **old** revision
  (`az containerapp revision deactivate --revision <old> -n ismd-tool-fuseki-<env> -g ismd-tool-<env>`),
  then wait 1-4 min for the lock to free and confirm one healthy replica.
- Afterwards check that only one revision is active and has one replica.
- Never delete `tdb.lock` or Lucene's `write.lock` on the share: two Fusekis writing at once corrupt
  the dataset.
