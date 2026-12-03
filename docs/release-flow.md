# How an image is released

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

## Related

- arc42: [building block view](architecture/05-building-block-view.md) · [glossary](architecture/12-glossary.md)
