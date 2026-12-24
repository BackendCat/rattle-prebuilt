# Build from the root of the repository: docker build --file image/Dockerfile --target base|warm .
#
# base: everything a proved Bazel build of a Rattle library needs, and the compiler.
# warm: base plus the checked standard library, kept in Bazel's disk cache.

ARG UBUNTU=ubuntu:24.04@sha256:541f4bc68ba6724c7bbf055e3f8e9fd1be134f690a5521a22e7904249ed82f09

FROM ${UBUNTU} AS base

ARG BAZELISK_VERSION=1.31.0
ARG BAZELISK_SHA256=37c6c243a5a0d2cb6a16a74012c108c47ae9eb5c0455251881e66e7f393a4ce1
ARG BAZEL_VERSION=9.3.1
ARG BAZEL_SHA256=7f775b54bbec487efaf0f49ccda1d2ed02cd34f582edfdd6aeeec76e39ef585c
ARG RATTLE_URL=https://github.com/BackendCat/rattle-prebuilt/releases/download/rattle-3237c1496/rattle-3237c1496-linux-x86_64.tar.zst
ARG RATTLE_SHA256=b731d6d0c3fdf9127c165cf757b36b632e22212b0be28afb4628922cb0bb698f

RUN DEBIAN_FRONTEND=noninteractive apt-get update \
 && DEBIAN_FRONTEND=noninteractive apt-get install --yes --no-install-recommends \
      ca-certificates curl git zstd python3 gcc g++ libc6-dev \
 && rm -rf /var/lib/apt/lists/*

RUN curl --fail --silent --show-error --location --retry 3 --output /usr/local/bin/bazel \
      "https://github.com/bazelbuild/bazelisk/releases/download/v${BAZELISK_VERSION}/bazelisk-linux-amd64" \
 && echo "${BAZELISK_SHA256}  /usr/local/bin/bazel" | sha256sum --check --status \
 && chmod 755 /usr/local/bin/bazel

# Ubuntu's own user has this id.
RUN userdel --remove ubuntu \
 && useradd --create-home --uid 1000 --shell /bin/bash rattle \
 && install -d -o rattle -g rattle /opt/rattle /opt/rattle/bazelisk /opt/rattle/repository-cache /opt/rattle/disk-cache

COPY image/system.bazelrc /etc/bazel.bazelrc

USER rattle
ENV BAZELISK_HOME=/opt/rattle/bazelisk \
    RATTLE_UPSTREAM=/opt/rattle/upstream

# The project's .bazelversion names the same Bazel, so Bazelisk finds it here and needs no network later.
RUN USE_BAZEL_VERSION=${BAZEL_VERSION} BAZELISK_VERIFY_SHA256=${BAZEL_SHA256} bazel --version

RUN --mount=type=bind,source=scripts/install.sh,target=/tmp/install.sh \
    bash /tmp/install.sh "${RATTLE_SHA256}" "${RATTLE_URL}" "${RATTLE_UPSTREAM}"

COPY --chown=rattle:rattle LICENSE NOTICE upstream.lock /opt/rattle/
COPY --chown=rattle:rattle image/project /opt/rattle/project
RUN mkdir /opt/rattle/project/.cache \
 && ln -s "${RATTLE_UPSTREAM}" /opt/rattle/project/.cache/upstream

WORKDIR /work

ARG GIT_COMMIT=unknown
ARG RATTLE_COMMIT=unknown
LABEL org.opencontainers.image.source="https://github.com/BackendCat/rattle-prebuilt" \
      org.opencontainers.image.licenses="Apache-2.0" \
      org.opencontainers.image.revision="${GIT_COMMIT}" \
      org.opencontainers.image.description="Rattle compiler, Bazel and a C toolchain for proved builds. Unofficial build." \
      io.github.backendcat.rattle.commit="${RATTLE_COMMIT}"

FROM base AS warm

# The output tree of this build is about 7 GB and is removed in the same step, so it never becomes a layer.
# What stays: the repository cache, the disk cache, and the lock file of the project.
# A later build reuses a proof step only if its action key is the same: same Rattle archive, same image,
# same options that reach the proofs (compilation mode, platforms, --define, --@rattle//..., action environment).
RUN cd /opt/rattle/project \
 && bazel build --jobs=4 --local_resources=memory=12288 //... \
 && bazel clean --expunge
