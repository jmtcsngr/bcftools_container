#!/bin/bash
#
# Write a BCF to iRODS with bcftools through hfile_irods, read it back and
# compare the records.
#
# Usage: test-roundtrip.sh small|large

set -euo pipefail

source "$(dirname "$0")/lib.sh"

size=${1:?usage: $0 small|large}
data=$(data_file "$size")
obj="$IRODS_COLL/roundtrip-$size.bcf"
out="$WORK_DIR/roundtrip-$size.out.bcf"

in_image bcftools view -Ob -o "irods:$obj" "$data" < /dev/null
icmd ils -l "$obj"

in_image bcftools view -Ob -o "$out" "irods:$obj" < /dev/null
assert_same_records "$data" "$out"

pass "round trip ($size)"
