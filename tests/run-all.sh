#!/bin/bash
#
# Run all the iRODS tests against one image and report a summary.
#
# Required environment:
#   IMAGE          the image under test
#   IRODS_NETWORK  Docker network for the test containers; use
#                  container:<id> of the iRODS server so that the
#                  resource host it reports (localhost) is reachable

set -euo pipefail

dir=$(cd "$(dirname "$0")" && pwd)

export IMAGE IRODS_NETWORK
export WORK_DIR=${WORK_DIR:-$(mktemp -d)}
export IRODS_COLL=${IRODS_COLL:-/testZone/home/irods/bcftools-test-$$}

"$dir/setup.sh"

failed=()

run() {
    echo
    echo "### $*"
    if ! "$dir/$1" "${@:2}"; then
        failed+=("$*")
    fi
}

for size in small large; do
    for t in roundtrip split-write split-read index; do
        run "test-$t.sh" "$size"
    done
done
run test-scripts.sh

echo
if [ "${#failed[@]}" -gt 0 ]; then
    echo "### ${#failed[@]} failed:"
    printf '  %s\n' "${failed[@]}"
    exit 1
fi
echo "### All tests passed"
