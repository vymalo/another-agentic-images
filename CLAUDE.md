# Agent guide — another-agentic-images

`AGENTS.md` is a symlink to this file. Edit `CLAUDE.md` only.

## What this is

Container images for the another-agentic family and for self-hosting OpenHands
Agent Canvas, with toolchains baked in. Renamed from `vymalo/openhand-images`
on 2026-09-28.

| Image | Source | Consumed by |
|---|---|---|
| `ghcr.io/vymalo/another-agentic-images/agent-canvas` | `agent-canvas/Dockerfile` | `WhyThatFunction/home-os`, `charts/apps/values.yaml`, Application `agent-canvas` (netcup) |
| `ghcr.io/vymalo/another-agentic-images/workspace` | `workspace/Dockerfile` | the adam-rs coder agent (`vymalo/another-adam-rs`): its base image, and (planned, its slice 7b) the default dev container for a repository without a `devcontainer.json` |
| `ghcr.io/vymalo/another-agentic-images/app-factory` | `app-factory/Dockerfile` | App Factory workspace containers (`another-agentic-system` `compose.factory.yaml`, App Factory coder / dev containers) |

`agent-canvas` is upstream `ghcr.io/openhands/agent-canvas` (pinned by tag
**and** digest) plus Rust, Flutter/Dart, corepack, sccache, the Claude Code,
Codex and OpenCode CLIs, the obscura headless browser (screenshots without
Chromium) and four language servers (rust-analyzer, typescript-language-server
with `typescript`, pyright on Node with no Python interpreter, and Go with gopls:
`/opt/go`, `/opt/go-tools`, `GOTOOLCHAIN=local`; `TYPESCRIPT_VERSION` stays on
6.x, as 7.x ships no `tsserver`). `workspace` is the same toolchains on a bare
`debian:trixie-slim` (pinned by tag **and** digest) with Node 24, git, ssh and
tini, no Agent Canvas, user `agent` (10001), `/work`, and no agent process. It is
also a **dev container base** (containers.dev): a `devcontainer.metadata` label
(`remoteUser`/`containerUser` `agent`, `updateRemoteUserUID`), and the mount-point
parents `/work/workspaces` and `/workspaces` owned by 10001. `workspaceFolder` is
not an image-metadata property, so the image cannot set it. `tools/check-devcontainer.sh`
(run by `workspace.yml` after the build) proves the devcontainer CLI can use the image.

**Both run one script, `toolchains/install.sh`** (bind-mounted by each
Dockerfile, run once as root). The recipe lives there; each Dockerfile keeps its
base, the version `ARG`s, the `ENV` lines and the smoke test. Every tool change
goes in the script, and in **both** Dockerfiles' pins and smoke tests.
`tools/check-pins.sh` (run by every image workflow) fails if the shared pins differ, and if
README.md's pinned-tools table is not what `tools/pins-table.sh` generates from the Dockerfiles.
`tools/check-language-servers.sh <image>` (run by both workflows after the build)
proves the four servers answer: no network, the runtime user, one fixture per
language in `tools/lsp-fixtures/` with a deliberate error, driven by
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

## How we work

This repository follows AA-SSDLC. Load the `aa-ssdlc` skill before any change. It holds the
gates, the risk tiers and the documentation rules. Install or update the skills with
`npx skills add vaam-apps/aa-ssdlc`, pinned in `skills-lock.json`.

Rules of this repository that override the skills:

- For an image change, the guardrails are the "Layout contract" and the smoke test the `change-image` skill describes. Do not loosen them.
- Merge only after the pull request's own image build is green (see "Release flow").

## Layout contract — every change must keep these true

1. **Toolchains live under `/opt`, never under `$HOME`** (Node, when the base
   has none, goes into `/usr/local`). The deployment mounts
   persistent volumes over parts of `/home/openhands`, and a mount hides what
   the image put there.
2. **Pre-create the parents of nested mount points as the runtime user**
   (`openhands`; `agent` in workspace, which also has `/work/workspaces` and `/workspaces`). A container
   runtime creates missing parents of a mount target as root (e.g. mounting
   `~/.local/share/opencode` would leave `~/.local/share` root-owned).
3. **`PATH` and tool env go in `/etc/profile.d/10-toolchains.sh` as well as
   `ENV`.** Debian's `/etc/profile` resets `PATH` for login shells, and agent
   terminals are login shells.
