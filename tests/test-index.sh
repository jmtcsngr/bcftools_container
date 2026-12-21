#!/bin/bash
#
# Index a BCF in iRODS, then query a region of it. The result must match the
# same query on an indexed local copy. Region queries seek through
# hfile_irods, which plain streaming does not.
#
# Usage: test-index.sh small|large

set -euo pipefail

source "$(dirname "$0")/lib.sh"

size=${1:?usage: $0 small|large}
data=$(data_file "$size")
obj="$IRODS_COLL/index-$size.bcf"
local_copy="$WORK_DIR/index-$size.local.bcf"
# Records are every 10 bp from position 10: pick a region inside the data
if [ "$size" = small ]; then region="chr1:100-300"; else region="chr1:500000-510000"; fi

in_image bcftools view -Ob -o "irods:$obj" "$data" < /dev/null
in_image bcftools index "irods:$obj" < /dev/null
icmd ils -l "$obj.csi"

cp "$data" "$local_copy"
in_image bcftools index "$local_copy" < /dev/null

remote=$(in_image bcftools view --no-version -H -r "$region" "irods:$obj" < /dev/null | md5sum | cut -d' ' -f1)
local=$(in_image bcftools view --no-version -H -r "$region" "$local_copy" < /dev/null | md5sum | cut -d' ' -f1)
n=$(in_image bcftools view -H -r "$region" "$local_copy" < /dev/null | wc -l)

[ "$n" -gt 0 ] || fail "region $region is empty: the test would prove nothing"
[ "$remote" = "$local" ] || fail "region $region differs between iRODS and the local copy"

pass "index and region query, $n records ($size)"
