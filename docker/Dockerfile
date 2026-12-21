# Adapted from https://github.com/wtsi-npg/samtools_container

# Per-variant build args. The Makefile sets them for each iRODS version;
# the defaults build the iRODS 4.2.11 image.
ARG BASE_IMAGE=ubuntu:18.04
ARG IRODS_VERSION=4.2.11
# Debian revision of the iRODS packages: 4.2.11 is "-1~<codename>"
ARG IRODS_PKG_REV=1

# Tool versions, the same for every image
ARG HTSLIB_VERSION=1.24
ARG BCFTOOLS_VERSION=1.24
ARG DEFLATE_VERSION=1.25
# For gff2gff.py: the last releases that support Python 3.6 (Ubuntu 18.04)
ARG GFFUTILS_VERSION=0.10.1
ARG PYFAIDX_VERSION=0.6.4

FROM ${BASE_IMAGE} AS bcftools_build

# Build-time only: not kept in the image's environment
ARG DEBIAN_FRONTEND=noninteractive
ARG IRODS_VERSION
ARG IRODS_PKG_REV
ARG HTSLIB_VERSION
ARG BCFTOOLS_VERSION
ARG DEFLATE_VERSION
ARG GFFUTILS_VERSION
ARG PYFAIDX_VERSION

RUN apt-get update && \
    apt-get upgrade -y && \
    apt-get install -qq -y --no-install-recommends \
      ca-certificates \
      build-essential \
      libbz2-dev \
      libcurl4-openssl-dev \
      liblzma-dev \
      libssl-dev \
      zlib1g-dev \
      curl \
      dirmngr \
      gpg \
      gpg-agent \
      cmake \
      python3 \
      python3-pip \
      python3-setuptools \
      python3-setuptools-scm

RUN . /etc/os-release && \
    mkdir -p /etc/apt/keyrings && \
    curl -sSL https://packages.irods.org/irods-signing-key.asc |\
    gpg --dearmor -o /etc/apt/keyrings/irods.gpg && \
    echo "deb [arch=amd64 signed-by=/etc/apt/keyrings/irods.gpg] https://packages.irods.org/apt/ ${VERSION_CODENAME} main" \
      > /etc/apt/sources.list.d/renci-irods.list && \
    apt-get update && \
    apt-get install -q -y --no-install-recommends \
    irods-dev="${IRODS_VERSION}-${IRODS_PKG_REV}~${VERSION_CODENAME}" \
    irods-runtime="${IRODS_VERSION}-${IRODS_PKG_REV}~${VERSION_CODENAME}"

RUN cd /tmp && \
    curl -sSL -O https://github.com/ebiggers/libdeflate/releases/download/v${DEFLATE_VERSION}/libdeflate-${DEFLATE_VERSION}.tar.gz && \
    tar xzf libdeflate-${DEFLATE_VERSION}.tar.gz && \
    cd libdeflate-${DEFLATE_VERSION} && \
    cmake . && \
    make -j"$(nproc)" && \
    make install

RUN cd /tmp && \
    curl -sSL -O "https://github.com/samtools/htslib/releases/download/${HTSLIB_VERSION}/htslib-${HTSLIB_VERSION}.tar.bz2" && \
    tar xfj htslib-${HTSLIB_VERSION}.tar.bz2 && \
    cd htslib-${HTSLIB_VERSION} && \
    ./configure --enable-plugins --with-libdeflate && \
    make -j"$(nproc)" && \
    make install && \
    ldconfig

RUN cd /tmp && \
    curl -sSL -O "https://github.com/samtools/htslib-plugins/archive/refs/tags/201712.tar.gz" && \
    tar xfz 201712.tar.gz && \
    cd htslib-plugins-201712 && \
    export IRODS_HOME=/usr/include/irods && \
    make && \
    make install

# guess-ploidy.py asks for "python", which is Python 2 on Ubuntu 18.04;
# patch it to use python3 like the other helper scripts.
COPY patches/bcftools-${BCFTOOLS_VERSION}-guess-ploidy-python3.patch /tmp/

