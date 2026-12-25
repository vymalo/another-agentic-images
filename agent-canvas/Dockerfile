# syntax=docker/dockerfile:1
#
# ghcr.io/vymalo/another-agentic-images/agent-canvas — OpenHands Agent Canvas with
# the Rust + Flutter/Dart + Node toolchains baked in.
#
# Why: the upstream image ships Node, Python, git and gcc, but no Rust or
# Flutter. Its agent then installs them itself at run time, into $HOME on the
# container filesystem, so every pod restart throws them away and the next
# task reinstalls them (minutes, and a hard dependency on upstream mirrors
# mid-task). Same "build once, heavy; reuse everywhere, fast" reasoning as
# github.com/vymalo/arc-runners.
#
# Layout rule: toolchains live under /opt, NEVER under $HOME. The deployment
# (home-os, charts/apps `agent-canvas`) mounts PVC subPaths over parts of
# /home/openhands (~/.openhands, ~/workspace, ~/.cargo), and a mount shadows
# whatever the image put at that path — a toolchain baked into ~/.cargo would
# be invisible at run time. Only the rustup launchers and the toolchains are
# in /opt; CARGO_HOME is deliberately left at its default (~/.cargo) so the
# crate registry/git caches and any `cargo install`ed tools land on the PVC
# and survive restarts.
#
# Pins mirror what the consuming repos' CI uses:
#   RUST_TOOLCHAIN   — vaam-apps rust-toolchain.toml (channel = "1.100.0").
#   FLUTTER_VERSION  — vymalo/arc-runners FLUTTER_VERSION.
#   SCCACHE_VERSION, CARGO_BINSTALL_VERSION — vymalo/arc-runners.
# pnpm is NOT pinned here: corepack resolves each project's own
# `packageManager` (vaam-apps: pnpm@10.33.0).
#
# amd64 is the only platform built (netcup is x86_64, and Flutter publishes
# no linux-arm64 SDK tarball).
#
# The install recipe (apt deps, rustup, cargo-binstall tools, sccache, obscura,
# Flutter, corepack, the npm CLIs, profile.d, the runtime user's config files) is NOT in
# this file: it is toolchains/install.sh, shared with the workspace image so the
# two provide exactly the same tools. This Dockerfile keeps the base, the pins,
# the ENV lines and the smoke test. Build from the REPO ROOT:
#   docker buildx build -f agent-canvas/Dockerfile .

ARG AGENT_CANVAS_VERSION=1.24.0
ARG AGENT_CANVAS_DIGEST=sha256:ad0829a7082a71ddfd2d16c1fae5a2172e4ca5a34eba7f03b69bd5b9b1bc54d7
FROM ghcr.io/openhands/agent-canvas:${AGENT_CANVAS_VERSION}@${AGENT_CANVAS_DIGEST}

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
# Coding-agent CLIs (for signing in and for terminal use). The ACP adapters
# Agent Canvas drives them through are NOT installed here — upstream already
# bundles them (see the install step). Resolved from the npm registry; bump
# deliberately (Claude Code's auto-updater is disabled — root-owned install).
ARG CLAUDE_CODE_VERSION=2.1.332
ARG CODEX_VERSION=0.172.0
# OpenCode (npm `opencode-ai`): the TUI/CLI, `opencode serve`/`web`, and
# `opencode acp` (ACP over stdio) — the coding engine another-agentic-platform's
# harness drives. Its postinstall selects the native binary, so scripts stay on.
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
# The runtime user the base image already has. toolchains/install.sh creates
# that user's state (Flutter cache, pnpm config, mount-point parents) as it.
ARG TOOLCHAIN_USER=openhands
ARG TOOLCHAIN_HOME=/home/openhands

LABEL org.opencontainers.image.source="https://github.com/vymalo/another-agentic-images" \
      org.opencontainers.image.description="OpenHands Agent Canvas with Rust, Flutter/Dart and Node toolchains baked in" \
      org.opencontainers.image.licenses="MIT"

USER root
SHELL ["/bin/bash", "-o", "pipefail", "-c"]

ENV RUSTUP_HOME=/opt/rustup \
    FLUTTER_HOME=/opt/flutter \
    COREPACK_ENABLE_DOWNLOAD_PROMPT=0
