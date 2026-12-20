#!/usr/bin/env bash
## Multi-node cockroach backup: run roach-backup on each node a selector names and report each result.
## Takes: <project-selector> <database> <backup-path> [--no-sleep]
## The node-local backups are then streamed to the write-only backup instance named by the cluster's mbak target.
set -e
[ -d "$MMDAPP" ] || (echo 'ERROR: $MMDAPP is not set or not a directory!' >&2 && exit 1)

echo "RoachBackup: Working at: $MMDAPP, Filter: $@" >&2
BACKUP_START_DATE="$(date +%s)"

if [ -z "$MDLT_ORIGIN" ] || ! type DistroSystemContext >/dev/null 2>&1 ; then
	. "${MDLT_ORIGIN:=$MMDAPP/.local}/myx/myx.distro-system/sh-lib/SystemContext.include"
	DistroSystemContext --distro-path-auto
fi

type Prefix >/dev/null 2>&1 || . "$( myx.common which lib/prefix )"

RoachBackup(){
	local MDSC_CMD="RoachBackup"
	[ -z "$MDSC_DETAIL" ] || echo "> $MDSC_CMD $@" >&2
	set -e

	case "${1:-}" in
		--help|--help-syntax)
			echo "📘 syntax: RoachBackup.fn.sh <project-selector> <database> <backup-path> [--no-sleep]" >&2
			if [ "$1" = "--help" ] ; then
				. "$( cd "$( dirname "${BASH_SOURCE[0]}" )/../sh-lib/help" && pwd )/Help.RoachBackup.include"
			fi
			return 0
		;;
	esac

	case "$1" in
		--select-from-env)
			shift
			[ -n "${MDSC_SELECT_PROJECTS:0:1}" ] || { echo "$MDSC_CMD: ⛔ ERROR: no projects selected!" >&2; return 1; }
		;;
		--*)
			Require ListDistroProjects
			ListDistroProjects --select-execute-default RoachBackup "$@"
			return 0
		;;
	esac

	local executeSleep="${executeSleep:-true}"
	while true ; do
		case "$1" in
			--no-sleep) shift; executeSleep="false" ;;
			*) break ;;
		esac
	done

	local database="${1:-}" backupPath="${2:-}"
	[ -n "$database" ] || { echo "$MDSC_CMD: ⛔ ERROR: database required" >&2; return 1; }
	[ -n "$backupPath" ] || { echo "$MDSC_CMD: ⛔ ERROR: backup path required" >&2; return 1; }
	shift 2

	local sshTargets="$(
		Distro ListSshTargets --select-from-env \
			--line-prefix '' --line-suffix '' \
			-T -o PreferredAuthentications=publickey -o ConnectTimeout=15
	)"
	[ -n "$sshTargets" ] || { echo "$MDSC_CMD: ⛔ ERROR: no ssh targets found!" >&2; return 1; }

	echo "> 📋 $MDSC_CMD: Will back up database '$database' to '$backupPath': " >&2
	echo "$sshTargets" | while read -r project sshTarget sshOptions ; do
		echo "  > ${project##*/} $sshTarget" >&2
	done 2>&1 | column -t 1>&2

	if [ "true" = "$executeSleep" ] ; then
		printf "\n%s\n" "⏳ ...sleeping for 5 seconds..." >&2
		sleep 5
	fi

	local backupScript="$(
		echo "$sshTargets" | while read -r _ _ sshOptions ; do
			printf 'Prefix -o -3 DistroSshConnect %s "roach-backup %s %s"\n' "$sshOptions" "$database" "$backupPath"
		done
	)"

	eval "$backupScript"

	# Post the node-local backups to the write-only mbak sink (setup.machine-mbak)
	# the selected projects prescribe as their deploy-mbak-target.
	local mbakTarget="$(
		Distro ListDistroProvides --select-from-env \
			--filter-merged-provides-column "deploy-mbak-target:" \
		| while read -r projectName mbakSpc ; do echo "$mbakSpc" ; done | sort -u
	)"
	if [ -n "$mbakTarget" ] ; then
		echo "$MDSC_CMD: posting backups to the write-only sink: $mbakTarget" >&2
		local postScript="$(
			echo "$sshTargets" | while read -r _ _ sshOptions ; do
				printf 'Prefix -o -3 DistroSshConnect %s "rsync -a %s/ %s"\n' "$sshOptions" "$backupPath" "$mbakTarget"
			done
		)"
		eval "$postScript"
	else
		echo "$MDSC_CMD: no write-only backup sink prescribed; node-local backups remain in place" >&2
	fi

	echo "$MDSC_CMD: All done. Took: $( echo "$(date +%s)-$BACKUP_START_DATE" | bc ) seconds." >&2
}

case "$0" in
	*/sh-scripts/RoachBackup.fn.sh)
		RoachBackup "$@"
	;;
esac
