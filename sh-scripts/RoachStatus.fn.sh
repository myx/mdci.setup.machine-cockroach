#!/usr/bin/env bash
## Run the cockroach status command on the instances a project selector names.
## Takes: <project-selector> [<ExecuteParallel option>...]
set -e

RoachStatus(){
	local MDSC_CMD="RoachStatus"
	case "${1:-}" in
		--help|--help-syntax)
			echo "📘 syntax: RoachStatus.fn.sh <project-selector> [<ExecuteParallel option>...]" >&2
			if [ "$1" = "--help" ] ; then
				. "$( cd "$( dirname "${BASH_SOURCE[0]}" )/../sh-lib/help" && pwd )/Help.RoachStatus.include"
			fi
			return 0
		;;
	esac
	local selector="${1:-}"

	[ -n "$selector" ] || { echo "$MDSC_CMD: ⛔ ERROR: project selector required" >&2; return 1; }
	shift

	ExecuteParallel.fn.sh --select-projects "$selector" "$@" --execute-command "roach-status"
}

case "$0" in
	*/sh-scripts/RoachStatus.fn.sh)
		RoachStatus "$@"
	;;
esac
