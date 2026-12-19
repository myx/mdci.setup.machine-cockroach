#!/usr/bin/env bash
#
# setup.machine-cockroach carries the generic cockroach node half, the rig and
# at-instance commands, the sudoers allow and the monit check. This test pins the
# structural contract, not the live cluster.

set -u

packageRoot="$( cd "$( dirname "$0" )/.." && pwd )"
projectFile="$packageRoot/project.inf"
failCount=0

check() {
	if eval "$2" ; then
		echo "ok   $1"
	else
		echo "FAIL $1"
		failCount=$(( failCount + 1 ))
	fi
}

check "requires the ubuntu floor" 'grep -q "^[[:space:]]*standard/setup.machine-ubuntu" "$projectFile"'
check "requires the myx.common feature" 'grep -q "^[[:space:]]*standard/setup.feature-myx.common" "$projectFile"'
check "requires the monit feature" 'grep -q "^[[:space:]]*standard/setup.feature-monit" "$projectFile"'
check "declares the custom-commands path" 'grep -q "custom-commands-path:sh-scripts" "$projectFile"'
check "node name is ensured, never defaulted" 'grep -q "COCKROACH_NODE_NAME:ensure:" "$projectFile"'
check "advertise address is ensured" 'grep -q "COCKROACH_NODE_ADVERTISE_ADDRESS:ensure:" "$projectFile"'
check "join addresses are ensured" 'grep -q "COCKROACH_JOIN_ADDRESSES:ensure:" "$projectFile"'
check "the install fragment exists" '[ -f "$packageRoot/host/install/common-cockroach.0.install.txt" ]'
check "the CA fragment exists" '[ -f "$packageRoot/host/install/common-cockroach.1.ca.txt" ]'
check "the node fragment exists" '[ -f "$packageRoot/host/install/common-cockroach.2.node.txt" ]'
check "the restart fragment exists" '[ -f "$packageRoot/host/install/common-cockroach.restart.txt" ]'
check "the sudoers allow exists" '[ -f "$packageRoot/data/sudoers.d/cockroach" ]'
check "the monit check exists" '[ -f "$packageRoot/data/monit/monitrc-cockroach.conf" ]'
check "the drain command exists" '[ -f "$packageRoot/data/os-commands/roach-drain" ]'
check "the verify command exists" '[ -f "$packageRoot/data/os-commands/roach-verify" ]'
check "the backup command exists" '[ -f "$packageRoot/data/os-commands/roach-backup" ]'
check "the sql command exists" '[ -f "$packageRoot/data/os-commands/roach-sql" ]'
check "the node-ls command exists" '[ -f "$packageRoot/data/os-commands/roach-node-ls" ]'
check "the restart rig command exists" '[ -f "$packageRoot/sh-scripts/RoachRestart.fn.sh" ]'
check "the backup rig command exists" '[ -f "$packageRoot/sh-scripts/RoachBackup.fn.sh" ]'
check "the sql rig command exists" '[ -f "$packageRoot/sh-scripts/RoachSql.fn.sh" ]'
check "the node-ls rig command exists" '[ -f "$packageRoot/sh-scripts/RoachNodeLs.fn.sh" ]'

installLine="$( grep -n 'common-cockroach.0.install.txt' "$projectFile" | head -1 | cut -d: -f1 )"
caLine="$( grep -n 'common-cockroach.1.ca.txt' "$projectFile" | head -1 | cut -d: -f1 )"
nodeLine="$( grep -n 'common-cockroach.2.node.txt' "$projectFile" | head -1 | cut -d: -f1 )"
restartLine="$( grep -n 'common-cockroach.restart.txt' "$projectFile" | head -1 | cut -d: -f1 )"
check "fragments run in order: install, ca, node, restart" '[ -n "$installLine" ] && [ -n "$caLine" ] && [ -n "$nodeLine" ] && [ -n "$restartLine" ] && [ "$installLine" -lt "$caLine" ] && [ "$caLine" -lt "$nodeLine" ] && [ "$nodeLine" -lt "$restartLine" ]'

for frag in common-cockroach.0.install.txt common-cockroach.1.ca.txt common-cockroach.2.node.txt common-cockroach.restart.txt ; do
	check "$frag parses under sh" "sh -n '$packageRoot/host/install/$frag'"
done

for cmd in roach-status roach-node-ls roach-sql roach-drain roach-stop roach-start roach-restart roach-verify roach-maintenance roach-backup roach-restore ; do
	check "$cmd parses under sh" "sh -n '$packageRoot/data/os-commands/$cmd'"
done

echo "$failCount failed"
[ "$failCount" = 0 ]
