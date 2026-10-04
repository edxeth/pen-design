#!/bin/sh
# Runs every static check. Exit status is non-zero if any check fails.
#   sh tests/run.sh
set -u
HERE=$(cd "$(dirname "$0")" && pwd -P)
STATUS=0
echo "== resolver behavior (tests/pen-server.test.sh)"
sh "$HERE/pen-server.test.sh" || STATUS=1
echo
echo "== resource and contract checks (tests/check-skill.sh)"
sh "$HERE/check-skill.sh" || STATUS=1
echo
echo "== checker behavior (tests/check-skill.test.sh)"
sh "$HERE/check-skill.test.sh" || STATUS=1
exit "$STATUS"
