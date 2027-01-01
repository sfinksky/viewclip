#!/bin/sh
# All tests at the same time. Use after tools/build.sh.   sh tests/all.sh [ui.json]
cd "$(dirname "$0")/.." || exit 1
out=$(mktemp -d)
for part in server ranks data client; do
	(lune run tests/run $part $([ $part = client ] && echo "$1") > "$out/$part" 2>&1; echo $? > "$out/$part.code") &
done
wait
code=0
for part in server ranks data client; do
	echo "== $part"; cat "$out/$part"
	[ "$(cat "$out/$part.code")" = 0 ] || code=1
done
rm -rf "$out"
exit $code
