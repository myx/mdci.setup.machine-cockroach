# RoachRestart

Gracefully restarts the cluster nodes the selector names. The default is
sequential: `roach-drain`, `roach-stop`, `roach-maintenance`, `roach-start`,
`roach-verify`, then the next node.

`--dbms-restart` only runs `roach-restart`, without drain or maintenance.
`--parallel` restarts every node at once and gathers the summaries.
