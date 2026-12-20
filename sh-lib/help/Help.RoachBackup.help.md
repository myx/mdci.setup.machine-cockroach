# RoachBackup

Runs `roach-backup` on every node the selector names, reports each result, and
posts the node-local backups to the write-only `setup.machine-mbak` instance
named by the selected projects' `deploy-mbak-target`. With no sink prescribed,
the node-local backups stay in place.
