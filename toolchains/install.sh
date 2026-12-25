#!/bin/sh
# Shared toolchain recipe for every image in this repo.
#
# Installs Rust, Flutter/Dart, Go, Node tooling, the coding-agent CLIs, the ten
# language servers (rust-analyzer, gopls, typescript-language-server, pyright, taplo,
# yaml-language-server, vscode-json-language-server, bash-language-server,
# docker-langserver, clangd) and the obscura headless browser, and writes /etc/profile.d/10-toolchains.sh. Each
# Dockerfile passes the pins and the runtime user as build ARGs (a RUN step sees
# ARGs as environment variables), then runs this script ONCE, as root, in a
# single RUN:
#
#   RUN --mount=type=bind,source=toolchains,target=/toolchains \
#       sh /toolchains/install.sh
#
# One RUN on purpose: the chown of /opt and every temporary download happen in
# the same layer, so nothing is duplicated into a second layer.
#
# The layout contract lives in CLAUDE.md and holds for every image built here:
# toolchains under /opt (never $HOME), package caches under TOOLCHAIN_CACHE when
# set (else CARGO_HOME at ~/.cargo and the pnpm store under ~/.cache), PATH also
# in /etc/profile.d, tools configured in their own config files, npm postinstalls
# kept, self-updaters off. What stays in each Dockerfile: the base image, the
# runtime user, the ENV lines (a Dockerfile ENV cannot be produced by a script),
# the base packages listed under "Prerequisites", and the smoke test.
#
# Required environment (no defaults: a missing pin must fail the build):
#   RUSTUP_VERSION          rustup itself, e.g. 1.29.4
#   RUSTUP_SHA256           sha256 of its x86_64-unknown-linux-gnu/rustup-init
#   RUST_TOOLCHAIN          rustup toolchain, e.g. 1.100.0
#   FLUTTER_VERSION         Flutter SDK (bundles Dart)
#   FLUTTER_SHA256          sha256 of its flutter_linux_<FLUTTER_VERSION>-stable.tar.xz
#   SCCACHE_VERSION         sccache, without the leading v
#   SCCACHE_SHA256          sha256 of its x86_64-unknown-linux-musl .tar.gz
#   CARGO_BINSTALL_VERSION  cargo-binstall, with the leading v
#   CARGO_BINSTALL_SHA256   sha256 of its x86_64-unknown-linux-musl .tgz
#   JUST_VERSION            just
#   JUST_SHA256             sha256 of its x86_64-unknown-linux-musl .tar.gz
#   CARGO_NEXTEST_VERSION   cargo-nextest
#   CARGO_NEXTEST_SHA256    sha256 of its x86_64-unknown-linux-gnu .tar.gz
#   CARGO_DENY_VERSION      cargo-deny
#   CARGO_DENY_SHA256       sha256 of its x86_64-unknown-linux-musl .tar.gz
#   CLAUDE_CODE_VERSION     @anthropic-ai/claude-code
#   CODEX_VERSION           @openai/codex
#   OPENCODE_VERSION        opencode-ai
#   OBSCURA_VERSION         obscura headless browser, without the leading v
#   OBSCURA_SHA256          sha256 of its obscura-x86_64-linux.tar.gz release asset
#   GO_VERSION              Go toolchain, without the leading go (official tarball)
#   GO_SHA256               sha256 of its go<GO_VERSION>.linux-amd64.tar.gz
#   GOPLS_VERSION           golang.org/x/tools/gopls, with the leading v; must support GO_VERSION
#   TYPESCRIPT_VERSION      typescript (the tsserver that typescript-language-server drives)
#   TYPESCRIPT_LANGUAGE_SERVER_VERSION  typescript-language-server
#   PYRIGHT_VERSION         pyright (a Node program; it does not need the interpreter below)
#   YAML_LANGUAGE_SERVER_VERSION            yaml-language-server
#   VSCODE_LANGSERVERS_EXTRACTED_VERSION    vscode-langservers-extracted (vscode-json-language-server)
#   BASH_LANGUAGE_SERVER_VERSION            bash-language-server
#   DOCKERFILE_LANGUAGE_SERVER_VERSION      dockerfile-language-server-nodejs (docker-langserver)
#   TAPLO_VERSION           taplo, without a leading v (its tags have none)
#   TAPLO_SHA256            sha256 of its taplo-linux-x86_64.gz release asset
#   TOOLCHAIN_USER          runtime user; must already exist
#
# Optional environment:
#   TOOLCHAIN_HOME          runtime user's home         (default /home/$TOOLCHAIN_USER)
#   TOOLCHAIN_UID/_GID      owner of /opt toolchains    (default 10001 / 10001)
#   NODE_VERSION            install Node from nodejs.org into /usr/local. Unset
#   NODE_SHA256               when the base image already ships Node (agent-canvas).
#                             NODE_SHA256 is the linux-x64 .tar.xz digest; required
#                             with NODE_VERSION.
#   PYTHON_VERSION          install CPython from astral-sh/python-build-standalone into
#   PYTHON_BUILD_TAG          /opt/python. Unset all three when the base image already
#   PYTHON_SHA256             ships Python (agent-canvas). PYTHON_VERSION is the CPython
#                             version, PYTHON_BUILD_TAG the release tag (a date), and
#                             PYTHON_SHA256 the digest of its
#                             cpython-<version>+<tag>-x86_64-unknown-linux-gnu-install_only.tar.gz
#                             asset; the other two are required with PYTHON_VERSION.
#   REMOVE_NPM              set to 1 to delete npm and npx once every global package is
#                             installed (workspace). The package managers stay: corepack
#                             (pnpm, yarn) does not need npm. Unset: npm stays (agent-canvas).
#   TOOLCHAIN_CACHE         absolute path of the package-cache directory (workspace:
#                           /cache), where a deployment mounts one shared volume. Unset:
#                           no such directory, the pnpm store stays under ~/.cache.
#                           Set: the directory is created owned by the runtime user,
#                           npm's cache and pnpm's store point into it, and
#                           /etc/profile.d exports CARGO_HOME, CARGO_INSTALL_ROOT and
#                           GOMODCACHE (the Dockerfile sets the same as ENV, after
#                           this RUN).
#
# Prerequisites the Dockerfile must provide (this script only adds the
# toolchain-specific packages below): curl, ca-certificates, git, tar, xz-utils,
# runuser (util-linux), plus what rustc needs to link: a C compiler (gcc or
# clang) and libssl-dev. Only the commands the script itself runs are checked.
#
# amd64 only: Flutter publishes no linux-arm64 SDK tarball.

