# syntax=docker/dockerfile:1
#
# ghcr.io/vymalo/another-agentic-images/workspace — the same Rust + Flutter/Dart
# + Node toolchains and coding-agent CLIs as agent-canvas, on a bare Debian,
# without OpenHands Agent Canvas. The runtime image for coder agents that need
# real toolchains but not the Agent Canvas UI (another-adam-rs).
#
# Same recipe as agent-canvas: toolchains/install.sh, shared, so the two images
# provide exactly the same tools. The pins below MUST equal agent-canvas's
# (CI checks: tools/check-pins.sh). Build from the REPO ROOT:
#   docker buildx build -f workspace/Dockerfile .
#
# Layout rules (CLAUDE.md): toolchains live under /opt (Node under /usr/local),
# NEVER under $HOME, so a deployment can mount volumes over /home/agent without
# hiding them. Package caches (cargo, Go modules, pnpm) live in /cache, where a
# deployment mounts one shared volume; `cargo install`ed tools stay private in
# ~/.cargo. See "Package caches" below.
#
# No default agent process: ENTRYPOINT is tini only, and the coder image adds
# its binary on top. Not included: the ACP adapters (claude-agent-acp,
# codex-acp — upstream Agent Canvas bundles those, the coder does not need them).
#
# Also a dev container base image: the devcontainer.metadata label below, and
# CI proves it with tools/check-devcontainer.sh.
#
# amd64 only (Flutter publishes no linux-arm64 SDK tarball).

# debian:trixie-slim (glibc, same family as upstream agent-canvas), pinned by
# tag and digest. Verified 2026-12-07: the multi-arch index digest of
# library/debian:trixie-slim, which is Debian 13.8 (/etc/debian_version in the
# image; pulled through mirror.gcr.io, which serves the same content-addressed
# index as Docker Hub, whose anonymous pull limit was exhausted that day).
ARG DEBIAN_TAG=trixie-slim
ARG DEBIAN_DIGEST=sha256:8aa5a7bf5a1955bddbe7d74fcdd0b91ab30e74362a8b73af672b0481b35b44a0
FROM debian:${DEBIAN_TAG}@${DEBIAN_DIGEST}

