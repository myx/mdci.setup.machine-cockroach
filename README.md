# setup.feature-cockroach

The generic half of a CockroachDB node: the `cockroach` pseudo-user, the pinned
release unpacked into `/opt/cockroach`, and the `cockroachdb` systemd unit.
of its own.

Writing `start.sh` and generating node and client certificates is the generic
node half, in `host/install/common-cockroach.2.node.txt`, driven by the per-host
`COCKROACH_NODE_NAME` and `COCKROACH_NODE_ADVERTISE_ADDRESS` plus the
cluster-wide values: `COCKROACH_JOIN_ADDRESSES`, `COCKROACH_HTTP_ADDRESS` and
`COCKROACH_CA_KEY_PATH`.

## Open dependency: the cluster CA

The CA private key is never carried in this tree. It is placed on each node out
of band at `COCKROACH_CA_KEY_PATH`, and the per-host script refuses to run
without it. The capability given up is unattended first-boot cluster join: a
node cannot complete its own certificate generation until the key is there.