set -eu

: "${RUSTUP_VERSION:?}" "${RUSTUP_SHA256:?}" "${RUST_TOOLCHAIN:?}" \
  "${FLUTTER_VERSION:?}" "${FLUTTER_SHA256:?}" "${SCCACHE_VERSION:?}" "${SCCACHE_SHA256:?}" \
  "${CARGO_BINSTALL_VERSION:?}" "${CARGO_BINSTALL_SHA256:?}" "${JUST_VERSION:?}" "${JUST_SHA256:?}" \
  "${CARGO_NEXTEST_VERSION:?}" "${CARGO_NEXTEST_SHA256:?}" \
  "${CARGO_DENY_VERSION:?}" "${CARGO_DENY_SHA256:?}" \
  "${CLAUDE_CODE_VERSION:?}" "${CODEX_VERSION:?}" \
  "${OPENCODE_VERSION:?}" "${OBSCURA_VERSION:?}" "${OBSCURA_SHA256:?}" \
  "${GO_VERSION:?}" "${GO_SHA256:?}" "${GOPLS_VERSION:?}" \
  "${TYPESCRIPT_VERSION:?}" "${TYPESCRIPT_LANGUAGE_SERVER_VERSION:?}" "${PYRIGHT_VERSION:?}" \
  "${YAML_LANGUAGE_SERVER_VERSION:?}" "${VSCODE_LANGSERVERS_EXTRACTED_VERSION:?}" \
  "${BASH_LANGUAGE_SERVER_VERSION:?}" "${DOCKERFILE_LANGUAGE_SERVER_VERSION:?}" \
  "${TAPLO_VERSION:?}" "${TAPLO_SHA256:?}" \
  "${TOOLCHAIN_USER:?}"