# Shared pins: keep equal to agent-canvas/Dockerfile (see tools/check-pins.sh).
# rustup: static.rust-lang.org/rustup/release-stable.toml says 1.29.4 (2026-12-25).
# The digests from here to CARGO_DENY_SHA256 were compared on 2026-12-25 with what
# the publisher states, and with the downloaded file: rustup-init.sha256 beside the
# binary, Flutter's releases_linux.json, the .sha256 files of sccache, cargo-nextest
# and cargo-deny, and just's SHA256SUMS. cargo-binstall publishes no checksum, only a
# minisign signature: it verifies with the key in the crate's Cargo.toml on crates.io.
ARG RUSTUP_VERSION=1.29.4
ARG RUSTUP_SHA256=dd881cd289f588cae10e098b675fe77e2dc66cba7246a2ef2381f33a0f363c13
ARG RUST_TOOLCHAIN=1.100.0
ARG FLUTTER_VERSION=3.50.1
ARG FLUTTER_SHA256=4ad17fc8462fbcef2ba19ff4a78c0a16b7147fde1add8578e267ea62cdb92678
ARG SCCACHE_VERSION=0.20.1
ARG SCCACHE_SHA256=c9f6c5a3ae84d9da0956b28c357a365827bda33f3383647fc0b67484c74a5ea9
ARG CARGO_BINSTALL_VERSION=v1.28.0
ARG CARGO_BINSTALL_SHA256=dad3d904258f50b0cc5ac34e6a6e8cefbada8bf65ab3da063faa1d6b534ad28a
# The newest stable versions on crates.io on 2026-12-25; until then every build
# installed whatever was newest that day.
ARG JUST_VERSION=1.60.0
ARG JUST_SHA256=c8f0c3c43a4ad4061857a491dce23427f2828f24cff2ebb6dd8d8024ba79a131
ARG CARGO_NEXTEST_VERSION=0.9.154
ARG CARGO_NEXTEST_SHA256=4168dffaa1d41dd9490c7027e4f59fe654d0a139cebcc96bf418d42c7c4b0e31
ARG CARGO_DENY_VERSION=0.22.3
ARG CARGO_DENY_SHA256=f035cdae94653ba549241b4ef9e442b35649e9f7f5c1ee462381571763a9ff8c
ARG CLAUDE_CODE_VERSION=2.1.332
ARG CODEX_VERSION=0.172.0
ARG OPENCODE_VERSION=1.19.6
# obscura, a headless browser CLI with its own renderer (screenshots without
# Chromium or Playwright), and the sha256 of its obscura-x86_64-linux.tar.gz.
# Verified 2026-11-26: latest tag v0.2.7 (2026-11-26),
# https://github.com/h4ckf0r0day/obscura/releases/tag/v0.2.7; the release has
# no checksum file, so the digest is of the downloaded asset (two downloads
# hashed the same).
ARG OBSCURA_VERSION=0.2.7
ARG OBSCURA_SHA256=11b53d27cd743e00e196e216920e7f3f794cf378e3f1792b8d25d3beabaf9cad
# Language servers (the coder's diagnostics, definition and references tools).
# Go, from go.dev, and the sha256 of its go1.27.5.linux-amd64.tar.gz. Verified
# 2026-12-16: https://go.dev/dl/?mode=json (newest stable, 1.27.5). gopls v0.24.0:
# the proxy.golang.org @latest of golang.org/x/tools/gopls (2026-10-14), whose
# go.mod says go 1.27.0, so it builds with that Go; GOTOOLCHAIN=local keeps it so.
ARG GO_VERSION=1.27.5
ARG GO_SHA256=174b28eaedab04ef98bf14ee72d24122d14f66fcde618c76028b61d9f88fff91
ARG GOPLS_VERSION=v0.24.0
# TypeScript 6.0.3, not the 7.0.2 that npm calls latest: the 7.x native port ships
# no tsserver and typescript-language-server 6.1.0 exits with "Could not find a
# valid TypeScript installation" (run 2026-11-17). Verified 2026-11-17 with
# `npm view`: typescript-language-server 6.1.0 and pyright 1.1.414 are latest.
ARG TYPESCRIPT_VERSION=6.0.3
ARG TYPESCRIPT_LANGUAGE_SERVER_VERSION=6.1.0
ARG PYRIGHT_VERSION=1.1.414
# The six servers of adam-rs ADR 0091 (TOML, YAML, JSON, shell, Dockerfile, C).
# npm versions verified 2026-11-28 with `npm view` (the ticket); taplo 0.10.0 is
# the newest release of tamasfe/taplo on 2026-12-10 (0.10.1, 0.10.2 and 0.11.0
# have no taplo-linux-x86_64.gz asset), and the sha256 is of that asset (two
# downloads hashed the same; upstream publishes no checksum file). shellcheck and
# clangd come from Debian, with no pin.
ARG YAML_LANGUAGE_SERVER_VERSION=2.0.0
ARG VSCODE_LANGSERVERS_EXTRACTED_VERSION=4.10.0
ARG BASH_LANGUAGE_SERVER_VERSION=5.8.1
ARG DOCKERFILE_LANGUAGE_SERVER_VERSION=0.15.0
ARG TAPLO_VERSION=0.10.0
ARG TAPLO_SHA256=8fe196b894ccf9072f98d4e1013a180306e17d244830b03986ee5e8eabeb6156
# Python: the base has none, so python-build-standalone's CPython goes to /opt/python.
# Verified 2026-12-10: release 20261208 is the newest tag of astral-sh/python-build-standalone;
# 3.14.11 is its newest 3.14. The digest is the x86_64-unknown-linux-gnu install_only asset's,
# from that release's SHA256SUMS, and matches the downloaded asset. agent-canvas does not repeat
# these pins: its base image ships Python.
ARG PYTHON_VERSION=3.14.11
ARG PYTHON_BUILD_TAG=20261208
ARG PYTHON_SHA256=042d35ca441d37afc253fd45f4fd73304b76f37f7d94029d6d40811ba0fee144
# Node 26 (LTS "Lithium"), from nodejs.org, verified against its sha256.
# Verified 2026-12-07: https://nodejs.org/dist/v26.14.0/SHASUMS256.txt
# (node-v26.14.0-linux-x64.tar.xz); the downloaded tarball hashed the same.
ARG NODE_VERSION=26.14.0
ARG NODE_SHA256=9d71dc178e15eb59247e7acfc863b1ad501d0c8feffbec81ff775d43cfb0e8f1
# The runtime user created below; toolchains/install.sh creates that user's
# state (Flutter cache, pnpm config, mount-point parents) as it.
ARG TOOLCHAIN_USER=agent
ARG TOOLCHAIN_HOME=/home/agent
# Where the package caches live (see "Package caches" below). agent-canvas does
# not pass it and keeps its caches under the home.
ARG TOOLCHAIN_CACHE=/cache
# The image ships no npm or npx: toolchains/install.sh removes them after the
# last global install. Node, corepack and pnpm stay.
ARG REMOVE_NPM=1

