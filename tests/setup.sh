#!/bin/bash
#
# Prepare the iRODS tests: build the iCommands test image, log in to the
# iRODS server, create the test collection and the test BCF files.
#
# Optional environment:
#   LARGE_RECORDS  records in the large test file (default 175000, about
#                  50 MiB as BCF with 100 samples)

set -euo pipefail

dir=$(cd "$(dirname "$0")" && pwd)
source "$dir/lib.sh"

LARGE_RECORDS=${LARGE_RECORDS:-175000}

# The test image adds iCommands of the same version as the image's iRODS
# client. The image keeps its iRODS apt source, so only an update is needed.
irods_pkg_version=$(docker run --rm "$IMAGE" dpkg-query -W -f '${Version}' irods-runtime)
echo "### Building $ICOMMANDS_IMAGE with irods-icommands $irods_pkg_version"
docker build --progress=plain -t "$ICOMMANDS_IMAGE" - <<EOT
FROM $IMAGE
USER root
RUN apt-get update && \
    DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends \
      irods-icommands=$irods_pkg_version && \
    rm -rf /var/lib/apt/lists/*
EOT

echo "### Logging in to iRODS"
# Credentials of the wtsi-npg iRODS test server image
mkdir -p "$IRODS_HOME_DIR/.irods"
cat > "$IRODS_HOME_DIR/.irods/irods_environment.json" <<'EOT'
{
    "irods_host": "localhost",
    "irods_port": 1247,
    "irods_user_name": "irods",
    "irods_zone_name": "testZone",
    "irods_home": "/testZone/home/irods"
}
EOT
# iinit reads the password from a terminal: script provides one
echo "irods" | docker run -i "${DOCKER_RUN_ARGS[@]}" "$ICOMMANDS_IMAGE" \
    script -q -c iinit /dev/null
icmd ils

icmd imkdir -p "$IRODS_COLL"
echo "### Test collection: $IRODS_COLL"

echo "### Making test data"
# small: well under the 32 MiB iRODS single-buffer threshold; large: above it
perl "$dir/make-vcf.pl" 50 10 > "$WORK_DIR/data-small.vcf"
perl "$dir/make-vcf.pl" "$LARGE_RECORDS" 100 > "$WORK_DIR/data-large.vcf"
for size in small large; do
    in_image bcftools view -Ob -o "$(data_file "$size")" "$WORK_DIR/data-$size.vcf" < /dev/null
    rm "$WORK_DIR/data-$size.vcf"
done
ls -l "$WORK_DIR"/data-*