TOOLCHAIN_HOME="${TOOLCHAIN_HOME:-/home/${TOOLCHAIN_USER}}"
TOOLCHAIN_UID="${TOOLCHAIN_UID:-10001}"
TOOLCHAIN_GID="${TOOLCHAIN_GID:-10001}"
TOOLCHAIN_CACHE="${TOOLCHAIN_CACHE:-}"

# runuser lives in /usr/sbin, which a base image's PATH may not include.
PATH="${PATH}:/usr/local/sbin:/usr/sbin:/sbin"
export PATH
[ "$(id -u)" = 0 ] || { echo "install.sh must run as root" >&2; exit 1; }
[ "$(uname -m)" = x86_64 ] || { echo "install.sh supports linux/amd64 only" >&2; exit 1; }
for cmd in curl git tar xz runuser; do
  command -v "$cmd" >/dev/null 2>&1 || { echo "missing prerequisite: $cmd" >&2; exit 1; }
done
id "$TOOLCHAIN_USER" >/dev/null 2>&1 || { echo "user $TOOLCHAIN_USER does not exist" >&2; exit 1; }
[ -d "$TOOLCHAIN_HOME" ] || { echo "home $TOOLCHAIN_HOME does not exist" >&2; exit 1; }
if [ -n "${NODE_VERSION:-}" ]; then
  : "${NODE_SHA256:?NODE_SHA256 is required with NODE_VERSION}"
fi
if [ -n "${PYTHON_VERSION:-}" ]; then
  : "${PYTHON_BUILD_TAG:?PYTHON_BUILD_TAG is required with PYTHON_VERSION}" \
    "${PYTHON_SHA256:?PYTHON_SHA256 is required with PYTHON_VERSION}"
fi
case "$TOOLCHAIN_CACHE" in
  "" | /?*) ;;
  *) echo "TOOLCHAIN_CACHE must be an absolute path: $TOOLCHAIN_CACHE" >&2; exit 1 ;;
esac

export DEBIAN_FRONTEND=noninteractive
export RUSTUP_HOME=/opt/rustup
export FLUTTER_HOME=/opt/flutter
export COREPACK_ENABLE_DOWNLOAD_PROMPT=0

work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT

# Every download of this script goes through here, so none is used unchecked: a
# missing digest or a file that does not match it ends the build. -f so an HTTP
# error fails. tools/check-pins.sh refuses any other curl in this file. What
# apt, rustup, npm, go and flutter download, they check in their own way
# (docs/images.md, "What checks a download").
fetch() { # fetch <url> <dest> <sha256>
  : "${3:?no sha256 for $1}"
  curl --proto '=https' --tlsv1.2 -fsSL -o "$2" "$1"
  printf '%s  %s\n' "$3" "$2" | sha256sum -c -
}

# ---- System packages the toolchains need -------------------------------
# unzip: Flutter/pub. pkg-config (+ libssl-dev from the prerequisites):
# openssl-sys. clang + lld: bindgen / faster links. cmake: C deps built by
# build.rs. protobuf-compiler: prost/tonic codegen. shellcheck: the diagnostics
# of bash-language-server. clangd: the C and C++ language server, Debian's.
apt-get update
apt-get install -y --no-install-recommends \
  unzip pkg-config clang lld cmake protobuf-compiler shellcheck clangd
