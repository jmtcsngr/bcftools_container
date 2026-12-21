# iRODS tests

Functional tests of the bcftools image against an iRODS server. CI runs them in
`.github/workflows/test-build.yml`, against the `ghcr.io/wtsi-npg/ub-18.04-irods-4.2.11`
server container.

## Running

```bash
IMAGE=<image> IRODS_NETWORK=container:<iRODS server container id> tests/run-all.sh
```

`run-all.sh` runs `setup.sh`, then every test, and prints a summary of the failures.
Each test can also be run on its own, with the environment `lib.sh` lists.

## How they work

Each tool call is its own `docker run -i`, with pipes and `tee` on the host. This is how
the per-executable Singularity wrappers run bcftools in production. Containers run as the
calling user, with a mounted home directory that holds `~/.irods`.

`setup.sh` builds a test-only image: the image under test plus `irods-icommands` of the
same version. It is used to log in and to check results.

`make-vcf.pl` writes a seeded synthetic VCF, which `setup.sh` converts to BCF:

- small: 50 records, 10 samples, about 3 KB
- large: 175,000 records, 100 samples, about 50 MB (`LARGE_RECORDS` changes the count)

## Tests

| Test          | Checks                                                                        |
|---------------|-------------------------------------------------------------------------------|
| `roundtrip`   | Write to `irods:`, read back, compare records                                 |
| `split-write` | `tee` one stream into two `irods:` writers and a local copy                   |
| `split-read`  | Read from `irods:` into `tee`, keeping a local copy                           |
| `index`       | `bcftools index` an object in iRODS; region query matches a local copy        |
| `scripts`     | The helper scripts start: no missing interpreter or module                    |

All but `scripts` run with both test files.

## Notes and findings

### Network

The test containers share the iRODS server container's network namespace
(`--network container:<id>`) and connect to `localhost`. This matches the tears tests,
where it is needed because the server reports `localhost` as the resource host.

### Comparing records

Writing a file adds `bcftools_view` command lines to its header. So the tests compare
records only (`bcftools view -H`), not whole files.

### Helper scripts

The Perl helpers exit 255 after printing their usage. So only exit codes 126 and 127, and
interpreter or import errors in the output, count as failures.

`guess-ploidy.py` asks for `python`, which is Python 2 on Ubuntu 18.04, without
matplotlib. The image patches it to use `python3`, like the other helpers
(`docker/patches`).

`gff2gff.py` needs gffutils. Ubuntu 18.04 does not package it for Python 3, and current
releases need Python 3.8 or later. The image installs gffutils 0.10.1 and pyfaidx 0.6.4
with pip, the last releases that support Python 3.6.

### Splitting streams and pipefail

`pipefail` does not see the exit status of a process substitution such as
`>(bcftools view -o irods:...)`, and bash does not wait for it. A failed writer there goes
unnoticed. The split tests use named pipes, background jobs and `wait` instead.
