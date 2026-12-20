#!/usr/bin/env bash
## Cluster-graceful restart of the cockroach nodes a project selector names.
## Takes: <project-selector> [--dbms-restart] [--parallel] [--no-sleep]
## Default: sequential, one node at a time — drain, stop, maintenance, start, verify — so the cluster keeps a majority live.
## --dbms-restart: only the database restart (roach-restart), no drain or maintenance.
## --parallel: restart every node at once; the final summary gathers all node reports.
set -e
[ -d "$MMDAPP" ] || (echo 'ERROR: $MMDAPP is not set or not a directory!' >&2 && exit 1)

echo "RoachRestart: Working at: $MMDAPP, Filter: $@" >&2
RESTART_START_DATE="$(date +%s)"

if [ -z "$MDLT_ORIGIN" ] || ! type DistroSystemContext >/dev/null 2>&1 ; then
	. "${MDLT_ORIGIN:=$MMDAPP/.local}/myx/myx.distro-system/sh-lib/SystemContext.include"
	DistroSystemContext --distro-path-auto
fi

type Prefix >/dev/null 2>&1 || . "$( myx.common which lib/prefix )"

RoachRestart(){
	local MDSC_CMD="RoachRestart"
	[ -z "$MDSC_DETAIL" ] || echo "> $MDSC_CMD $@" >&2
	set -e

	case "${1:-}" in
		--help|--help-syntax)
			echo "📘 syntax: RoachRestart.fn.sh <project-selector> [--dbms-restart] [--parallel] [--no-sleep]" >&2
			if [ "$1" = "--help" ] ; then
				. "$( cd "$( dirname "${BASH_SOURCE[0]}" )/../sh-lib/help" && pwd )/Help.RoachRestart.include"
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
			ListDistroProjects --select-execute-default RoachRestart "$@"
			return 0
		;;
	esac

	local dbmsOnly="false" parallelMode="false" executeSleep="${executeSleep:-true}"
	while true ; do
		case "$1" in
			--dbms-restart) shift; dbmsOnly="true" ;;
			--parallel) shift; parallelMode="true" ;;
			--no-sleep) shift; executeSleep="false" ;;
			*) break ;;
		esac
	done

	local sshTargets="$(
		Distro ListSshTargets --select-from-env \
			--line-prefix '' --line-suffix '' \
			-T -o PreferredAuthentications=publickey -o ConnectTimeout=15
	)"
	[ -n "$sshTargets" ] || { echo "$MDSC_CMD: ⛔ ERROR: no ssh targets found!" >&2; return 1; }

	local nodeSteps
	if [ "true" = "$dbmsOnly" ] ; then
		nodeSteps="roach-restart"
	else
		nodeSteps="roach-drain && roach-stop && roach-maintenance && roach-start && roach-verify"
	fi

	echo "> 📋 $MDSC_CMD: Will restart (dbms-only: $dbmsOnly, parallel: $parallelMode): " >&2
	echo "$sshTargets" | while read -r project sshTarget sshOptions ; do
		echo "  > ${project##*/} $sshTarget" >&2
	done 2>&1 | column -t 1>&2

	if [ "true" = "$executeSleep" ] ; then
		printf "\n%s\n" "⏳ ...sleeping for 5 seconds..." >&2
		sleep 5
	fi

	local lineAmp=""
	if [ "true" = "$parallelMode" ] ; then lineAmp=" &" ; fi

	local restartScript="$(
		echo "$sshTargets" | while read -r _ _ sshOptions ; do
			printf 'Prefix -o -3 DistroSshConnect %s "%s"%s\n' "$sshOptions" "$nodeSteps" "$lineAmp"
		done
	)"

	eval "$restartScript"
	if [ "true" = "$parallelMode" ] ; then wait ; fi

	echo "$MDSC_CMD: All done. Took: $( echo "$(date +%s)-$RESTART_START_DATE" | bc ) seconds." >&2
}

case "$0" in
	*/sh-scripts/RoachRestart.fn.sh)
		RoachRestart "$@"
	;;
esac
