#!/bin/bash
#
# Stream a BCF from bcftools, split it with tee into two bcftools writers to
# iRODS and a local file, all at the same time. Every copy must match.
#
# The writers read from named pipes and run as background jobs, so that their
# exit codes can be checked with wait: pipefail does not see the exit codes
# of process substitutions such as >(bcftools view ...).
#
# Usage: test-split-write.sh small|large

set -euo pipefail

source "$(dirname "$0")/lib.sh"

size=${1:?usage: $0 small|large}
data=$(data_file "$size")
obj_a="$IRODS_COLL/split-write-a-$size.bcf"
obj_b="$IRODS_COLL/split-write-b-$size.bcf"
fifo_a="$WORK_DIR/split-write-a-$size.fifo"
fifo_b="$WORK_DIR/split-write-b-$size.fifo"
local_copy="$WORK_DIR/split-write-$size.local.bcf"

rm -f "$fifo_a" "$fifo_b"
mkfifo "$fifo_a" "$fifo_b"

in_image bcftools view -Ob -o "irods:$obj_a" - < "$fifo_a" &
pid_a=$!
in_image bcftools view -Ob -o "irods:$obj_b" - < "$fifo_b" &
pid_b=$!

# Uncompressed BCF between the tools, as in a typical pipeline
in_image bcftools view -Ou "$data" < /dev/null | tee "$fifo_a" "$fifo_b" > "$local_copy"

wait "$pid_a" || fail "bcftools writer A exited with $?"
wait "$pid_b" || fail "bcftools writer B exited with $?"

assert_same_records "$data" "$local_copy"
for obj in "$obj_a" "$obj_b"; do
    in_image bcftools view -Ob -o "$WORK_DIR/split-write-back-$size.bcf" "irods:$obj" < /dev/null
    assert_same_records "$data" "$WORK_DIR/split-write-back-$size.bcf"
done

pass "split on write ($size)"
