#!/usr/bin/env bash
## Restore a cockroach database on the instances a project selector names.
## Takes: <project-selector> <database> <backup-path>
set -e

RoachRestore(){
	local MDSC_CMD="RoachRestore"
	case "${1:-}" in
		--help|--help-syntax)
			echo "📘 syntax: RoachRestore.fn.sh <project-selector> <database> <backup-path>" >&2
			if [ "$1" = "--help" ] ; then
				. "$( cd "$( dirname "${BASH_SOURCE[0]}" )/../sh-lib/help" && pwd )/Help.RoachRestore.include"
			fi
			return 0
		;;
	esac
	local selector="${1:-}" db="${2:-}" src="${3:-}"

	[ -n "$selector" ] || { echo "$MDSC_CMD: ⛔ ERROR: project selector required" >&2; return 1; }
	[ -n "$db" ] || { echo "$MDSC_CMD: ⛔ ERROR: database required" >&2; return 1; }
	[ -n "$src" ] || { echo "$MDSC_CMD: ⛔ ERROR: backup path required" >&2; return 1; }

	ExecuteParallel.fn.sh --select-projects "$selector" --execute-command "roach-restore $db $src"
}

case "$0" in
	*/sh-scripts/RoachRestore.fn.sh)
		RoachRestore "$@"
	;;
esac