LABEL org.opencontainers.image.source="https://github.com/vymalo/another-agentic-images" \
      org.opencontainers.image.description="Lean workspace: Rust, Flutter/Dart and Node toolchains plus the Claude Code, Codex and OpenCode CLIs on Debian" \
      org.opencontainers.image.licenses="MIT"

# Dev container metadata (containers.dev "image metadata"): the label that
# tools implementing the spec (the reference devcontainer CLI, among others)
# read, so a repository whose devcontainer.json says only
# {"image": ".../workspace:<tag>"} gets the right user. updateRemoteUserUID is
# the spec's default, written out on purpose: on a Linux host the CLI moves
# `agent` to the host user's uid when it bind-mounts a folder (and changes
# nothing when the uids already match). workspaceFolder is NOT an
# image-metadata property (the spec's table), so it cannot be set here; without
# it the CLI mounts the folder at /workspaces/<name>.
# Spec: https://containers.dev/implementors/spec/#image-metadata
LABEL devcontainer.metadata='[{"remoteUser":"agent","containerUser":"agent","updateRemoteUserUID":true}]'

USER root
SHELL ["/bin/bash", "-o", "pipefail", "-c"]

# ---- Base packages -----------------------------------------------------
# What toolchains/install.sh expects from its base (it adds unzip, pkg-config,
# clang, lld, cmake and protobuf-compiler itself). curl + ca-certificates +
# xz-utils: downloads and tarballs. gcc/g++/make/libc6-dev: rustc links with
# cc and build.rs compiles C/C++. libssl-dev: openssl-sys. zip + file: Flutter.
# git + openssh-client: the coder's mirrors and worktrees. tini: PID 1.
# apt-get upgrade: the pinned base is a point release behind the security
# archive between rebuilds (linux-libc-dev, apt, zlib, zstd, pcre2 carried fixable
# HIGH findings on 2026-12-07), so take every fix the archive has now.
RUN apt-get update \
 && apt-get upgrade -y --no-install-recommends \
 && apt-get install -y --no-install-recommends \
      ca-certificates curl xz-utils zip file \
      gcc g++ make libc6-dev libssl-dev \
      git openssh-client tini \
 && rm -rf /var/lib/apt/lists/*

# ---- Runtime user and working directory --------------------------------
# uid/gid 10001, the same as the openhands user in agent-canvas. /work is
# where the coder keeps its mirrors and worktrees.
RUN groupadd --gid 10001 agent \
 && useradd --uid 10001 --gid 10001 --create-home --home-dir /home/agent --shell /bin/bash agent \
 && install -d -o 10001 -g 10001 /work

ENV RUSTUP_HOME=/opt/rustup \
    FLUTTER_HOME=/opt/flutter \
    COREPACK_ENABLE_DOWNLOAD_PROMPT=0
# ~/.cargo/bin first so tools the agent `cargo install`s (CARGO_INSTALL_ROOT,
# below) win; the rustup launchers come from /opt/cargo/bin. Node is in
# /usr/local/bin, already on Debian's PATH.
ENV GOTOOLCHAIN=local
ENV PATH=/home/agent/.cargo/bin:/opt/cargo/bin:/opt/go/bin:/opt/go-tools/bin:/opt/flutter/bin:/opt/flutter/bin/cache/dart-sdk/bin:/opt/obscura/bin:/opt/python/bin:${PATH}

# ---- Toolchains ----------------------------------------------------------
# One RUN, one layer: the chown of /opt and every temporary download happen in
# it, so nothing is duplicated into a second layer.
RUN --mount=type=bind,source=toolchains,target=/toolchains \
    sh /toolchains/install.sh

# ---- Package caches ----------------------------------------------------
# The caches of cargo, Go modules and pnpm live in /cache, not in the home (lost when a
# run's environment is released). A deployment mounts one volume there, shared by
# the owner's deployments: one trust domain, so whatever a run writes there every
# run reads. With nothing mounted /cache is a plain directory owned by agent. A
# mounted volume hides what the image put in /cache, so only the directory exists
# (toolchains/install.sh creates it and points pnpm at it, in its own
# config files) and each tool creates its own subdirectory on first use.
# These ENV lines follow the toolchains RUN on purpose: that RUN installs rustup
# with CARGO_HOME=/opt/cargo.
#   CARGO_HOME: registry, git checkouts, the package-cache lock. rustup's proxies
#     in /opt/cargo/bin (RUSTUP_HOME=/opt/rustup) need nothing in it. rustup puts
#     $CARGO_HOME/bin first on the PATH of everything cargo starts, so keep it empty.
#   CARGO_INSTALL_ROOT: where `cargo install` and cargo-binstall put bin/. Private,
#     in the home: a shared bin/ first on PATH would let one run plant a fake cargo
#     or git for every later run.
# Verified 2026-10-11 by docs, source and running cargo 1.94.1, rustup 1.29.1 and
# cargo-binstall v1.23.0: cargo install and cargo-binstall both take
# CARGO_INSTALL_ROOT before CARGO_HOME (doc.rust-lang.org/cargo/commands/
# cargo-install.html; cargo-binstall crates/bin/src/initialise.rs at v1.23.0);
# cargo creates a missing CARGO_HOME (src/cargo/util/flock.rs, cargo 1.94.0);
# rustup's proxies run with CARGO_HOME elsewhere (src/toolchain.rs, rustup 1.29.0).
# Unverified: the same on the pinned cargo 1.100.0; the smoke test checks it.
ENV DISABLE_AUTOUPDATER=1 \
    OPENCODE_DISABLE_AUTOUPDATE=1 \
    CARGO_HOME=${TOOLCHAIN_CACHE}/cargo \
    CARGO_INSTALL_ROOT=${TOOLCHAIN_HOME}/.cargo \
    GOMODCACHE=${TOOLCHAIN_CACHE}/go/mod
# GOMODCACHE: downloaded Go modules, shared like the cargo registry (one trust
# domain; modules are checked against the checksum database). GOPATH keeps its
# default ~/go, made by go as the runtime user on first use; GOCACHE (the build
# cache) stays private under ~/.cache.

# Layout contract, rule 2: a container runtime creates the missing parents of a
# mount target as root. /workspaces is where the devcontainer CLI mounts a
# folder (/workspaces/<name>); /work/workspaces is the parent of the coder's
# per-run slots (<WORKSPACE_ROOT>/workspaces/<run>), which a dev container binds
# at the same path. Created in a layer of its own, after the toolchains, so the
# cached toolchain layer is reused.
RUN install -d -o 10001 -g 10001 /work/workspaces /workspaces

USER agent
WORKDIR /work

# Smoke test, in a LOGIN shell — the environment the agent actually gets. The
# same list as agent-canvas, minus the ACP adapters it gets from upstream, plus
# the workspace-specific checks (git, ssh, tini, the linker, /work, /cache).
# obscura takes a real screenshot of a page Node serves on 127.0.0.1 (no network).
# The npm lines assert that npm and npx are gone. The cargo lines install a
# crate with no dependencies, offline: CARGO_HOME and CARGO_INSTALL_ROOT do not
# exist in the image, cargo must create them, and the binary must land in the
# private root, not in the cache. The checks then remove what they created, so
# /cache ships empty. The pnpm checks make corepack download pnpm 10.33.0 and
# its default pnpm into ~/.cache/node/corepack; the last step removes that
# cache, so the image ships no pnpm release (each project's `packageManager` is fetched on first use, and
# a deployment's /home/agent volume hid the cache anyway).
RUN bash -lc 'set -e; \
      rustc --version; cargo --version; cargo clippy --version; rustfmt --version; \
      test "$(just --version)" = "just ${JUST_VERSION}"; \
      cargo nextest --version | grep -F "cargo-nextest ${CARGO_NEXTEST_VERSION} "; \
      test "$(cargo deny --version)" = "cargo-deny ${CARGO_DENY_VERSION}"; \
      rustup --version 2>/dev/null | grep -F "rustup ${RUSTUP_VERSION} "; sccache --version; cargo binstall -V; \
      flutter --version; dart --version; node --version; command -v pnpm; \
      claude --version; codex --version; opencode --version; \
      obscura --version; \
      rust-analyzer --version; go version; gopls version; \
      typescript-language-server --version; tsc --version; pyright --version; \
      for c in yaml-language-server vscode-json-language-server bash-language-server docker-langserver shellcheck clangd; do command -v "$c"; done; \
      test -z "$(command -v vscode-markdown-language-server)"; \
      servers="$(dirname "$(dirname "$(readlink -f "$(command -v vscode-json-language-server)")")")"; \
      test -d "$servers/node_modules"; test -z "$(find "$servers" -name domutils)"; \
      test "$(taplo --version)" = "taplo ${TAPLO_VERSION}"; clangd --version; shellcheck --version; \
      test "$(python3 --version)" = "Python ${PYTHON_VERSION}"; test "$(command -v python3)" = /opt/python/bin/python3; \
      test "$(pip cache dir)" = /cache/pip; pip --version; \
      test "$(go env GOTOOLCHAIN)" = local; test ! -e /home/agent/go; \
      test "$(go env GOMODCACHE)" = /cache/go/mod; \
      node -e "require(\"http\").createServer((q,s)=>s.writeHead(200,{\"content-type\":\"text/html\"}).end(\"<h1>obscura</h1>\")).listen(8787,\"127.0.0.1\")" & srv=$!; \
      for _ in $(seq 50); do curl -fs -o /dev/null http://127.0.0.1:8787/ && break; sleep 0.2; done; \
      obscura fetch http://127.0.0.1:8787/ --allow-private-network --screenshot /tmp/s.png; \
      kill "$srv"; test -s /tmp/s.png; rm -f /tmp/s.png; \
      test "$(corepack pnpm@10.33.0 config get store-dir)" = /cache/pnpm-store; \
      test "$(pnpm config get store-dir)" = /cache/pnpm-store; \
      test -z "$(command -v npm)"; test -z "$(command -v npx)"; \
      test ! -e /usr/local/lib/node_modules/npm; test ! -e /usr/local/etc/npmrc; \
      corepack --version; pnpm --version; \
      test -O /cache; test -w /cache; test -k /cache; \
      test "$CARGO_HOME" = /cache/cargo; test "$CARGO_INSTALL_ROOT" = /home/agent/.cargo; \
      env -i HOME=/home/agent /bin/bash -lc "test \"\$CARGO_HOME\" = /cache/cargo && test \"\$CARGO_INSTALL_ROOT\" = /home/agent/.cargo"; \
      s=$(mktemp -d); cargo new --quiet --vcs none --name cachesmoke "$s/p"; \
      cargo install --quiet --offline --path "$s/p"; \
      test -x "$CARGO_INSTALL_ROOT/bin/cachesmoke"; test -d "$CARGO_HOME"; test ! -e "$CARGO_HOME/bin"; \
      rm -rf "$s" "$CARGO_HOME" "$CARGO_INSTALL_ROOT"; test -z "$(ls -A /cache)"; \
      test -O /home/agent/.local/share; \
      git --version; ssh -V; tini --version; cc --version; \
      test -w /work; \
      test -O /work/workspaces; test -O /workspaces; \
      test "$(id -u)" = 10001; \
      rm -rf /home/agent/.cache/node/corepack'

# PID 1 reaping and signal forwarding; no agent process. The coder image adds
# its binary as CMD.
ENTRYPOINT ["tini", "--"]
