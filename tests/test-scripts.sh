#!/bin/bash
#
# The bcftools helper scripts must start: no missing interpreter, Perl
# module or Python module. Their usage exit codes vary, so only failures to
# start are errors.

set -euo pipefail

source "$(dirname "$0")/lib.sh"

scripts=(color-chrs.pl gff2gff.py guess-ploidy.py plot-roh.py run-roh.pl vcfutils.pl)
errors=0

for s in "${scripts[@]}"; do
    rc=0
    out=$(in_image "$s" -h < /dev/null 2>&1) || rc=$?
    echo "--- $s (exit $rc)"
    echo "$out" | head -5
    # 126/127: not executable or interpreter not found
    if [ "$rc" -eq 126 ] || [ "$rc" -eq 127 ] ||
       echo "$out" | grep -qE "Can't locate|ModuleNotFoundError|ImportError|No module named|SyntaxError|bad interpreter"; then
        echo "FAIL: $s did not start" >&2
        errors=$((errors + 1))
    fi
done

[ "$errors" -eq 0 ] || fail "$errors helper script(s) did not start"
pass "helper scripts start"
