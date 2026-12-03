# 5. Building block view

Three Dockerfiles share one install script. Shell scripts under `tools/` check the result, and a compose stack runs
the images beside mocks of the model providers.

```mermaid
flowchart LR
  recipe["toolchains/install.sh<br/>[Component: POSIX sh]<br/>Installs every shared toolchain"]
  ac["agent-canvas/Dockerfile<br/>[Container: Docker]<br/>Agent Canvas plus the toolchains"]
  ws["workspace/Dockerfile<br/>[Container: Docker]<br/>The toolchains on Debian"]
  af["app-factory/Dockerfile<br/>[Container: Docker]<br/>workspace plus App Factory tools"]
  tools["tools/<br/>[Component: sh, Node]<br/>Pin, language-server and dev container checks"]
  stack["compose.yaml and dev/<br/>[Container: Compose, WireMock]<br/>Mocks of the model providers"]
  recipe -->|"Bind-mounted, run once"| ac
  recipe -->|"Bind-mounted, run once"| ws
  ws -->|"Base image, pinned"| af
  tools -->|"Checks"| ac
  tools -->|"Checks"| ws
  tools -->|"Checks"| af
  stack -->|"Runs the pinned image"| ws
```

| Block | What it does | Page |
| --- | --- | --- |
| `toolchains/install.sh` | The only place that installs the shared toolchains, in one `RUN` | [How the images are built](../images.md) |
| `agent-canvas/Dockerfile` | Upstream Agent Canvas plus the toolchains; runs as `openhands` | [agent-canvas](../agent-canvas.md) |
| `workspace/Dockerfile` | The toolchains on `debian:trixie-slim`, user `agent` (uid 10001), no agent process | [workspace](../workspace.md) |
| `app-factory/Dockerfile` | `workspace` plus `fsp`, `cratestack`, `sqlx`, the Android SDK and NDK | [app-factory](../app-factory.md) |
| `tools/check-pins.sh`, `tools/pins-table.sh` | The shared pins are equal, and the README's pinned-tools table is generated | [How the images are built](../images.md) |
| `tools/check-language-servers.sh`, `tools/lsp-probe.mjs` | The four language servers answer, with no network | [agent-canvas](../agent-canvas.md) |
| `tools/check-devcontainer.sh` | The devcontainer CLI can use a built `workspace` image | [Use it as a dev container](../dev-container.md) |
| `tools/image-size.sh` | Reports the compressed size of an image | [How an image is released](../release-flow.md) |
| `compose.yaml`, `dev/` | The images beside WireMock mocks; `dev/try-*.sh` prove each CLI makes a file | [Local testing](../local-testing.md) |
| `.github/workflows/` | One workflow per image, plus compose, docs, commit lint and governance | [How an image is released](../release-flow.md) |
