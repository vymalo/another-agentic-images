# The `agent-canvas` image

`ghcr.io/vymalo/another-agentic-images/agent-canvas`: upstream `ghcr.io/openhands/agent-canvas` with these added:

| Ecosystem | Baked in |
|---|---|
| Rust | rustup `1.29.4` + toolchain `1.100.0` (rustfmt, clippy, rust-src, llvm-tools-preview, `wasm32-unknown-unknown`), `just` `1.60.0`, `cargo-nextest` `0.9.154`, `cargo-deny` `0.22.3`, `cargo-binstall`, `sccache` |
| Flutter/Dart | Flutter SDK `3.50.1` (bundles Dart), web artifacts precached |
| Node | upstream Node 24 + corepack shims (pnpm/yarn resolve each project's `packageManager`); pnpm store in `~/.cache/pnpm-store` |
| Coding agents | Claude Code `2.1.332`, Codex `0.172.0` and OpenCode `1.19.6` CLIs (sign in, terminal use; `opencode serve`/`web`/`acp`). The ACP adapters Agent Canvas drives Claude Code and Codex through (`claude-agent-acp`, `codex-acp`, plus `gemini`) come from upstream's `/acp-node`. Self-updaters are disabled — bump via the `ARG`s |
| Language servers | [Ten, for Rust, TypeScript, Python, Go, TOML, YAML, JSON, shell, Dockerfile and C/C++](#language-servers): `rust-analyzer` (a rustup component), `typescript-language-server` `6.1.0` with `typescript` `6.0.3`, `pyright` `1.1.414`, Go `1.27.5` with `gopls` `v0.24.0` (in `/opt/go` and `/opt/go-tools`), and the six of adam-rs ADR 0091 (below) |
| Browser | [obscura](https://github.com/h4ckf0r0day/obscura) `0.2.7`: a headless browser with its own renderer, for screenshots without Playwright or Chromium: `obscura fetch http://127.0.0.1:3000 --allow-private-network --screenshot shot.png` ([below](#obscura)) |
| Native deps | clang, lld, cmake, pkg-config, protobuf-compiler |

**Why:** the upstream image has no Rust or Flutter, so its agent installs them at run time into `$HOME` on the container filesystem. Every restart then throws them away.

<a id="obscura"></a>**obscura:** `obscura` and `obscura-worker` (which `obscura scrape` needs beside it) in `/opt/obscura/bin`, from the release asset `obscura-x86_64-linux.tar.gz`, pinned by `OBSCURA_VERSION` and `OBSCURA_SHA256`. *Verified 2026-10-09* against [h4ckf0r0day/obscura](https://github.com/h4ckf0r0day/obscura) v0.2.7 (Apache-2.0; its README, `docs/CLI-reference.md` and `.github/workflows/release.yml`) and by running the binary on `debian:trixie-slim`:
- It refuses loopback and private addresses unless run with `--allow-private-network` (or `OBSCURA_ALLOW_PRIVATE_NETWORK=1`); the images set neither.
- Its fonts are compiled in (Liberation Sans, Serif and Mono, DejaVu Sans, Noto Color Emoji), so text renders with no font packages in the image. `obscura serve --font-dir <dir>` loads more.
- It links only glibc (2.35 or later), libm and libgcc_s. The renderer is its own, not Chromium's: upstream says long-tail CSS and font rasterization may differ.
- The release publishes no checksum file, so `OBSCURA_SHA256` is the digest of the downloaded asset.

<a id="language-servers"></a>**Language servers:** a coding agent can ask them for a file's diagnostics, a definition or references. Both images carry the same ten, all under `/opt` or in the global npm prefix:
- `rust-analyzer`: a component of the pinned Rust toolchain, so the rustup proxy in `/opt/cargo/bin` runs it.
- `typescript-language-server --stdio` and `tsc`: global npm packages. `typescript` stays on 6.x on purpose: the 7.x native port has no `tsserver`, and the server refuses to start with it (*verified 2026-11-17*).
- `pyright-langserver --stdio` and `pyright`: a Node program. No Python interpreter is installed, so it reads a project's own files and the stubs it bundles, not its installed packages.
- `go`, and `gopls serve`: the official Go tarball (sha256-checked) in `/opt/go`, `gopls` built with it in `/opt/go-tools/bin`. `GOTOOLCHAIN=local`, so Go never downloads another toolchain. `GOPATH` is Go's default `~/go`, made by Go on first use.
- The six of adam-rs ADR 0091 (slice L2), so the coder finds a program for a `.toml`, `.yaml`, `.json`, shell, Dockerfile and C/C++ file. The npm packages are global (`/usr/local`), `shellcheck` and `clangd` come from Debian, and `taplo` is a release binary in `/usr/local/bin`:
  - `taplo lsp stdio`: the `taplo-linux-x86_64.gz` asset of tamasfe/taplo `0.10.0`, checked against `TAPLO_SHA256` (upstream publishes no checksum file). The npm package `@taplo/cli` is a WebAssembly build, so it is not used.
  - `yaml-language-server --stdio` (`2.0.0`).
  - `vscode-json-language-server --stdio`, from `vscode-langservers-extracted` `4.10.0`. That package also brings the CSS, HTML and ESLint servers. The image leaves out its Markdown server.
  - `bash-language-server start` (`5.8.1`). It runs `shellcheck` for its diagnostics.
  - `docker-langserver --stdio`, from `dockerfile-language-server-nodejs` `0.15.0`.
  - `clangd`, Debian's. The coder starts it with `--background-index=false`.
  - The check starts them as the coder does, so none downloads a schema. taplo gets `evenBetterToml.schema.enabled: false`. The JSON server gets `handledSchemaProtocols: ["file"]`. The YAML server gets the Schema Store and the CRD store off.
  - A YAML fixture must carry no `$schema` comment. The server fetches that schema whatever the settings say.
- `tools/check-language-servers.sh <image>` proves that all ten answer. It runs with no network, as the runtime user. Each language has a fixture in `tools/lsp-fixtures/` with one deliberate error. The probe (`tools/lsp-probe.mjs`) expects an error diagnostic. It also expects a definition where the server answers one.
- taplo, the JSON server and `docker-langserver` answer no definition, so their fixtures prove the diagnostic only. Both image workflows run it after the build.
- Size: *unverified*, roughly +400 MB uncompressed (Go about 250 MB). The workflows report the real figure.

**Layout contract:**
- Toolchains live under `/opt` (`RUSTUP_HOME=/opt/rustup`, launchers in `/opt/cargo/bin`, `/opt/flutter`), never under `$HOME`, so a deployment can mount persistent volumes over home directories without hiding them.
- `CARGO_HOME` stays at its default `~/.cargo`, so crate caches and `cargo install`ed tools follow wherever the deployment persists it.
- `PATH` is also exported from `/etc/profile.d/10-toolchains.sh`. Debian's `/etc/profile` resets `PATH` for login shells, which is what the agent's terminals are.

**Tags:**
- `<agent-canvas version>-<sha7>`: immutable. Pin this in deployments.
- `<agent-canvas version>` and `latest`: moving.

**Signature:** signed and verified as [the `workspace` image](workspace.md) is, by [`agent-canvas.yml`](../.github/workflows/agent-canvas.yml). Images published before signing started (December 2026) have no signature. Verify before you pin:

```sh
cosign verify ghcr.io/vymalo/another-agentic-images/agent-canvas:<tag> \
  --certificate-identity "https://github.com/vymalo/another-agentic-images/.github/workflows/agent-canvas.yml@refs/heads/main" \
  --certificate-oidc-issuer https://token.actions.githubusercontent.com
```

**Bumping:** edit the `ARG`s at the top of [`agent-canvas/Dockerfile`](../agent-canvas/Dockerfile) (and the same shared pins in `workspace/Dockerfile`). The upstream base is pinned by tag *and* digest. Merging to `main` publishes.

Consumed by `WhyThatFunction/home-os` (`charts/apps/values.yaml`, Application `agent-canvas`).

## Related

- arc42: [building block view](architecture/05-building-block-view.md) · [glossary](architecture/12-glossary.md)