# bcftools plugins are built by default; GSL is not enabled, so there is no
# polysomy command (as in the conda package)
RUN cd /tmp && \
    curl -sSL -O "https://github.com/samtools/bcftools/releases/download/${BCFTOOLS_VERSION}/bcftools-${BCFTOOLS_VERSION}.tar.bz2" && \
    tar xfj bcftools-${BCFTOOLS_VERSION}.tar.bz2 && \
    cd bcftools-${BCFTOOLS_VERSION} && \
    patch -p1 < /tmp/bcftools-${BCFTOOLS_VERSION}-guess-ploidy-python3.patch && \
    ./configure --with-htslib=/tmp/htslib-${HTSLIB_VERSION} && \
    make -j"$(nproc)" && \
    make install

# gffutils for gff2gff.py. Ubuntu 18.04 has no python3-gffutils, so install
# it and pyfaidx with pip under /usr/local; their other runtime dependencies
# come from apt in the final stage. pip itself is not kept.
RUN pydir=$(python3 -c 'import sys; print("/usr/local/lib/python%d.%d/dist-packages" % sys.version_info[:2])') && \
    pip3 install --no-cache-dir --no-deps --target "$pydir" \
      "gffutils==${GFFUTILS_VERSION}" \
      "pyfaidx==${PYFAIDX_VERSION}" && \
    rm -rf "$pydir/bin"

#
# Next stage: make everything smaller
#
FROM ${BASE_IMAGE}

# Build-time only: not kept in the image's environment
ARG DEBIAN_FRONTEND=noninteractive
ARG IRODS_VERSION
ARG IRODS_PKG_REV

# perl and the python3 packages are for the bcftools helper scripts;
# python3-pkg-resources, -simplejson and -six are for gffutils and pyfaidx.
# libcurl4 was renamed libcurl4t64 in Ubuntu 24.04.
# gpg is only needed to add the iRODS apt repository; it is removed again afterwards.
RUN . /etc/os-release && \
    apt-get update && \
    apt-get upgrade -y && \
    apt-get install -qq -y --no-install-recommends \
      ca-certificates \
      curl \
      $(apt-cache show libcurl4t64 >/dev/null 2>&1 && echo libcurl4t64 || echo libcurl4) \
      gpg \
      perl \
      python3 \
      python3-matplotlib \
      python3-pkg-resources \
      python3-simplejson \
      python3-six \
      locales && \
    locale-gen en_GB en_GB.UTF-8 && \
    localedef -i en_GB -c -f UTF-8 -A /usr/share/locale/locale.alias en_GB.UTF-8 && \
    mkdir -p /etc/apt/keyrings && \
    curl -sSL https://packages.irods.org/irods-signing-key.asc |\
    gpg --dearmor -o /etc/apt/keyrings/irods.gpg && \
    echo "deb [arch=amd64 signed-by=/etc/apt/keyrings/irods.gpg] https://packages.irods.org/apt/ ${VERSION_CODENAME} main" \
      > /etc/apt/sources.list.d/renci-irods.list && \
    apt-get update && \
    apt-get install -y --no-install-recommends \
      irods-runtime="${IRODS_VERSION}-${IRODS_PKG_REV}~${VERSION_CODENAME}" && \
    apt-mark auto gpg && \
    apt-get autoremove --purge -y && \
    apt-get clean && \
    rm -rf /var/lib/apt/lists/*

ENV LANG=en_GB.UTF-8 \
    LANGUAGE=en_GB \
    LC_ALL=en_GB.UTF-8

COPY --from=bcftools_build /usr/local /usr/local

RUN ldconfig

# Create and switch to New user
ARG USER=appuser
ARG UID=1000
ARG GID=$UID

# Ubuntu 24.04 images ship an "ubuntu" user with UID/GID 1000; remove it so ours can take that ID
RUN if id ubuntu >/dev/null 2>&1; then userdel --remove ubuntu; fi && \
    groupadd --gid $GID $USER && \
    useradd --uid $UID --gid $GID --shell /bin/bash --create-home $USER

USER $USER

CMD ["/bin/bash"]
