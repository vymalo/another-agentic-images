# another-agentic-images

Container images for the another-agentic family (another-agentic-platform, another-agentic-system) and for self-hosting [OpenHands](https://github.com/OpenHands/OpenHands) Agent Canvas, with the toolchains already in them.

| Image | What |
|---|---|
| [`agent-canvas`](docs/agent-canvas.md) | OpenHands Agent Canvas plus the toolchains |
| [`workspace`](docs/workspace.md) | The same toolchains, no Agent Canvas: the runtime for coder agents, and a [dev container](docs/dev-container.md) base |
| [`app-factory`](docs/app-factory.md) | `workspace` extended with App Factory tooling (`fsp`, `cratestack`, `sqlx`, `flutter_rust_bridge_codegen`, `cargo-ndk`, OpenJDK 21, Android SDK + NDK) |

## Install

Pull an image by its immutable tag. Each image page lists its tags.

```sh
docker pull ghcr.io/vymalo/another-agentic-images/workspace:<rust toolchain>-<sha7>
```

## Use it

Name the `workspace` image in a repository's `.devcontainer/devcontainer.json`, as [Use it as a dev container](docs/dev-container.md) shows:

```jsonc
{ "name": "my-project", "image": "ghcr.io/vymalo/another-agentic-images/workspace:1.100.0-<sha7>" }
```

`agent-canvas` and `workspace` run the same install script, [`toolchains/install.sh`](toolchains/install.sh), so they provide identical base tools. `app-factory` layers App Factory tools on top of `workspace`. To build an image, run this from the repository root: `docker buildx build -f <image>/Dockerfile .`

## Pinned tools

Every tool the images bake in and the `ARG` that pins it, generated from the Dockerfiles by [`tools/pins-table.sh`](tools/pins-table.sh). `tools/check-pins.sh` fails when this table and the Dockerfiles disagree; the shared pins must also be equal in `agent-canvas` and `workspace`, and `app-factory` inherits them from its `workspace` base.

<!-- pins:start -->
| Tool | `ARG` | `agent-canvas` | `workspace` | `app-factory` |
|---|---|---|---|---|
| rustup | `RUSTUP_VERSION` | 1.29.4 | 1.29.4 | inherited |
| Rust toolchain | `RUST_TOOLCHAIN` | 1.100.0 | 1.100.0 | inherited |
| Flutter | `FLUTTER_VERSION` | 3.50.1 | 3.50.1 | inherited |
| sccache | `SCCACHE_VERSION` | 0.20.1 | 0.20.1 | inherited |
| cargo-binstall | `CARGO_BINSTALL_VERSION` | v1.28.0 | v1.28.0 | inherited |
| just | `JUST_VERSION` | 1.60.0 | 1.60.0 | inherited |
| cargo-nextest | `CARGO_NEXTEST_VERSION` | 0.9.154 | 0.9.154 | inherited |
| cargo-deny | `CARGO_DENY_VERSION` | 0.22.3 | 0.22.3 | inherited |
| Claude Code | `CLAUDE_CODE_VERSION` | 2.1.332 | 2.1.332 | inherited |
| Codex | `CODEX_VERSION` | 0.172.0 | 0.172.0 | inherited |
| OpenCode | `OPENCODE_VERSION` | 1.19.6 | 1.19.6 | inherited |
| obscura | `OBSCURA_VERSION` | 0.2.7 | 0.2.7 | inherited |
| Go | `GO_VERSION` | 1.27.5 | 1.27.5 | inherited |
| gopls | `GOPLS_VERSION` | v0.24.0 | v0.24.0 | inherited |
| TypeScript | `TYPESCRIPT_VERSION` | 6.0.3 | 6.0.3 | inherited |
| typescript-language-server | `TYPESCRIPT_LANGUAGE_SERVER_VERSION` | 6.1.0 | 6.1.0 | inherited |
| Pyright | `PYRIGHT_VERSION` | 1.1.414 | 1.1.414 | inherited |
| yaml-language-server | `YAML_LANGUAGE_SERVER_VERSION` | 2.0.0 | 2.0.0 | inherited |
| vscode-langservers-extracted | `VSCODE_LANGSERVERS_EXTRACTED_VERSION` | 4.10.0 | 4.10.0 | inherited |
| bash-language-server | `BASH_LANGUAGE_SERVER_VERSION` | 5.8.1 | 5.8.1 | inherited |
| dockerfile-language-server-nodejs | `DOCKERFILE_LANGUAGE_SERVER_VERSION` | 0.15.0 | 0.15.0 | inherited |
| taplo | `TAPLO_VERSION` | 0.10.0 | 0.10.0 | inherited |
| Node | `NODE_VERSION` | — | 26.14.0 | inherited |
| Python (python-build-standalone) | `PYTHON_VERSION` | — | 3.14.11 | inherited |
| Python build tag | `PYTHON_BUILD_TAG` | — | 20261208 | inherited |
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

## How it works

- [Architecture](docs/architecture/README.md)
- [How the images are built](docs/images.md): one install script, the shared pins and their checks.
- [The layout contract](docs/layout-contract.md): where tools, caches and mount points live.
- [Package caches](docs/package-caches.md): one shared `/cache` volume for cargo, Go and pnpm.
- [Local testing](docs/local-testing.md): the images beside mocks of the model providers.
- [How an image is released](docs/release-flow.md): tags, and what a merge to `main` publishes.
- All pages: [docs/README.md](docs/README.md).

## Contributing · Security · License

[Contributing](CONTRIBUTING.md) · [Security](SECURITY.md) · [License (MIT)](LICENSE) · [Roadmap](ROADMAP.md)
