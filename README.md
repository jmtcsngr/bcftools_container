# bcftools Docker images

## Origin

Heavily based on [wtsi-npg/samtools_container](https://github.com/wtsi-npg/samtools_container):
the Dockerfile, Makefile and CI follow its structure and reuse much of its code.

## The images

Docker images of [bcftools](https://github.com/samtools/bcftools), with the
[htslib](https://github.com/samtools/htslib) command line tools and the
[hfile_irods](https://github.com/samtools/htslib-plugins) plugin, so that
files can be read from and written to iRODS with `irods:` paths.

bcftools plugins are included. bcftools is built without GSL, so the
`polysomy` command is not available. Perl, Python 3, matplotlib and
gffutils are included for the bcftools helper scripts. `guess-ploidy.py` is
patched to run with Python 3, like the other helper scripts.

There is one image per iRODS client version, tagged
`<release>-irods-<iRODS version>`. A client only works with a server of the
same iRODS version.

| iRODS | Base image   | Tag                       |
|-------|--------------|---------------------------|
| 4.2.11| Ubuntu 18.04 | `<release>-irods-4.2.11`, `latest` |

The images do not include Singularity wrappers. The executables are in
`/usr/local/bin`; wrap only the ones you need.

Main executables, the same set as the conda bcftools package provides:

    bcftools
    color-chrs.pl
    gff2gff.py
    guess-ploidy.py
    plot-roh.py
    run-roh.pl
    vcfutils.pl

Other executables, to wrap if needed:

    annot-tsv        (htslib)
    bgzip            (htslib)
    gff2gff          (bcftools)
    htsfile          (htslib)
    plot-vcfstats    (bcftools)
    ref-cache        (htslib)
    roh-viz          (bcftools)
    tabix            (htslib)
    vrfs-variances   (bcftools)

`libdeflate-gzip` and `libdeflate-gunzip` are also installed, as a side
effect of building libdeflate; they are not meant to be wrapped.

## Build instructions

A makefile is supplied that will build the images and add metadata based
on `git describe`.

    cd ./docker
    make

## Licence

MIT, the same as bcftools. See [LICENSE](LICENSE).
