#!/bin/bash
work="$(cd -- "$(dirname -- "$0")" && pwd)"
printf '%s START user=%s\n' "$(date -Is)" "$(id -un)"
/bin/bash "$work/run.sh"
rc=$?
printf '%s END exit=%s\n' "$(date -Is)" "$rc"
exit "$rc"
