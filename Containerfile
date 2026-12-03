FROM docker.io/library/debian:trixie-slim

ENV DEBIAN_FRONTEND=noninteractive \
    HOME=/tmp \
    ARCH=arm \
    CROSS_COMPILE=arm-linux-gnueabihf-

RUN apt-get update \
    && apt-get install -y --no-install-recommends \
        bc bison build-essential ca-certificates ccache cpio \
        device-tree-compiler flex gcc-arm-linux-gnueabihf git \
        kmod libelf-dev libncurses-dev libssl-dev python3 quilt rsync \
        u-boot-tools xz-utils \
    && rm -rf /var/lib/apt/lists/*

WORKDIR /workspace
COPY scripts/entrypoint.sh /usr/local/bin/histb-mainline-entrypoint
ENTRYPOINT ["/usr/local/bin/histb-mainline-entrypoint"]
CMD ["bash"]
