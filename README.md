# another-agentic-images

Container images for the another-agentic family (another-agentic-platform, another-agentic-system) and for self-hosting [OpenHands](https://github.com/OpenHands/OpenHands) Agent Canvas, with the toolchains already in them.

| Image | What | Base | Tags | Consumed by |
|---|---|---|---|---|
| [`agent-canvas`](#agent-canvas) | OpenHands Agent Canvas plus the toolchains | upstream `ghcr.io/openhands/agent-canvas` | `<agent-canvas version>-<sha7>` (immutable); `<version>` and `latest` (moving) | `WhyThatFunction/home-os` (Application `agent-canvas`) |
| [`workspace`](#workspace) | The same toolchains, no Agent Canvas: the runtime for coder agents, and a [dev container](#use-it-as-a-dev-container) base | `debian:trixie-slim` | `<rust toolchain>-<sha7>` (immutable); `latest` (moving) | the adam-rs coder and its run pods; any repository's `devcontainer.json` |
| [`app-factory`](#app-factory) | `workspace` extended with App Factory tooling (`fsp`, `cratestack`, `sqlx`, `flutter_rust_bridge_codegen`, `cargo-ndk`, OpenJDK 21, Android SDK + NDK) | `ghcr.io/vymalo/another-agentic-images/workspace` | `<rust toolchain>-<sha7>` (immutable); `latest` (moving) | the App Factory coder agents (`another-agentic-system` `compose.factory.yaml`) |

`agent-canvas` and `workspace` run the same install script, [`toolchains/install.sh`](toolchains/install.sh), so they provide identical base tools. `app-factory` layers App Factory tools on top of `workspace`. Build from the repo root: `docker buildx build -f <image>/Dockerfile .`

## Pinned tools

Every tool the images bake in and the `ARG` that pins it, generated from the Dockerfiles by [`tools/pins-table.sh`](tools/pins-table.sh). `tools/check-pins.sh` fails when this table and the Dockerfiles disagree; the shared pins must also be equal in `agent-canvas` and `workspace`, and `app-factory` inherits them from its `workspace` base.

<!-- pins:start -->
| Tool | `ARG` | `agent-canvas` | `workspace` | `app-factory` |
|---|---|---|---|---|
| Rust toolchain | `RUST_TOOLCHAIN` | 1.100.0 | 1.100.0 | inherited |
| Flutter | `FLUTTER_VERSION` | 3.50.1 | 3.50.1 | inherited |
| sccache | `SCCACHE_VERSION` | 0.20.1 | 0.20.1 | inherited |
| cargo-binstall | `CARGO_BINSTALL_VERSION` | v1.28.0 | v1.28.0 | inherited |
| Claude Code | `CLAUDE_CODE_VERSION` | 2.1.332 | 2.1.332 | inherited |
| Codex | `CODEX_VERSION` | 0.172.0 | 0.172.0 | inherited |
| OpenCode | `OPENCODE_VERSION` | 1.19.6 | 1.19.6 | inherited |
| obscura | `OBSCURA_VERSION` | 0.2.7 | 0.2.7 | inherited |
| Go | `GO_VERSION` | 1.27.4 | 1.27.4 | inherited |
| gopls | `GOPLS_VERSION` | v0.24.0 | v0.24.0 | inherited |
| TypeScript | `TYPESCRIPT_VERSION` | 6.0.3 | 6.0.3 | inherited |
| typescript-language-server | `TYPESCRIPT_LANGUAGE_SERVER_VERSION` | 6.1.0 | 6.1.0 | inherited |
| Pyright | `PYRIGHT_VERSION` | 1.1.414 | 1.1.414 | inherited |
| Node | `NODE_VERSION` | — | 26.13.1 | inherited |
| fsp | `FSP_VERSION` | — | — | 0.26.0 |
| cratestack | `CRATESTACK_VERSION` | — | — | 0.20.6 |
| sqlx | `SQLX_CLI_VERSION` | — | — | 0.9.1 |
| flutter_rust_bridge_codegen | `FLUTTER_RUST_BRIDGE_CODEGEN_VERSION` | — | — | 2.13.0 |
| cargo-ndk | `CARGO_NDK_VERSION` | — | — | 4.1.2 |
| Android compile SDK | `ANDROID_COMPILE_SDK` | — | — | 36 |
| Android build-tools | `ANDROID_BUILD_TOOLS` | — | — | 36.1.0 |
| Android cmdline-tools | `ANDROID_CMDLINE_TOOLS_ARCHIVE` | — | — | commandlinetools-linux-15859902_latest.zip |
| Android NDK | `ANDROID_NDK_VERSION` | — | — | 28.2.13676358 |
<!-- pins:end -->

## Features

✅ built and tested in CI · ⚠️ built, but partial or not yet proven end to end · 🚧 being built · 📋 planned · ⏸️ on hold. Updated with every change that moves a row.

| Area | Feature | Status | Notes |
|---|---|---|---|
| Images | `agent-canvas`: upstream Agent Canvas, pinned by tag and digest, plus the toolchains | ✅ | Built, smoke-tested as uid 10001 and published by `agent-canvas.yml` ([below](#agent-canvas)) |
| Images | `workspace`: the same toolchains on `debian:trixie-slim`, user `agent`, no agent process | ✅ | Built, smoke-tested and published by `workspace.yml` ([below](#workspace)) |
| Images | `app-factory`: `workspace` plus `fsp`, `cratestack`, `sqlx`, `flutter_rust_bridge_codegen`, `cargo-ndk`, OpenJDK 21 and the Android SDK + NDK | ✅ | Built and smoke-tested by `app-factory.yml`; its base is the `workspace` image pinned by tag and digest ([below](#app-factory)) |
| Images | One install script for the shared toolchains, shared pins held equal | ✅ | [`toolchains/install.sh`](toolchains/install.sh); `tools/check-pins.sh` runs in every image workflow |
| Toolchains | Rust (rustup, clippy, rustfmt, `wasm32`), `just`, `cargo-nextest`, `cargo-deny`, `sccache` | ✅ | Each has a line in each image's smoke test |
| Toolchains | Flutter and Dart, web artifacts precached | ✅ | |
| Toolchains | Node, corepack shims for pnpm and yarn | ✅ | Upstream's Node in `agent-canvas`; Node from nodejs.org, checked by sha256, in `workspace` |
| Toolchains | The Claude Code, Codex and OpenCode CLIs, self-updaters off | ✅ | Versions move only through the `ARG`s |
| Toolchains | Four language servers: Rust, TypeScript, Python, Go | ✅ | `tools/check-language-servers.sh` asks each one for a diagnostic and a definition, with no network, in every image workflow ([below](#language-servers)) |
| Toolchains | The obscura headless browser, for screenshots without Chromium | ✅ | In the smoke tests; a page rendered by it is not checked in CI ([below](#obscura)) |
| Toolchains | Python interpreter | 📋 | Not in any image; `pyright` runs on Node |
| Layout | Toolchains under `/opt`, never under `$HOME`; `PATH` also in `/etc/profile.d` | ✅ | The smoke tests run in a login shell |
| Layout | Package caches in `/cache` for one shared volume (`workspace`) | ✅ | Proven on the image; a shared volume across pods is a deployment's own test ([below](#package-caches)) |
| Dev containers | `workspace` as a containers.dev base image | ✅ | `tools/check-devcontainer.sh` runs the devcontainer CLI against every build ([below](#use-it-as-a-dev-container)) |
| Platforms | linux/amd64 | ✅ | |
| Platforms | linux/arm64 | 📋 | Flutter and several release tarballs are x86_64 only |
| Releases | Immutable `<version>-<sha7>` tags and `latest`; image size reported on every build | ✅ | `tools/image-size.sh` |
| Local testing | Compose with WireMock stand-ins for the model providers; the three CLIs each make a file | ✅ | `compose.yml` runs `dev/probe-mocks.sh` and the three `try-*.sh` scripts, in the `workspace` image pinned in [`compose.yaml`](compose.yaml), which is older than `main` ([below](#local-testing)) |

> Renamed from `vymalo/openhand-images` on 2026-09-28. Images now publish to `ghcr.io/vymalo/another-agentic-images/...`; the old `ghcr.io/vymalo/openhand-images/agent-canvas` package keeps its existing tags but receives no new ones.

## `agent-canvas`

`ghcr.io/vymalo/another-agentic-images/agent-canvas`: upstream `ghcr.io/openhands/agent-canvas` with these added:

| Ecosystem | Baked in |
|---|---|
| Rust | rustup + toolchain `1.100.0` (rustfmt, clippy, rust-src, llvm-tools-preview, `wasm32-unknown-unknown`), `just`, `cargo-nextest`, `cargo-deny`, `sccache` |
| Flutter/Dart | Flutter SDK `3.50.1` (bundles Dart), web artifacts precached |
| Node | upstream Node 24 + corepack shims (pnpm/yarn resolve each project's `packageManager`); pnpm store in `~/.cache/pnpm-store` |
| Coding agents | Claude Code `2.1.332`, Codex `0.172.0` and OpenCode `1.19.6` CLIs (sign in, terminal use; `opencode serve`/`web`/`acp`). The ACP adapters Agent Canvas drives Claude Code and Codex through (`claude-agent-acp`, `codex-acp`, plus `gemini`) come from upstream's `/acp-node`. Self-updaters are disabled — bump via the `ARG`s |
| Language servers | [Four, for Rust, TypeScript, Python and Go](#language-servers): `rust-analyzer` (a rustup component), `typescript-language-server` `6.1.0` with `typescript` `6.0.3`, `pyright` `1.1.414`, and Go `1.27.4` with `gopls` `v0.24.0` (in `/opt/go` and `/opt/go-tools`) |
| Browser | [obscura](https://github.com/h4ckf0r0day/obscura) `0.2.7`: a headless browser with its own renderer, for screenshots without Playwright or Chromium: `obscura fetch http://127.0.0.1:3000 --allow-private-network --screenshot shot.png` ([below](#obscura)) |
| Native deps | clang, lld, cmake, pkg-config, protobuf-compiler |

**Why:** the upstream image has no Rust or Flutter, so its agent installs them at run time into `$HOME` on the container filesystem. Every restart then throws them away.

<a id="obscura"></a>**obscura:** `obscura` and `obscura-worker` (which `obscura scrape` needs beside it) in `/opt/obscura/bin`, from the release asset `obscura-x86_64-linux.tar.gz`, pinned by `OBSCURA_VERSION` and `OBSCURA_SHA256`. *Verified 2026-10-09* against [h4ckf0r0day/obscura](https://github.com/h4ckf0r0day/obscura) v0.2.7 (Apache-2.0; its README, `docs/CLI-reference.md` and `.github/workflows/release.yml`) and by running the binary on `debian:trixie-slim`:
- It refuses loopback and private addresses unless run with `--allow-private-network` (or `OBSCURA_ALLOW_PRIVATE_NETWORK=1`); the images set neither.
- Its fonts are compiled in (Liberation Sans, Serif and Mono, DejaVu Sans, Noto Color Emoji), so text renders with no font packages in the image. `obscura serve --font-dir <dir>` loads more.
- It links only glibc (2.35 or later), libm and libgcc_s. The renderer is its own, not Chromium's: upstream says long-tail CSS and font rasterization may differ.
- The release publishes no checksum file, so `OBSCURA_SHA256` is the digest of the downloaded asset.

<a id="language-servers"></a>**Language servers:** a coding agent can ask them for a file's diagnostics, a definition or references. Both images carry the same four, all under `/opt` or in the global npm prefix:
- `rust-analyzer`: a component of the pinned Rust toolchain, so the rustup proxy in `/opt/cargo/bin` runs it.
- `typescript-language-server --stdio` and `tsc`: global npm packages. `typescript` stays on 6.x on purpose: the 7.x native port has no `tsserver`, and the server refuses to start with it (*verified 2026-11-17*).
- `pyright-langserver --stdio` and `pyright`: a Node program. No Python interpreter is installed, so it reads a project's own files and the stubs it bundles, not its installed packages.
- `go`, and `gopls serve`: the official Go tarball (sha256-checked) in `/opt/go`, `gopls` built with it in `/opt/go-tools/bin`. `GOTOOLCHAIN=local`, so Go never downloads another toolchain. `GOPATH` is Go's default `~/go`, made by Go on first use.
- `tools/check-language-servers.sh <image>` proves that all four answer: no network, the runtime user, a fixture per language (`tools/lsp-fixtures/`) with one deliberate error, an error diagnostic and one definition (`tools/lsp-probe.mjs`). Both image workflows run it after the build.
- Size: *unverified*, roughly +400 MB uncompressed (Go about 250 MB). The workflows report the real figure.

**Layout contract:**
- Toolchains live under `/opt` (`RUSTUP_HOME=/opt/rustup`, launchers in `/opt/cargo/bin`, `/opt/flutter`), never under `$HOME`, so a deployment can mount persistent volumes over home directories without hiding them.
- `CARGO_HOME` stays at its default `~/.cargo`, so crate caches and `cargo install`ed tools follow wherever the deployment persists it.
- `PATH` is also exported from `/etc/profile.d/10-toolchains.sh`. Debian's `/etc/profile` resets `PATH` for login shells, which is what the agent's terminals are.

**Tags:**
- `<agent-canvas version>-<sha7>`: immutable. Pin this in deployments.
- `<agent-canvas version>` and `latest`: moving.

**Bumping:** edit the `ARG`s at the top of [`agent-canvas/Dockerfile`](agent-canvas/Dockerfile) (and the same shared pins in `workspace/Dockerfile`). The upstream base is pinned by tag *and* digest. Merging to `main` publishes.

Consumed by `WhyThatFunction/home-os` (`charts/apps/values.yaml`, Application `agent-canvas`).

## `workspace`

`ghcr.io/vymalo/another-agentic-images/workspace`: the toolchains of `agent-canvas` on a bare `debian:trixie-slim` (pinned by tag and digest), without OpenHands Agent Canvas. It is the runtime image for the adam-rs coder agent, and it is much smaller.

| Ecosystem | Baked in |
|---|---|
| Rust, Flutter/Dart, coding agents, language servers, browser, native deps | Exactly the `agent-canvas` set above (the Rust, Flutter, CLI, language server and obscura pins must match, and CI checks it) |
| Node | Node `26.13.1` from nodejs.org (pinned by version and sha256, in `/usr/local`) + corepack shims; npm cache and pnpm store in `/cache` ([below](#package-caches)) |
| Base | git, openssh-client, ca-certificates, gcc/g++/make, libssl-dev, tini |

- User `agent` (uid/gid 10001), home `/home/agent`; `/work` is owned by it, for mirrors and worktrees. `/work/workspaces` and `/workspaces` exist too, also owned by it: they are the parents of mount targets (see [Use it as a dev container](#use-it-as-a-dev-container)), and a container runtime would otherwise create them as root.
- `ENTRYPOINT ["tini", "--"]` and no default process: the coder image adds its binary.
- Not included: the ACP adapters (`claude-agent-acp`, `codex-acp`), which `agent-canvas` gets from upstream, and a Python interpreter (`pyright` runs on Node).
- Same layout contract as `agent-canvas`, with `/home/agent` in place of `/home/openhands`, except that the package caches live in `/cache` ([below](#package-caches)).

**Tags:**
- `<rust toolchain>-<sha7>`, e.g. `1.100.0-<sha7>`: immutable. Pin this in deployments.
- `latest`: moving. There is no moving `<rust toolchain>` tag, because a Flutter or CLI bump would move it silently.

**Bumping:** edit the `ARG`s at the top of [`workspace/Dockerfile`](workspace/Dockerfile), and the same pins in `agent-canvas/Dockerfile`. New tools go in `toolchains/install.sh` and in both smoke tests. Merging to `main` publishes.

### Package caches

The caches of cargo, Go modules, npm and pnpm live in `/cache`, not in the home, which is lost when a run's environment is released. A deployment mounts one volume there (in Kubernetes a ReadWriteMany one) and the downloads survive. With nothing mounted `/cache` is a plain directory owned by `agent` and everything works as before, without sharing. `agent-canvas` is unchanged: its caches stay under its home.

| Tool | Setting | Value | Where it is set |
|---|---|---|---|
| cargo | `CARGO_HOME` | `/cache/cargo`: registry, git checkouts, the package-cache lock | `ENV` and `/etc/profile.d/10-toolchains.sh` |
| `cargo install`, cargo-binstall | `CARGO_INSTALL_ROOT` | `/home/agent/.cargo`: private, first on `PATH` as before | same |
| Go | `GOMODCACHE` | `/cache/go/mod`: downloaded modules. `GOPATH` stays `~/go` and the build cache `~/.cache/go-build`, private | `ENV` and `/etc/profile.d/10-toolchains.sh` |
| npm | `cache` | `/cache/npm` | the global npmrc of Node's prefix, `/usr/local/etc/npmrc` |
| pnpm | `store-dir`, `storeDir` | `/cache/pnpm-store` | `~/.config/pnpm/rc` (pnpm 10) and `config.yaml` (pnpm 12) |

```yaml
# Pod spec, trimmed: one shared claim, writable by uid/gid 10001.
securityContext: { fsGroup: 10001 }          # or chown the volume once, where the driver ignores fsGroup
containers:
  - name: agent
    image: ghcr.io/vymalo/another-agentic-images/workspace:<tag>
    volumeMounts: [{ name: cache, mountPath: /cache }]
volumes:
  - name: cache
    persistentVolumeClaim: { claimName: agent-cache }   # ReadWriteMany
```

- **Only `/cache` exists in the image.** A mounted volume hides what the image put there, so each tool creates its own subdirectory on first use. The volume's root must be writable by uid 10001, and a Kubernetes volume brings its own owner, which the image cannot set.
- **One trust domain.** Every run that mounts the volume trusts everything on it: a run can write `/cache/cargo/config.toml`, and rustup puts `$CARGO_HOME/bin` first on the `PATH` of everything cargo starts. pnpm's [docs](https://pnpm.io/settings/store) say the same of its store. Do not share the volume between tenants, and do not `cargo login` there (the token goes to `$CARGO_HOME/credentials.toml`, *verified 2026-10-11*, [cargo-login](https://doc.rust-lang.org/cargo/commands/cargo-login.html)). Only `cargo install` binaries stay private, in `~/.cargo/bin`.
- **Different filesystem, different behaviour.** pnpm copies packages instead of hard-linking them when `/cache` is on another filesystem than the project (`/work`). Cargo skips file locking on an NFS mount, so concurrent cargo processes there are not serialised by the package-cache lock (*verified 2026-10-11*, pnpm docs and cargo's `src/cargo/util/flock.rs`).
- **Not moved:** Dart's `PUB_CACHE` (`~/.pub-cache`: `dart pub global activate` puts executables in its `bin/`, and pub's concurrency handling for git sources is not documented), corepack's cache, pnpm's metadata cache (`~/.cache/pnpm`) and sccache (an S3 backend is planned).
- **The pnpm settings are in the home.** A volume mounted over `~/.config/pnpm` hides them and pnpm falls back to its default store.

### Use it as a dev container

The image carries a [`devcontainer.metadata` label](https://containers.dev/implementors/spec/#image-metadata) (`remoteUser` and `containerUser` `agent`, `updateRemoteUserUID` `true`), so a repository only has to name it. In `.devcontainer/devcontainer.json`:

```jsonc
{
  "name": "my-project",
  // Pin the immutable <rust toolchain>-<sha7> tag, not latest.
  "image": "ghcr.io/vymalo/another-agentic-images/workspace:1.100.0-<sha7>"
}
```

A tool that implements the [containers.dev](https://containers.dev) spec (the reference [`devcontainer` CLI](https://github.com/devcontainers/cli), for one) then starts the container, runs everything as `agent` in a login shell with the toolchains on `PATH`, and mounts the project folder at `/workspaces/<folder name>`. Try it from a checkout of a project that has that file:

```sh
npx --yes @devcontainers/cli@0.89.0 up --workspace-folder .
npx --yes @devcontainers/cli@0.89.0 exec --workspace-folder . bash -lc 'whoami; rustc --version'
```

- **Tags.** Only images published from the change that added the label carry it; `1.100.0-bc97d51` and older do not. Check an image with `docker inspect --format '{{ index .Config.Labels "devcontainer.metadata" }}' <image>`.
- **`workspaceFolder` is not set by the image.** The spec does not allow it in image metadata (only the properties marked in its [reference](https://containers.dev/implementors/json_reference/) can be), so a repository that wants another folder sets `workspaceFolder` and `workspaceMount` in its own `devcontainer.json`.
- **The entrypoint.** `tini` is the image's `ENTRYPOINT`, but for an image config the spec's `overrideCommand` defaults to `true`: the tool replaces the entrypoint with a sleep loop. Add `"init": true` if the container needs an init process.
- **User ids.** `updateRemoteUserUID` is the spec's default. On a Linux host whose user is not uid 10001, the tool gives `agent` the host user's uid and gid, so files made in the bind-mounted folder belong to you; it changes the ownership of `/home/agent` only. `/work`, `/workspaces` and the toolchains in `/opt` (`/opt/rustup`, `/opt/cargo`, `/opt/flutter`) keep their owner, uid 10001, so `agent` can no longer write to them (`rustup toolchain install`, Flutter's first-run cache). `/cache` is world-writable with the sticky bit (mode 1777), so cargo, npm and pnpm still create their cache directories there; a volume mounted over it brings its own owner and mode. Set `"updateRemoteUserUID": false` in the repository's `devcontainer.json` to keep uid 10001; the mounted folder must then be writable by uid 10001.
- **Size.** The image is large (the toolchains of [`workspace`](#workspace)), and amd64 only. A repository that needs one tool can use a smaller image of its own.
- **Who uses it.** The adam-rs coder (`vymalo/another-adam-rs`) takes it as its base image and, on Kubernetes, as the default image of a run pod. A repository can also name it as the `image` of its own `devcontainer.json`, and the coder then runs a run's commands in a run pod of that image (adam-rs ADR 0052; no container engine runs at run time). `/work/workspaces` is the parent of the coder's per-run workspace folders.

`tools/check-devcontainer.sh <image>` proves the above against a built image: the CLI merges the label, `up` succeeds, and in a login shell `whoami` is `agent`, `rustc`, `cargo`, `node`, `git` and `opencode` run, `/work/workspaces` and `/workspaces` belong to uid 10001, and a file made in the mounted folder belongs to the host user. `workspace.yml` runs it after every build (needs `docker`, `node`, `jq`; with the setup-buildx builder, `BUILDX_BUILDER=default`, see the script).

## `app-factory`

`ghcr.io/vymalo/another-agentic-images/app-factory`: extends [`workspace`](#workspace) (`ARG BASE_IMAGE`, pinned by tag and digest) with the CLI and Android SDK/NDK toolchains needed by the App Factory coder agents (`another-agentic-system` `compose.factory.yaml`).

| Tool | Version | Location | Notes |
|---|---|---|---|
| `fsp` (Fespalier CLI) | `0.26.0` | `/opt/app-factory/bin/fsp` | SHA256-verified `x86_64-unknown-linux-gnu` release tarball |
| `cratestack` (CrateStack CLI) | `0.20.6` | `/opt/app-factory/bin/cratestack` | SHA256-verified `x86_64-unknown-linux-gnu` release tarball (`CRATESTACK_REQUIRE_VERSION=0.20.6`) |
| `sqlx`, `cargo-sqlx` | `0.9.1` | `/opt/cargo/bin/` | Built with `--locked --no-default-features --features postgres,rustls` using a temporary `CARGO_HOME` so `/cache` stays empty. Kept while the template's server still uses Postgres (`apps/server/migrations/postgres`); the SQLite rebuild (ANR-876) drops it |
| `flutter_rust_bridge_codegen` | `2.13.0` | `/opt/cargo/bin/` | The template's client is a Rust core behind flutter_rust_bridge; `cargo install --locked` with a temporary `CARGO_HOME` |
| `cargo-ndk` | `4.1.2` | `/opt/cargo/bin/` | `cargo ndk` drives the Android cross-build against `ANDROID_NDK_HOME` |
| Rust targets | `aarch64-linux-android`, `armv7-linux-androideabi`, `x86_64-linux-android`, `wasm32-unknown-unknown` | `/opt/rustup` | Added as the runtime user (`10001`) so the toolchain stays writable; `wasm32-unknown-unknown` comes from the `workspace` base |
| OpenJDK | `21` (`openjdk-21-jdk-headless`) | `/usr/lib/jvm/java-21-openjdk-amd64` | `JAVA_HOME` set in `ENV` and `/etc/profile.d/20-app-factory.sh` |
| Android SDK | `cmdline-tools;22.0`, `platform-tools`, `platforms;android-36`, `build-tools;36.1.0`, `ndk;28.2.13676358` | `/opt/android-sdk` | SHA256-verified `commandlinetools-linux-15859902_latest.zip`, pre-warmed `android-cli` in `ANDROID_USER_HOME=/opt/android-sdk/.android`, licenses pre-accepted, owned by `agent` (`10001:10001`), `ANDROID_HOME`, `ANDROID_SDK_ROOT` & `ANDROID_NDK_HOME` set. The NDK is the version Flutter `3.50.1`'s `flutter.ndkVersion` resolves to |

- **Inherited from `workspace`:** `rust-analyzer`, Rust `1.100.0`, Flutter `3.50.1`, Dart SDK (`dart language-server --protocol=lsp`), Node `26.13.1`, Go `1.27.4` + `gopls`, TypeScript + Pyright LSPs, coding-agent CLIs, `obscura`, `agent` (`10001:10001`), `/cache` (`1777`), `devcontainer.metadata`, and `ENTRYPOINT ["tini", "--"]`.
- **Container-only:** contains zero Kubernetes/Helm/CNPG tools (`kubectl`, `helm`, `kustomize`, `cnpg`).
- **Tags:** `<rust toolchain>-<sha7>` (immutable) and `latest` (moving), matching `workspace`.
- **Building locally against an unpushed `workspace` build:** `docker buildx build -f app-factory/Dockerfile --build-arg BASE_IMAGE=another-agentic-images/workspace:local .`.

## Local testing

[`compose.yaml`](compose.yaml) runs the images next to WireMock stand-ins for the model providers, so the baked CLIs (OpenCode, Claude Code, Codex) work with no API key, no network and no cost. It is for trying an image or a change, and for the "agent edits a repo" loop; it does not replace the image builds.

```sh
docker compose up -d                                   # mocks + the pinned workspace image
docker compose exec workspace bash -l                  # a login shell in it, as uid 10001
docker compose run --rm workspace sh /dev-scripts/try-opencode.sh   # or try-claude.sh, try-codex.sh
sh dev/probe-mocks.sh                                  # curl every mock endpoint and scenario, from the host
docker compose down -v                                 # stop and drop the volumes
```

| Service | Profile | What |
|---|---|---|
| `mock-openai` | (default) | OpenAI Responses API: `POST /v1/responses` (OpenCode and Codex), `GET /v1/models`; on `127.0.0.1:8081` |
| `mock-anthropic` | (default) | Anthropic Messages API: `POST /v1/messages`, `count_tokens`, `GET /v1/models` (Claude Code); on `127.0.0.1:8082` |
| `workspace` | (default) | The published image, pinned to `1.100.0-bc97d51` by tag and digest; `sleep infinity`, volume `work` on `/work` |
| `workspace-build` | `build` | The same image built from [`workspace/Dockerfile`](workspace/Dockerfile) with the repo root as context: `docker compose --profile build up -d --build workspace-build`. `GITHUB_TOKEN_FILE=<file>` supplies the optional `github_token` build secret |
| `agent-canvas` | `agent-canvas` | The published image (multi-GB), pinned by tag and digest: UI at <http://localhost:8000/canvas> |

Only the mocks: `docker compose up -d --wait mock-openai mock-anthropic`. Host ports come from `MOCK_OPENAI_PORT`, `MOCK_ANTHROPIC_PORT` and `AGENT_CANVAS_PORT`; all bind to `127.0.0.1`.

**Wiring.** The services carry the environment that points each CLI at its mock, with dummy keys:

| CLI | How it reaches the mock | Notes |
|---|---|---|
| OpenCode | `OPENCODE_CONFIG_CONTENT`: a custom `@ai-sdk/openai` provider (it speaks the Responses API), `baseURL` `http://mock-openai:8080/v1` | `OPENCODE_DISABLE_MODELS_FETCH=true` keeps it off models.dev. Verified (1.19.6, 2026-11-29: every request is `POST /v1/responses`) |
| Claude Code | `ANTHROPIC_BASE_URL=http://mock-anthropic:8080`, `ANTHROPIC_API_KEY` (dummy), `ANTHROPIC_MODEL=sonnet` | Verified in print mode (`claude -p`). The interactive TUI asks once to approve a custom API key (unverified) |
| Codex | A `[model_providers.*]` entry with `wire_api = "responses"` in its `config.toml`; `dev/try-codex.sh` writes one | `OPENAI_BASE_URL` is ignored, and `wire_api = "chat"` is rejected (verified, 0.172.0) |

To use Codex by hand, in the container: put the block below in `$CODEX_HOME/config.toml` (with a `CODEX_HOME` outside `~`, or in a scratch directory) and run `codex exec --dangerously-bypass-approvals-and-sandbox "..."`.

```toml
model = "mock-gpt"
model_provider = "mock"
[model_providers.mock]
name = "Mock OpenAI"
base_url = "http://mock-openai:8080/v1"
env_key = "OPENAI_API_KEY"
wire_api = "responses"
```

**Scenarios.** The mocks answer plain text by default. A prompt containing `[mock:tool-call]` gets a tool call that writes `hello.txt` (then the final text once the tool result comes back), which is what the `dev/try-*.sh` scripts use. `[mock:rate-limit]` and `[mock:server-error]` (or the header `X-Mock-Scenario: rate-limit|server-error`) return the provider's 429 and 500 error bodies. Streaming and non-streaming requests are both served. Details, precedence and what was verified against the real CLIs: [`dev/wiremock/README.md`](dev/wiremock/README.md).

`.github/workflows/compose.yml` runs `docker compose config`, starts the mocks, curls them and runs the three `try-*.sh` scripts in the pinned workspace image, whenever `compose.yaml` or `dev/` change. To try newer tools, bump the pinned `workspace` / `agent-canvas` tag and digest in `compose.yaml` (both tags are immutable).

## Roadmap and contributing

- **Roadmap:** the product roadmap to launch, with every open piece of work as an issue, is
  [`ROADMAP.md` in another-agentic-system](https://github.com/vymalo/another-agentic-system/blob/main/ROADMAP.md).
- **Contributing:** [`CONTRIBUTING.md`](CONTRIBUTING.md).
- **Security:** report a vulnerability privately, as [`SECURITY.md`](SECURITY.md) says.
- **Licence:** [MIT](LICENSE).
