# setup.machine-cockroach

The generic half of a CockroachDB node: the `cockroach` pseudo-user, the pinned
release unpacked into `/opt/cockroach`, the `cockroachdb` systemd unit, and the
node's own start script and certificates.

Writing `start.sh` and generating node and client certificates is the generic
node half, in `host/install/common-cockroach.2.node.txt`, driven by the per-host
`COCKROACH_NODE_NAME` and `COCKROACH_NODE_ADVERTISE_ADDRESS` plus the
cluster-wide values: `COCKROACH_JOIN_ADDRESSES`, `COCKROACH_HTTP_ADDRESS` and
`COCKROACH_CA_KEY_PATH`.

An instance project keeps only its own per-host values: `COCKROACH_NODE_NAME`,
`COCKROACH_NODE_ADVERTISE_ADDRESS` and, on the first node,
`COCKROACH_CA_BOOTSTRAP:define:YES`. Every value that repeats across the cluster
is declared once, in the namespace layer (`setup.machine-cockroach-mel` in the
`mel` namespace), never copied into each instance project.

## Admin and ops commands

Two tiers. The at-instance commands (`data/os-commands/`) are the at-host
operations on one node. The rig commands (`sh-scripts/`) run from the deploy
client and span several nodes. They also involve services other than CockroachDB.

At-instance commands:

- `roach-status` — `cockroach node status`.
- `roach-node-ls` — `cockroach node ls` (the cluster membership).
- `roach-sql <args…>` — `cockroach sql`, the scripting entry point.
- `roach-drain` — `cockroach node drain` (graceful handoff).
- `roach-stop` / `roach-start` / `roach-restart` — the `cockroachdb` service.
- `roach-verify` — `node status` plus `SELECT 1`, the node's own health test.
- `roach-maintenance` — fs flush and stale-log truncation (explicit log rotation).
- `roach-backup <database> <backup-path>` — `cockroach backup DATABASE … INTO`.
- `roach-restore <database> <backup-path>` — `cockroach restore DATABASE … FROM`.

Rig commands:

- `RoachStatus <selector>` — `roach-status` on each node.
- `RoachNodeLs <selector>` — `roach-node-ls` on the first node.
- `RoachSql <selector> <sql>` — `roach-sql` on the first node.
- `RoachBackup <selector> <database> <backup-path>` — a multi-node stream backup,
  posted to the write-only `setup.machine-mbak` instance the selected projects
  prescribe as `deploy-mbak-target`. With no sink prescribed, the node-local
  backups stay in place.
- `RoachRestore <selector> <database> <backup-path>` — `roach-restore`.
- `RoachRestart <selector> [--dbms-restart] [--parallel] [--no-sleep]` — a
  graceful restart, node by node in sequence: `roach-drain`, `roach-stop`,
  `roach-maintenance`, `roach-start`, `roach-verify`, then the next node.
  `--parallel` runs all nodes at once and gathers the per-node logs into one
  summary. `--dbms-restart` restarts only the database.
- Each rig command sends its report as `DeployRouting.fn.sh` and
  `DeploySettings.fn.sh` do: a `Working at` header, the target list, the
  `⏳ sleeping` pause and `All done. Took: N seconds`.

`data/sudoers.d/cockroach` grants `mdci` the narrow `sudo -u cockroach` allow.
It names `node status`, `node ls`, `node drain`, `sql` and `backup`. `restore`
needs the password, since it is restore-over-live.

`data/monit/monitrc-cockroach.conf` is the monit check for the `cockroachdb`
process. `sh-test/RoachClusterCheck.test.sh` is the static contract check.

## The cluster CA

The CA private key is never carried in this tree. It is placed on each node out
of band at `COCKROACH_CA_KEY_PATH`, and the per-host script refuses to run
without it. The capability given up is unattended first-boot cluster join: a
node cannot complete its own certificate generation until the key is there.