4. **Configure each tool in its own config file,** not via `npm_config_*` env
   vars (npm reads them all and warns). Test the versions projects actually pin
   (pnpm 10 and 12 read different files).
5. **Global npm installs keep their postinstall scripts** (Claude Code and
   OpenCode select native binaries there) and **self-updaters are off**
   (`DISABLE_AUTOUPDATER`, `OPENCODE_DISABLE_AUTOUPDATE`); versions move only
   through `ARG`s.
6. **Don't reinstall what upstream ships** (the ACP adapters in `/acp-node`).
7. **The last `RUN` is the smoke test**, in a login shell as uid 10001. Every
   added tool gets a line there, in each image's Dockerfile.
8. **One recipe.** `toolchains/install.sh` is the only place that installs
   toolchains, and it runs in a single `RUN` (a later `chown -R` in its own layer
   would copy every file again). Keep its bind-mounted directory to that script:
   any file there invalidates the cached toolchain layer.
9. **Package caches live under `/cache`, never under `$HOME`** (workspace, `TOOLCHAIN_CACHE`), and a deployment
   mounts its shared cache volume there. The image creates only `/cache` (a mount hides the rest); what
   `cargo install` writes stays private in `$HOME` (`CARGO_INSTALL_ROOT`). Go modules go to
   `/cache/go/mod` (`GOMODCACHE`); `GOPATH` keeps its default `~/go`, which Go makes as the runtime
   user, and the build cache stays private (it is not a package cache).

Skill: `change-image` (`.agents/skills/change-image/SKILL.md`).

## Skills

Skills live in `.agents/skills/` (symlinked into `.claude/skills/`). The repo's
own skill is `change-image`; start there for any image change. The others are
vendored from `vymalo/another-adam-rs`, which provides them, and pinned in
`skills-lock.json`: update them with `npx skills update`, never by hand-editing
their files. `change-image` is first-party and not in the lockfile.

| When you are… | Use |
|---|---|
| Starting any change; the gates, risk tiers and change records | **`aa-ssdlc`** (it routes to the other `aa-*` skills) |
| Changing an image, a toolchain pin or an image workflow | **`change-image`** (repo skill) |
| Working on the coder image built on `workspace`, or bumping adam-rs (pin by tag and digest) | `adam-coder-deploy`, `adam-upgrade` |

## Release flow

```mermaid
sequenceDiagram
  participant PR as Pull request
  participant CI as agent-canvas.yml
  participant GHCR as ghcr.io
  participant HO as home-os
  PR->>CI: build (no push) incl. smoke test
  CI-->>PR: green
  PR->>CI: merge → build on main
  CI->>GHCR: push 1.24.0-<sha7>, 1.24.0, latest
  HO->>GHCR: bump charts/apps/values.yaml to 1.24.0-<sha7>
```

`workspace.yml` mirrors this for the `workspace` image. Its tags are
`<RUST_TOOLCHAIN>-<sha7>` (immutable, e.g. `1.98.1-<sha7>`) and `latest`. There
is no moving `<RUST_TOOLCHAIN>` tag, because a Flutter or CLI bump would move it
silently. PRs export an OCI tarball to report the image size; `main` reports the
pushed size. Both image builds use the **repo root** as context.

- `workspace.yml` also runs the dev container check after the build (a PR loads the
  image with a cached `load: true` rebuild; `main` pulls the pushed tag). It needs
  `BUILDX_BUILDER=default`: the CLI builds a small image `FROM` the local one, which
  the setup-buildx container builder cannot see.
- **Don't merge before the PR's own build is green** (both builds, when
  `toolchains/` changes) — the smoke test is the only proof the tools work as
  the runtime user.
- Deployments pin the immutable `<agent-canvas version>-<sha7>` tag.
- A new package path (e.g. `.../workspace`) must be checked for **anonymous
  pull** before a deployment points at it (swap the image name below):

```sh
TOKEN=$(curl -s "https://ghcr.io/token?scope=repository:vymalo/another-agentic-images/agent-canvas:pull" | python3 -c 'import sys,json;print(json.load(sys.stdin)["token"])')
curl -s -o /dev/null -w '%{http_code}\n' -H "Authorization: Bearer $TOKEN" \
  -H 'Accept: application/vnd.oci.image.index.v1+json, application/vnd.oci.image.manifest.v1+json, application/vnd.docker.distribution.manifest.v2+json' \
  https://ghcr.io/v2/vymalo/another-agentic-images/agent-canvas/manifests/<tag>
```

