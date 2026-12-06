#!/bin/sh
# usage: matugen.sh <image>   runs your matugen config, prints the Quickshell palette as JSON
out="$HOME/.cache/quickshell-matugen/colors.json"
log="$HOME/.cache/quickshell-matugen/matugen.log"
mkdir -p "$(dirname "$out")"
rm -f "$out"
# matugen 4+ asks which source colour to use unless told; older versions lack the flag.
extra=""
matugen image --help 2>&1 | grep -q -- 'source-color-index' && extra="--source-color-index 0"
# Output goes to a log so programs started by post hooks cannot keep Quickshell waiting.
matugen image "$1" -m dark $extra </dev/null >"$log" 2>&1
status=$?
# A failing post hook for another app should not stop the bar from changing colour.
if [ ! -s "$out" ]; then
    cat "$log" >&2
    echo "no palette written (matugen exit $status); check [templates.quickshell]" >&2
    exit 1
fi
cat "$out"
