#!/usr/bin/env bash
## Run a SQL statement on the cluster's first node.
## Takes: <project-selector> <sql> [--no-sleep]
set -e
[ -d "$MMDAPP" ] || (echo 'ERROR: $MMDAPP is not set or not a directory!' >&2 && exit 1)

if [ -z "$MDLT_ORIGIN" ] || ! type DistroSystemContext >/dev/null 2>&1 ; then
	. "${MDLT_ORIGIN:=$MMDAPP/.local}/myx/myx.distro-system/sh-lib/SystemContext.include"
	DistroSystemContext --distro-path-auto
fi

type Prefix >/dev/null 2>&1 || . "$( myx.common which lib/prefix )"

RoachSql(){
	local MDSC_CMD="RoachSql"
	[ -z "$MDSC_DETAIL" ] || echo "> $MDSC_CMD $@" >&2
	set -e

	case "${1:-}" in
		--help|--help-syntax)
			echo "📘 syntax: RoachSql.fn.sh <project-selector> <sql> [--no-sleep]" >&2
			if [ "$1" = "--help" ] ; then
				. "$( cd "$( dirname "${BASH_SOURCE[0]}" )/../sh-lib/help" && pwd )/Help.RoachSql.include"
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
			ListDistroProjects --select-execute-default RoachSql "$@"
			return 0
		;;
	esac

	local sql="${1:-}"
	[ -n "$sql" ] || { echo "$MDSC_CMD: ⛔ ERROR: a SQL statement is required" >&2; return 1; }
	shift

	local sshTargets="$(
		Distro ListSshTargets --select-from-env \
			--line-prefix '' --line-suffix '' \
			-T -o PreferredAuthentications=publickey -o ConnectTimeout=15
	)"
	[ -n "$sshTargets" ] || { echo "$MDSC_CMD: ⛔ ERROR: no ssh targets found!" >&2; return 1; }

	local firstSsh="$( echo "$sshTargets" | head -1 | awk '{ print $3 }' )"
	Prefix -o -3 DistroSshConnect "$firstSsh" "roach-sql -e \"$sql\""
}

case "$0" in
	*/sh-scripts/RoachSql.fn.sh)
		RoachSql "$@"
	;;
esac