## Local testing

`compose.yaml` (repo root) runs the images beside WireMock mocks of the model
providers, so the baked CLIs work offline: `mock-openai` (the Responses API,
`/v1/responses`, for OpenCode and Codex: Responses is the default API, never Chat Completions), `mock-anthropic` (`/v1/messages` for
Claude Code), `workspace` (published image, pinned), `workspace-build` (profile
`build`, from `workspace/Dockerfile`), `agent-canvas` (profile `agent-canvas`).
Mappings live in `dev/wiremock/<mock>/`; scenario switches (`[mock:tool-call]`,
`[mock:rate-limit]`, `[mock:server-error]`) are in `dev/wiremock/README.md`.
`dev/probe-mocks.sh` curls every endpoint and scenario from the host.
`dev/try-{opencode,claude,codex}.sh` run inside the container (mounted at
`/dev-scripts`) and assert the agent created `hello.txt`; keep them POSIX sh and
shellcheck-clean. README.md "Local testing" is the user-facing guide.

- **The layout contract applies to compose too.** Never mount a volume or file
  under the runtime user's `$HOME` unless the image pre-creates the directory
  (a missing mount parent is root-owned). Volumes go on `/work` and on paths
  the agent-canvas image declares (`~/.openhands`, `/projects`).
- **Pins.** WireMock, `workspace` and `agent-canvas` are pinned by
  tag and digest. After a release you want to try, bump them in
  `compose.yaml` and check anonymous pull (see *Release flow*).
- **Mocks must match real client behaviour.** Verify a mapping change with the
  real CLIs at the versions in the Dockerfiles, not only with `curl` (Codex
  rejects `wire_api = "chat"` and ignores `OPENAI_BASE_URL`; Claude Code
  retries 429/5xx for minutes unless `CLAUDE_CODE_MAX_RETRIES` is set).
- `.github/workflows/compose.yml` (paths: `compose.yaml`, `dev/**`) validates
  the file for every profile, starts the mocks, runs `probe-mocks.sh` and the three
  `try-*.sh` scripts in the pinned workspace image.

## Commands

```sh
docker buildx build --check --platform linux/amd64 -f agent-canvas/Dockerfile .   # lint (repo root is the context)
docker buildx build --check --platform linux/amd64 -f workspace/Dockerfile .      # lint
docker buildx build --check --platform linux/amd64 -f app-factory/Dockerfile .    # lint
sh tools/pins-table.sh                                                           # the README's pinned-tools table, generated
sh -n toolchains/install.sh && sh tools/check-pins.sh                             # syntax; shared pins equal and the README table current
shellcheck tools/pins-table.sh tools/check-pins.sh                               # clean
sh tools/check-devcontainer.sh <image>                                            # the devcontainer CLI can use a built workspace image (docker, node, jq)
shellcheck tools/check-devcontainer.sh                                            # clean
sh tools/check-language-servers.sh <image>                                        # the four language servers answer in a built image (docker; no network)
shellcheck tools/check-language-servers.sh && node --check tools/lsp-probe.mjs    # clean
sh tools/image-size.sh --layers <registry/name:tag | oci.tar>                     # compressed size (bytes on stdout) + per-layer table (stderr)
docker compose --profile '*' config -q && shellcheck dev/*.sh                     # compose.yaml valid for every profile; dev scripts clean
docker compose up -d --wait mock-openai mock-anthropic                            # the mocks (README.md "Local testing")
git config core.hooksPath .githooks                                               # once per clone
```

## Commits

Conventional Commits, enforced by `tools/commit-lint.sh` (local hook and CI).

## Pull requests

- Branch + PR against `main`; `gh`/`git push` via `zsh -i -c '…'`.
- Body follows `.github/PULL_REQUEST_TEMPLATE.md` (AI governance; the
  `AI Governance` check enforces it).
- Checks: `AI Governance`, `Commit Lint`, `Build agent-canvas` / `Build workspace` / `Build app-factory` when an image or `toolchains/` changes, and `Compose` when `compose.yaml` or `dev/` changes.