rm -rf /var/lib/apt/lists/*

# ---- Node (only when the base image has none) ---------------------------
# nodejs.org's tarball, verified against a pinned sha256, extracted over
# /usr/local exactly like the official node image. Node 25+ no longer bundles corepack, so it is installed from npm below.
if [ -n "${NODE_VERSION:-}" ]; then
  node_tar="node-v${NODE_VERSION}-linux-x64.tar.xz"
  fetch "https://nodejs.org/dist/v${NODE_VERSION}/${node_tar}" "${work}/${node_tar}" "$NODE_SHA256"
  tar -xJf "${work}/${node_tar}" -C /usr/local --strip-components=1 --no-same-owner
  rm -f /usr/local/CHANGELOG.md /usr/local/LICENSE /usr/local/README.md
  rm -f "${work}/${node_tar}"
  [ "$(node --version)" = "v${NODE_VERSION}" ] || { echo "node version mismatch" >&2; exit 1; }
fi
command -v node >/dev/null 2>&1 || { echo "no node: set NODE_VERSION/NODE_SHA256 or use a base that ships it" >&2; exit 1; }
# Node 25 removed corepack from the distribution: install the pinned package.
if ! command -v corepack >/dev/null 2>&1; then
  npm install -g --no-fund --no-audit "corepack@${COREPACK_VERSION:-0.36.0}"
fi
command -v corepack >/dev/null 2>&1 || { echo "node has no corepack" >&2; exit 1; }

# ---- Rust --------------------------------------------------------------
# The rustup-init binary of a fixed release, not the sh.rustup.rs script, which
# changes in place and installs the newest rustup. rustup checks each component
# against the sha256 in the toolchain's manifest. CARGO_HOME=/opt/cargo only for
# the install, so the launchers land in /opt.
fetch "https://static.rust-lang.org/rustup/archive/${RUSTUP_VERSION}/x86_64-unknown-linux-gnu/rustup-init" \
  "${work}/rustup-init" "$RUSTUP_SHA256"
chmod 0755 "${work}/rustup-init"
CARGO_HOME=/opt/cargo "${work}/rustup-init" -y --no-modify-path --profile minimal \
  --default-toolchain "${RUST_TOOLCHAIN}" \
  -c rustfmt -c clippy -c rust-src -c llvm-tools-preview -c rust-analyzer \
  -t wasm32-unknown-unknown

# ---- Cargo tools (release binaries) --------------------------------------
# just, cargo-nextest and cargo-deny from their own releases. cargo-binstall is
# only shipped for the agent's use: the build does not install with it, because
# it takes the newest version and most releases give it nothing to verify.
gh=https://github.com
fetch "${gh}/cargo-bins/cargo-binstall/releases/download/${CARGO_BINSTALL_VERSION}/cargo-binstall-x86_64-unknown-linux-musl.tgz" \
  "${work}/cargo-binstall.tgz" "$CARGO_BINSTALL_SHA256"
fetch "${gh}/casey/just/releases/download/${JUST_VERSION}/just-${JUST_VERSION}-x86_64-unknown-linux-musl.tar.gz" \
  "${work}/just.tgz" "$JUST_SHA256"
fetch "${gh}/nextest-rs/nextest/releases/download/cargo-nextest-${CARGO_NEXTEST_VERSION}/cargo-nextest-${CARGO_NEXTEST_VERSION}-x86_64-unknown-linux-gnu.tar.gz" \
  "${work}/cargo-nextest.tgz" "$CARGO_NEXTEST_SHA256"
deny_base="cargo-deny-${CARGO_DENY_VERSION}-x86_64-unknown-linux-musl"
fetch "${gh}/EmbarkStudios/cargo-deny/releases/download/${CARGO_DENY_VERSION}/${deny_base}.tar.gz" \
  "${work}/cargo-deny.tgz" "$CARGO_DENY_SHA256"
# The trap above removes these files with the rest of $work.
tar -xzf "${work}/cargo-binstall.tgz" -C "$work" cargo-binstall
tar -xzf "${work}/just.tgz" -C "$work" just
tar -xzf "${work}/cargo-nextest.tgz" -C "$work" cargo-nextest
tar -xzf "${work}/cargo-deny.tgz" -C "$work" --strip-components=1 "${deny_base}/cargo-deny"
for tool in cargo-binstall just cargo-nextest cargo-deny; do
  install -m 0755 "${work}/${tool}" "/opt/cargo/bin/${tool}"
done

# ---- sccache (binary only; the S3 backend is wired by the deployment) ---
sccache_base="sccache-v${SCCACHE_VERSION}-x86_64-unknown-linux-musl"
fetch "https://github.com/mozilla/sccache/releases/download/v${SCCACHE_VERSION}/${sccache_base}.tar.gz" \
  "${work}/sccache.tar.gz" "$SCCACHE_SHA256"
tar -xzf "${work}/sccache.tar.gz" -C "$work"
install -m 0755 "${work}/${sccache_base}/sccache" /usr/local/bin/sccache
rm -rf "${work:?}/${sccache_base:?}" "${work}/sccache.tar.gz"

# ---- obscura (headless browser with its own renderer, no Chromium) -------
# For screenshots of a site the agent serves on 127.0.0.1:
#   obscura fetch http://127.0.0.1:3000 --allow-private-network --screenshot shot.png
# The release asset carries `obscura` and `obscura-worker` (which `obscura
# scrape` looks for next to `obscura`), so both go in one directory. They need
# only glibc 2.35+ and libgcc_s, and bundle their fonts (Liberation, DejaVu,
# Noto Color Emoji): no fontconfig or font packages. Upstream publishes no
# checksum file; OBSCURA_SHA256 is the asset's own digest.
obscura_tar="obscura-x86_64-linux.tar.gz"
fetch "https://github.com/h4ckf0r0day/obscura/releases/download/v${OBSCURA_VERSION}/${obscura_tar}" \
  "${work}/${obscura_tar}" "$OBSCURA_SHA256"
install -d /opt/obscura/bin
tar -xzf "${work}/${obscura_tar}" -C /opt/obscura/bin --no-same-owner obscura obscura-worker
rm -f "${work}/${obscura_tar}"
[ "$(/opt/obscura/bin/obscura --version)" = "obscura ${OBSCURA_VERSION}" ] \
  || { echo "obscura version mismatch" >&2; exit 1; }

# ---- Go and gopls (the Go language server) -------------------------------
# The official tarball, verified against a pinned sha256, extracted to /opt/go
# (root-owned: nothing at run time writes to the toolchain). gopls is built with
# that Go into /opt/go-tools/bin, with a throwaway GOPATH, module cache and build
# cache under $work, removed below: the layer keeps only the binary.
# GOTOOLCHAIN=local so no Go downloads another toolchain, here or at run time.
go_tar="go${GO_VERSION}.linux-amd64.tar.gz"
fetch "https://go.dev/dl/${go_tar}" "${work}/${go_tar}" "$GO_SHA256"
tar -xzf "${work}/${go_tar}" -C /opt --no-same-owner
rm -f "${work}/${go_tar}"
[ "$(GOTOOLCHAIN=local /opt/go/bin/go env GOVERSION)" = "go${GO_VERSION}" ] \
  || { echo "go version mismatch" >&2; exit 1; }
install -d /opt/go-tools/bin
env GOTOOLCHAIN=local GOBIN=/opt/go-tools/bin \
  GOPATH="${work}/gopath" GOMODCACHE="${work}/gomod" GOCACHE="${work}/gocache" \
  /opt/go/bin/go install "golang.org/x/tools/gopls@${GOPLS_VERSION}"
# The module cache is read-only on purpose; root may still remove it.
rm -rf "${work}/gopath" "${work}/gomod" "${work}/gocache"
[ -x /opt/go-tools/bin/gopls ] || { echo "gopls was not built" >&2; exit 1; }

# ---- Flutter SDK (bundles Dart) ----------------------------------------
fetch "https://storage.googleapis.com/flutter_infra_release/releases/stable/linux/flutter_linux_${FLUTTER_VERSION}-stable.tar.xz" \
  "${work}/flutter.tar.xz" "$FLUTTER_SHA256"
tar -xJf "${work}/flutter.tar.xz" -C /opt
rm -f "${work}/flutter.tar.xz"
git config --system --add safe.directory /opt/flutter

# ---- pnpm/yarn shims ----------------------------------------------------
corepack enable

# ---- Coding agents: Claude Code, Codex and OpenCode CLIs -----------------
# Scripts stay enabled: Claude Code's and OpenCode's postinstalls select their
# native binaries. Their self-updaters are switched off below (root-owned
# install; versions move only through the pins).
npm install -g --no-fund --no-audit \
  "@anthropic-ai/claude-code@${CLAUDE_CODE_VERSION}" \
  "@openai/codex@${CODEX_VERSION}" \
  "opencode-ai@${OPENCODE_VERSION}"

# ---- Language servers on Node ------------------------------------------------
# TypeScript and Python (pyright), then YAML, JSON, shell and Dockerfile
# (adam-rs ADR 0091). vscode-langservers-extracted also brings the CSS, HTML and
# ESLint servers. Its Markdown server is removed below.
# rust-analyzer comes with rustup above and gopls with Go. typescript-language-
# server needs a typescript that has a tsserver, and the TypeScript 7 native
# port ships none (verified 2026-11-17: the server refuses to start with 7.0.2),
# so TYPESCRIPT_VERSION stays on 6.x. pyright is a Node program: no Python
# interpreter is added, so it cannot see a project's installed packages.
npm install -g --no-fund --no-audit \
  "typescript@${TYPESCRIPT_VERSION}" \
  "typescript-language-server@${TYPESCRIPT_LANGUAGE_SERVER_VERSION}" \
  "pyright@${PYRIGHT_VERSION}" \
  "yaml-language-server@${YAML_LANGUAGE_SERVER_VERSION}" \
  "vscode-langservers-extracted@${VSCODE_LANGSERVERS_EXTRACTED_VERSION}" \
  "bash-language-server@${BASH_LANGUAGE_SERVER_VERSION}" \
  "dockerfile-language-server-nodejs@${DOCKERFILE_LANGUAGE_SERVER_VERSION}"
# No Markdown server: nothing starts it, and it alone needs domutils 3, which has
# CVE-2026-145164 and CVE-2026-145165 (HIGH; fixed in 4.1.0, which its parents do
# not accept). 4.10.0 is the newest release of the package (verified 2026-12-23).
# These packages serve only that server. Read the list again when the pin moves.
vscode_servers="$(npm root -g)/vscode-langservers-extracted"
for package in vscode-markdown-languageservice node-html-parser css-select css-what \
               domutils dom-serializer domhandler domelementtype entities nth-check \
               boolbase he picomatch; do
  [ -d "${vscode_servers}/node_modules/${package}" ] \
    || { echo "vscode-langservers-extracted no longer brings ${package}" >&2; exit 1; }
  rm -r "${vscode_servers:?}/node_modules/${package:?}"
done
rm -r "${vscode_servers:?}/lib/markdown-language-server" \
  "${vscode_servers:?}/bin/vscode-markdown-language-server" \
  "$(npm prefix -g)/bin/vscode-markdown-language-server"
npm cache clean --force

# ---- taplo (the TOML language server) -------------------------------------
# The static binary of a tamasfe/taplo release, into /usr/local/bin. The npm
# package @taplo/cli is a WebAssembly build, so it is not used. The release has
# no checksum file: TAPLO_SHA256 is the digest of the asset itself.
taplo_gz="taplo-linux-x86_64.gz"
fetch "https://github.com/tamasfe/taplo/releases/download/${TAPLO_VERSION}/${taplo_gz}" "${work}/${taplo_gz}" "$TAPLO_SHA256"
gzip -dc "${work}/${taplo_gz}" > "${work}/taplo"
install -m 0755 "${work}/taplo" /usr/local/bin/taplo
rm -f "${work}/${taplo_gz}" "${work}/taplo"
[ "$(taplo --version)" = "taplo ${TAPLO_VERSION}" ] || { echo "taplo version mismatch" >&2; exit 1; }

# ---- Python (only when the base image has none) ---------------------------
# python-build-standalone's install_only tarball, verified against a pinned
# sha256 (upstream's SHA256SUMS lists it), extracted to /opt/python, root-owned:
# `pip install` outside a virtual environment fails with EACCES, as `npm i -g`
# does, so projects use a venv or `pip install --user`. pip's own version check
# (a self-updater) is off in /etc/pip.conf; the cache goes under TOOLCHAIN_CACHE
# in the cache block below. The base image's own Python, when it has one, is left alone.
if [ -n "${PYTHON_VERSION:-}" ]; then
  py_tar="cpython-${PYTHON_VERSION}+${PYTHON_BUILD_TAG}-x86_64-unknown-linux-gnu-install_only.tar.gz"
  fetch "https://github.com/astral-sh/python-build-standalone/releases/download/${PYTHON_BUILD_TAG}/$(printf '%s' "$py_tar" | sed 's/+/%2B/')" \
    "${work}/python.tar.gz" "$PYTHON_SHA256"
  mkdir "${work}/python-x"
  tar -xzf "${work}/python.tar.gz" -C "${work}/python-x" --no-same-owner
  mv "${work}/python-x/python" /opt/python
  rm -rf "${work}/python.tar.gz" "${work}/python-x"
  [ "$(/opt/python/bin/python3 --version)" = "Python ${PYTHON_VERSION}" ] \
    || { echo "python version mismatch" >&2; exit 1; }
  printf '[global]\ndisable-pip-version-check = true\n' > /etc/pip.conf
fi

# ---- No npm in the final image (REMOVE_NPM=1) ----------------------------
# Every `npm install -g` is done, so npm has no job left: remove it and its link
# files, with the config and logs it wrote. Node, corepack and the installed
# global tools stay. This must run in this same RUN, or the files would stay in a
# lower layer. The smoke test asserts that npm and npx are gone.
if [ "${REMOVE_NPM:-}" = 1 ]; then
  rm -rf /usr/local/lib/node_modules/npm /usr/local/bin/npm /usr/local/bin/npx \
    /usr/local/etc/npmrc /root/.npm
  hash -r  # dash remembers where it found npm; forget it before looking again
  ! command -v npm >/dev/null 2>&1 || { echo "npm is still on the PATH" >&2; exit 1; }
  ! command -v npx >/dev/null 2>&1 || { echo "npx is still on the PATH" >&2; exit 1; }
fi

# The agent runs as the runtime user (uid 10001) and may add toolchains or
# components, or let Flutter update its cache at run time (lost on restart,
# but it must not fail on permissions).
chown -R "${TOOLCHAIN_UID}:${TOOLCHAIN_GID}" /opt/rustup /opt/cargo /opt/flutter

# Login shells: Debian's /etc/profile resets PATH for non-root users, and agent
# terminals run login shells, so the Dockerfile's ENV would be lost there.
# Re-export it from profile.d, which /etc/profile sources afterwards.
cat > /etc/profile.d/10-toolchains.sh <<'EOF'
export RUSTUP_HOME=/opt/rustup
export FLUTTER_HOME=/opt/flutter
export COREPACK_ENABLE_DOWNLOAD_PROMPT=0
export DISABLE_AUTOUPDATER=1
export OPENCODE_DISABLE_AUTOUPDATE=1
export GOTOOLCHAIN=local
case ":$PATH:" in *:/opt/cargo/bin:*) ;; *) PATH="$HOME/.cargo/bin:/opt/cargo/bin:/opt/go/bin:/opt/go-tools/bin:/opt/flutter/bin:/opt/flutter/bin/cache/dart-sdk/bin:/opt/obscura/bin:$PATH" ;; esac
export PATH
EOF
if [ -n "${PYTHON_VERSION:-}" ]; then
  cat >> /etc/profile.d/10-toolchains.sh <<'EOF'
case ":$PATH:" in *:/opt/python/bin:*) ;; *) PATH="/opt/python/bin:$PATH"; export PATH ;; esac
EOF
fi

# ---- Package caches (only when TOOLCHAIN_CACHE is set) -------------------
# A deployment mounts one volume at TOOLCHAIN_CACHE, and a mount hides whatever
# the image put there, so only the directory itself is created (a missing mount
# target would be root-owned); each tool makes its own subdirectory on first
# use. After the `npm install -g` and `npm cache clean` above, which must not
# write into the cache.
#   cargo: CARGO_HOME is the shared cache (registry, git checkouts, package-cache
#     lock); CARGO_INSTALL_ROOT keeps what `cargo install` and cargo-binstall
#     install private, under the runtime user's home. rustup puts $CARGO_HOME/bin
#     first on the PATH of everything cargo starts, so nothing may install there.
#   go: GOMODCACHE is the shared cache (downloaded modules, verified against the
#     checksum database by default). GOPATH keeps its default, ~/go, which the go
#     command creates on first use as the runtime user: nothing is made here, so
#     no root-owned directory appears under the home. GOCACHE (the build cache)
#     stays private under ~/.cache: it is not a package cache, and sharing it
#     would hand compiled objects from one run to every other.
#   pip: `cache-dir` in /etc/pip.conf (pip's own config file), only with PYTHON_VERSION.
#   npm: `cache` in the global npmrc of Node's prefix (<prefix>/etc/npmrc),
#     written by npm itself, which also creates etc/. Not an npm_config_* env var.
#     Not written when REMOVE_NPM=1: there is no npm.
#   pnpm: the store, below, in the same place as without a cache directory.
# Mode 1777: a dev container that gives the runtime user the host's uid
# (updateRemoteUserUID) must still create its cache directories here.
if [ -n "$TOOLCHAIN_CACHE" ]; then
  install -d -m 1777 -o "$TOOLCHAIN_UID" -g "$TOOLCHAIN_GID" "$TOOLCHAIN_CACHE"
  if [ "${REMOVE_NPM:-}" != 1 ]; then
    npm config set cache "${TOOLCHAIN_CACHE}/npm" --location=global
  fi
  if [ -n "${PYTHON_VERSION:-}" ]; then
    printf 'cache-dir = %s/pip\n' "$TOOLCHAIN_CACHE" >> /etc/pip.conf
  fi
  cat >> /etc/profile.d/10-toolchains.sh <<EOF
export CARGO_HOME=${TOOLCHAIN_CACHE}/cargo
export CARGO_INSTALL_ROOT=${TOOLCHAIN_HOME}/.cargo
export GOMODCACHE=${TOOLCHAIN_CACHE}/go/mod
EOF
fi

# ---- Runtime-user state, created as that user ---------------------------
as_user() {
  runuser -u "$TOOLCHAIN_USER" -- env \
    HOME="$TOOLCHAIN_HOME" \
    PATH="/opt/flutter/bin:/opt/flutter/bin/cache/dart-sdk/bin:${PATH}" \
    RUSTUP_HOME=/opt/rustup FLUTTER_HOME=/opt/flutter \
    "$@"
}

# Flutter's first run (tool snapshot) + the web artifacts, as the runtime user
# so its cache is owned correctly. Analytics off.
as_user flutter config --no-analytics --no-cli-animations
as_user dart --disable-analytics
as_user flutter precache --web --no-android --no-ios --no-linux --no-macos --no-windows --no-fuchsia

# Parents of the deployment's nested mount points, created as the runtime user.
# A container runtime creates any missing parent of a mount target as root, so
# mounting ~/.local/share/opencode without this leaves ~/.local and
# ~/.local/share root-owned and every other tool writing there (pipx, uv
# tools, CLIs' data dirs) fails with EACCES.
as_user mkdir -p "${TOOLCHAIN_HOME}/.local/share" "${TOOLCHAIN_HOME}/.local/bin"

# pnpm's store location, in pnpm's OWN global config, not an
# `npm_config_store_dir` env var: npm reads every npm_config_* too and warns
# "Unknown env config store-dir" on each run. Two files, because the format
# changed between majors (verified): pnpm 10 reads the ini `rc` and ignores
# config.yaml; pnpm 12 reads `config.yaml` (storeDir) and ignores `rc`.
# corepack picks each project's own `packageManager` version, so both must work.
# The store is under TOOLCHAIN_CACHE when set, else under ~/.cache.
pnpm_store="${TOOLCHAIN_CACHE:-${TOOLCHAIN_HOME}/.cache}/pnpm-store"
as_user mkdir -p "${TOOLCHAIN_HOME}/.config/pnpm"
printf 'store-dir=%s\n' "$pnpm_store" \
  | as_user tee "${TOOLCHAIN_HOME}/.config/pnpm/rc" >/dev/null
printf 'storeDir: %s\n' "$pnpm_store" \
  | as_user tee "${TOOLCHAIN_HOME}/.config/pnpm/config.yaml" >/dev/null
