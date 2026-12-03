# 3. Context and scope

The repository turns upstream images and pinned downloads into three images, and publishes them to ghcr.io. It runs
nothing in production itself.

```mermaid
flowchart LR
  up["Upstreams<br/>[External]<br/>Debian, the Agent Canvas image, release downloads"]
  imgs["another-agentic-images<br/>[System: Dockerfiles, sh]<br/>Builds and smoke-tests the images"]
  reg["ghcr.io<br/>[External: registry]<br/>Holds the published images"]
  adam["adam-rs coder<br/>[System]<br/>Runs on workspace"]
  af["App Factory coder agents<br/>[System]<br/>Run on app-factory"]
  home["home-os<br/>[System]<br/>Deploys agent-canvas"]
  dev["Dev container tools<br/>[External]<br/>Start workspace as a dev container"]
  up -->|"Base images and downloads, HTTPS"| imgs
  imgs -->|"Pushes from main, OCI"| reg
  adam -->|"Pulls a pinned tag"| reg
  af -->|"Pulls a pinned tag"| reg
  home -->|"Pulls a pinned tag"| reg
  dev -->|"Pulls a pinned tag"| reg
```

| Neighbour | What crosses the boundary |
| --- | --- |
| Upstream base images | `ghcr.io/openhands/agent-canvas` and `debian:trixie-slim`, each pinned by tag and digest |
| Release downloads | Toolchains and CLIs, each pinned by an `ARG`; a downloaded release is pinned by version and sha256 |
| ghcr.io | The images, pushed only from `main` and `v*` tags. A pull request builds but never pushes |
| Consumers | They pull an immutable `<version>-<sha7>` tag; the moving tags are for trying an image |
| Model providers | None at build time. [Local testing](../local-testing.md) puts WireMock mocks in their place |
