# The `app-factory` image

`ghcr.io/vymalo/another-agentic-images/app-factory`: extends [`workspace`](workspace.md) (`ARG BASE_IMAGE`, pinned by tag and digest) with the CLI and Android SDK/NDK toolchains needed by the App Factory coder agents (`another-agentic-system` `compose.factory.yaml`).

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

- **Inherited from `workspace`:** `rust-analyzer`, Rust `1.100.0`, Flutter `3.50.1`, Dart SDK (`dart language-server --protocol=lsp`), Node `26.14.0`, Go `1.27.5` + `gopls`, TypeScript + Pyright LSPs, coding-agent CLIs, `obscura`, `agent` (`10001:10001`), `/cache` (`1777`), `devcontainer.metadata`, and `ENTRYPOINT ["tini", "--"]`.
- **Container-only:** contains zero Kubernetes/Helm/CNPG tools (`kubectl`, `helm`, `kustomize`, `cnpg`).
- **Tags:** `<rust toolchain>-<sha7>` (immutable) and `latest` (moving), matching `workspace`.
- **Building locally against an unpushed `workspace` build:** `docker buildx build -f app-factory/Dockerfile --build-arg BASE_IMAGE=another-agentic-images/workspace:local .`.

**Signature:** signed and verified as [the `workspace` image](workspace.md) is, by [`app-factory.yml`](../.github/workflows/app-factory.yml). Images published before signing started (December 2026) have no signature. Verify before you pin:

```sh
cosign verify ghcr.io/vymalo/another-agentic-images/app-factory:<tag> \
  --certificate-identity "https://github.com/vymalo/another-agentic-images/.github/workflows/app-factory.yml@refs/heads/main" \
  --certificate-oidc-issuer https://token.actions.githubusercontent.com
```

## Related

- arc42: [building block view](architecture/05-building-block-view.md) · [glossary](architecture/12-glossary.md)
