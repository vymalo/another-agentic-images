# The images and what is in them

Container images for the another-agentic family and for self-hosting OpenHands
Agent Canvas, with toolchains baked in. Renamed from `vymalo/openhand-images`
on 2026-09-28.

| Image | Source | Consumed by |
|---|---|---|
| `ghcr.io/vymalo/another-agentic-images/agent-canvas` | `agent-canvas/Dockerfile` | `WhyThatFunction/home-os`, `charts/apps/values.yaml`, Application `agent-canvas` (netcup) |
| `ghcr.io/vymalo/another-agentic-images/workspace` | `workspace/Dockerfile` | the adam-rs coder agent (`vymalo/another-adam-rs`): its base image, and (planned, its slice 7b) the default dev container for a repository without a `devcontainer.json` |
| `ghcr.io/vymalo/another-agentic-images/app-factory` | `app-factory/Dockerfile` | App Factory workspace containers (`another-agentic-system` `compose.factory.yaml`, App Factory coder / dev containers) |

`agent-canvas` is upstream `ghcr.io/openhands/agent-canvas` (pinned by tag
**and** digest). It adds Rust, Flutter/Dart, corepack, sccache, the Claude Code,
Codex and OpenCode CLIs, and the obscura headless browser (screenshots without
Chromium). It also adds ten language servers:

- rust-analyzer;
- typescript-language-server with `typescript`. `TYPESCRIPT_VERSION` stays on
  6.x, as 7.x ships no `tsserver`;
- pyright on Node, which does not need an interpreter;
- Go with gopls (`/opt/go`, `/opt/go-tools`, `GOTOOLCHAIN=local`);
- the six of adam-rs ADR 0091: taplo (a release binary in `/usr/local/bin`),
  yaml-language-server, vscode-json-language-server, bash-language-server (with
  Debian's shellcheck), docker-langserver and Debian's clangd.

`workspace` is the same toolchains on a bare `debian:trixie-slim` (pinned by
tag **and** digest). It has Node 26, git, ssh and tini. It has no Agent Canvas
and no agent process. Its user is `agent` (10001) and its directory is `/work`.

`workspace` is also a **dev container base** (containers.dev). It carries a
`devcontainer.metadata` label (`remoteUser`/`containerUser` `agent`,
`updateRemoteUserUID`). User 10001 owns the mount-point parents
`/work/workspaces` and `/workspaces`. `workspaceFolder` is not an image-metadata
property, so the image cannot set it. `tools/check-devcontainer.sh` (run by
`workspace.yml` after the build) proves the devcontainer CLI can use the image.

**Python.** `workspace` has a pinned CPython (python-build-standalone, sha256-checked) in `/opt/python`, because its
Debian base has none. `agent-canvas` keeps the Python its upstream base ships and installs none, so the pin (`PYTHON_VERSION`,
`PYTHON_BUILD_TAG`, `PYTHON_SHA256`) is in `workspace/Dockerfile` only. The install is root-owned: use a virtual
environment or `pip install --user`. pip's cache is `/cache/pip` and its version check is off, both set in `/etc/pip.conf`.
There is no linux/arm64 build (the owner decided that on 2026-12-10).

**What checks a download.** Every file `toolchains/install.sh` downloads goes through its `fetch` function, which
compares it with a sha256 pinned in the Dockerfiles. A mismatch ends the build, and `tools/check-pins.sh` refuses a
download that skips it. The digests come from the publisher, except for three tools whose releases have no checksum
file. For `cargo-binstall`, we verified the minisign signature by hand when we pinned the digest. For `obscura` and
`taplo`, the digest is only that of the file we downloaded. The package managers check the rest themselves:

- rustup compares each component with the sha256 in the toolchain's manifest, which it reads over TLS;
- npm uses the registry's integrity hashes, Go its checksum database, and apt Debian's signatures;
- `flutter precache` compares each web artifact only with the MD5 that its download server sends, so that step relies
  on TLS (*verified 2026-12-25*, `flutter_tools/lib/src/cache.dart` at `3.50.1`).

**Both run one script, `toolchains/install.sh`** (bind-mounted by each
Dockerfile, run once as root). The recipe lives there; each Dockerfile keeps its
base, the version `ARG`s, the `ENV` lines and the smoke test. Every tool change
goes in the script, and in **both** Dockerfiles' pins and smoke tests.
`tools/check-pins.sh` (run by every image workflow) fails if the shared pins differ, and if
README.md's pinned-tools table is not what `tools/pins-table.sh` generates from the Dockerfiles.
`tools/check-language-servers.sh <image>` (run by both workflows after the build)
proves the ten servers answer. It runs with no network, as the runtime user, with one
fixture per language in `tools/lsp-fixtures/` that holds a deliberate error. It is driven by
`tools/lsp-probe.mjs` (Node standard library only). A new language server needs a
fixture and a line in that script.

`app-factory` (`app-factory/Dockerfile`, workflow `.github/workflows/app-factory.yml`)
extends `ghcr.io/vymalo/another-agentic-images/workspace` via `ARG BASE_IMAGE`
(keeping `workspace/Dockerfile`, `agent-canvas/Dockerfile`, `toolchains/install.sh`,
and `tools/check-pins.sh` untouched). It installs pinned `fsp`, `cratestack`,
`sqlx-cli`, `flutter_rust_bridge_codegen` and `cargo-ndk` (into `/opt/cargo`
with a temporary `CARGO_HOME` so `/cache` remains empty), the Rust Android
targets (`aarch64-linux-android`, `armv7-linux-androideabi`,
`x86_64-linux-android`; `wasm32-unknown-unknown` is the base's), `openjdk-21-jdk-headless`,
and Android SDK `cmdline-tools` + `platform-tools` + `platforms;android-36` +
`build-tools;36.1.0` + `ndk;28.2.13676358` under
`/opt/android-sdk` (owned by `10001:10001`, with `ANDROID_NDK_HOME` set), with
`/etc/profile.d/20-app-factory.sh`
and zero Kubernetes/Helm/CNPG tools. Its workflow runs `check-devcontainer.sh`,
`check-language-servers.sh`, a login-shell smoke test, and a dedicated Dart LSP
probe (`dart language-server --protocol=lsp`) against `app-factory/lsp-fixture/`.

> Renamed from `vymalo/openhand-images` on 2026-09-28. Images now publish to `ghcr.io/vymalo/another-agentic-images/...`; the old `ghcr.io/vymalo/openhand-images/agent-canvas` package keeps its existing tags but receives no new ones.

## Related

- arc42: [building block view](architecture/05-building-block-view.md) · [glossary](architecture/12-glossary.md)
