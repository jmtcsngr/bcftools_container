#!/bin/bash
#
# Read a BCF from iRODS with bcftools and split the stream with tee into a
# local file and a second bcftools process. Both must match the original.
#
# Usage: test-split-read.sh small|large

set -euo pipefail

source "$(dirname "$0")/lib.sh"

size=${1:?usage: $0 small|large}
data=$(data_file "$size")
obj="$IRODS_COLL/split-read-$size.bcf"
local_copy="$WORK_DIR/split-read-$size.local.bcf"

in_image bcftools view -Ob -o "irods:$obj" "$data" < /dev/null

md5=$(in_image bcftools view -Ou "irods:$obj" < /dev/null | tee "$local_copy" |
      in_image bcftools view -H - | md5sum | cut -d' ' -f1)

[ "$md5" = "$(records_md5 "$data")" ] || fail "records read through tee differ from the original"
assert_same_records "$data" "$local_copy"

pass "split on read ($size)"