# ~/.cargo/bin first so tools the agent `cargo install`s (persisted on the
# PVC) win over nothing else; the rustup launchers come from /opt/cargo/bin.
ENV GOTOOLCHAIN=local
ENV PATH=/home/openhands/.cargo/bin:/opt/cargo/bin:/opt/go/bin:/opt/go-tools/bin:/opt/flutter/bin:/opt/flutter/bin/cache/dart-sdk/bin:/opt/obscura/bin:${PATH}

# ---- Toolchains ----------------------------------------------------------
# Upstream ships Node (and corepack), Python, git and gcc, so the script only
# adds the toolchain packages, Rust, Flutter and the CLIs (NODE_VERSION is
# unset on purpose: no second Node; PYTHON_VERSION is unset too: no second Python).
#
# Coding agents: upstream already ships the ACP adapters Agent Canvas drives:
# /acp-node holds @agentclientprotocol/claude-agent-acp and
# @agentclientprotocol/codex-acp (plus @google/gemini-cli), exposed as
# /usr/local/bin/{claude-agent-acp,codex-acp,gemini} wrappers. Those are the
# versions Agent Canvas is released against, so the script leaves them alone
# (installing ours collided: "File exists: /usr/local/bin/codex-acp"). What
# upstream lacks is the standalone CLIs you sign in with — `claude` (/login)
# and `codex login` — so a user `npm i -g` hit EACCES on this root-owned prefix
# (and would be lost on restart anyway). The adapters read the same on-disk
# logins the CLIs write ($CLAUDE_CONFIG_DIR/.credentials.json,
# ~/.codex/auth.json), which the deployment persists; nothing here is baked
# into the image. OpenCode keeps its login in ~/.local/share/opencode/auth.json
# (plus sessions and logs there), config in ~/.config/opencode and cache in
# ~/.cache/opencode — also for the deployment to persist.
RUN --mount=type=bind,source=toolchains,target=/toolchains \
    sh /toolchains/install.sh

ENV DISABLE_AUTOUPDATER=1 \
    OPENCODE_DISABLE_AUTOUPDATE=1

USER openhands

# Smoke test, in a LOGIN shell — the environment the agent actually gets.
# obscura takes a real screenshot of a page Node serves on 127.0.0.1 (no network).
RUN bash -lc 'set -e; \
      rustc --version; cargo --version; cargo clippy --version; rustfmt --version; \
      test "$(just --version)" = "just ${JUST_VERSION}"; \
      cargo nextest --version | grep -F "cargo-nextest ${CARGO_NEXTEST_VERSION} "; \
      test "$(cargo deny --version)" = "cargo-deny ${CARGO_DENY_VERSION}"; \
      rustup --version 2>/dev/null | grep -F "rustup ${RUSTUP_VERSION} "; sccache --version; cargo binstall -V; \
      flutter --version; dart --version; node --version; command -v pnpm; \
      claude --version; codex --version; opencode --version; command -v claude-agent-acp; command -v codex-acp; \
      obscura --version; \
      rust-analyzer --version; go version; gopls version; \
      typescript-language-server --version; tsc --version; pyright --version; \
      for c in yaml-language-server vscode-json-language-server bash-language-server docker-langserver shellcheck clangd; do command -v "$c"; done; \
      test -z "$(command -v vscode-markdown-language-server)"; \
      servers="$(dirname "$(dirname "$(readlink -f "$(command -v vscode-json-language-server)")")")"; \
      test -d "$servers/node_modules"; test -z "$(find "$servers" -name domutils)"; \
      test "$(taplo --version)" = "taplo ${TAPLO_VERSION}"; clangd --version; shellcheck --version; \
      python3 --version; test ! -e /opt/python; \
      test "$(go env GOTOOLCHAIN)" = local; test ! -e /home/openhands/go; \
      node -e "require(\"http\").createServer((q,s)=>s.writeHead(200,{\"content-type\":\"text/html\"}).end(\"<h1>obscura</h1>\")).listen(8787,\"127.0.0.1\")" & srv=$!; \
      for _ in $(seq 50); do curl -fs -o /dev/null http://127.0.0.1:8787/ && break; sleep 0.2; done; \
      obscura fetch http://127.0.0.1:8787/ --allow-private-network --screenshot /tmp/s.png; \
      kill "$srv"; test -s /tmp/s.png; rm -f /tmp/s.png; \
      test "$(corepack pnpm@10.33.0 config get store-dir)" = /home/openhands/.cache/pnpm-store; \
      test "$(pnpm config get store-dir)" = /home/openhands/.cache/pnpm-store; \
      test -O /home/openhands/.local/share; \
      test "$(id -u)" = 10001'
