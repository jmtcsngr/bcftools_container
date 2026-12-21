# Shared helpers for the iRODS tests. Source this file; do not run it.
#
# Each tool call runs in its own "docker run -i", with pipes and tee on the
# host, the way the per-executable Singularity wrappers run in production.
#
# Required environment:
#   IMAGE          the image under test
#   IRODS_NETWORK  Docker network for the test containers; use
#                  container:<id> of the iRODS server so that the
#                  resource host it reports (localhost) is reachable
#   WORK_DIR       scratch directory, shared by all the test scripts
#   IRODS_COLL     iRODS collection for the test data objects

: "${IMAGE:?required}" "${IRODS_NETWORK:?required}"
: "${WORK_DIR:?required}" "${IRODS_COLL:?required}"

# Stands in for the user's home directory, holding ~/.irods
IRODS_HOME_DIR="$WORK_DIR/home"
# Test-only image: the image under test plus iCommands
ICOMMANDS_IMAGE="$IMAGE-icommands"

# Run as the calling user with their home directory, as Singularity does.
# WORK_DIR is mounted at the same path, so file names work inside and out.
DOCKER_RUN_ARGS=(
    --rm
    --network "$IRODS_NETWORK"
    --user "$(id -u):$(id -g)"
    -e HOME=/home/tester
    -v "$IRODS_HOME_DIR:/home/tester"
    -v "$WORK_DIR:$WORK_DIR"
    -w "$WORK_DIR"
)

# Run a command in the image under test with stdin attached (-i): without it,
# the container sees an empty stdin.
in_image() {
    docker run -i "${DOCKER_RUN_ARGS[@]}" "$IMAGE" "$@"
}

# Run an iCommand, for checks that do not depend on the tool under test.
# No -i, so it never consumes the caller's stdin.
icmd() {
    docker run "${DOCKER_RUN_ARGS[@]}" "$ICOMMANDS_IMAGE" "$@"
}

fail() {
    echo "FAIL: $*" >&2
    exit 1
}

pass() {
    echo "PASS: $*"
}

md5_of() {
    md5sum < "$1" | cut -d' ' -f1
}

# Fail unless two files have the same content
assert_same() {
    local a b
    a=$(md5_of "$1")
    b=$(md5_of "$2")
    [ "$a" = "$b" ] || fail "$1 ($a) and $2 ($b) differ"
}

# Size of a data object in bytes, as iRODS records it
irods_size() {
    local coll name
    coll=$(dirname "$1")
    name=$(basename "$1")
    icmd iquest "%s" "select DATA_SIZE where COLL_NAME = '$coll' and DATA_NAME = '$name'"
}

assert_irods_size() {
    local size
    size=$(irods_size "$1")
    [ "$size" = "$2" ] || fail "$1 is $size bytes in iRODS, expected $2"
}

# Test BCF file for a size name: small or large
data_file() {
    case "$1" in
        small|large) echo "$WORK_DIR/data-$1.bcf" ;;
        *) fail "unknown size '$1': use small or large" ;;
    esac
}

# Records of a VCF/BCF as text, without the header: writing adds bcftools
# command lines to it. Compares content independently of compression.
records_md5() {
    in_image bcftools view -H "$1" < /dev/null | md5sum | cut -d' ' -f1
}

assert_same_records() {
    local a b
    a=$(records_md5 "$1")
    b=$(records_md5 "$2")
    [ "$a" = "$b" ] || fail "records of $1 ($a) and $2 ($b) differ"
}
