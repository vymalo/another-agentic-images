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

## Roadmap and contributing

- **Roadmap:** the product roadmap to launch, with every open piece of work as an issue, is
  [`ROADMAP.md` in another-agentic-system](https://github.com/vymalo/another-agentic-system/blob/main/ROADMAP.md).
- **Contributing:** [`CONTRIBUTING.md`](CONTRIBUTING.md).
- **Security:** report a vulnerability privately, as [`SECURITY.md`](SECURITY.md) says.
- **Licence:** [MIT](LICENSE).
