# The `workspace` image

`ghcr.io/vymalo/another-agentic-images/workspace`: the toolchains of `agent-canvas` on a bare `debian:trixie-slim` (pinned by tag and digest), without OpenHands Agent Canvas. It is the runtime image for the adam-rs coder agent, and it is much smaller.

| Ecosystem | Baked in |
|---|---|
| Rust, Flutter/Dart, coding agents, language servers, browser, native deps | Exactly the `agent-canvas` set above (the Rust, Flutter, CLI, language server and obscura pins must match, and CI checks it) |
| Node | Node `26.14.0` from nodejs.org (pinned by version and sha256, in `/usr/local`) + corepack shims for pnpm and yarn; the pnpm store in `/cache` ([package caches](package-caches.md)). No npm or npx |
| Base | git, openssh-client, ca-certificates, gcc/g++/make, libssl-dev, tini |

- User `agent` (uid/gid 10001), home `/home/agent`; `/work` is owned by it, for mirrors and worktrees. `/work/workspaces` and `/workspaces` exist too, also owned by it: they are the parents of mount targets (see [Use it as a dev container](dev-container.md)), and a container runtime would otherwise create them as root.
- The build runs `apt-get upgrade` on top of the digest-pinned base, so the image carries the security fixes the archive has on the build day. The smoke test fetches pnpm through corepack, then deletes `~/.cache/node/corepack`. So the image ships no pnpm release, and corepack fetches a project's `packageManager` on first use.
- No npm and no npx. `toolchains/install.sh` installs the global tools first: the coding agents, `typescript`, `typescript-language-server`, `pyright` and the YAML, JSON, shell and Dockerfile language servers. Then it deletes npm, the `npm` and `npx` links, npm's global config and its log directory, all in the same layer. Node, corepack and `pnpm` stay. The smoke test asserts that `npm` and `npx` are absent and that the language servers and `pnpm` still answer. To add a global Node tool, install it in `toolchains/install.sh`, before the removal.
- `ENTRYPOINT ["tini", "--"]` and no default process: the coder image adds its binary.
- Not included: the ACP adapters (`claude-agent-acp`, `codex-acp`), which `agent-canvas` gets from upstream, and a Python interpreter (`pyright` runs on Node).
- Same layout contract as `agent-canvas`, with `/home/agent` in place of `/home/openhands`, except that the package caches live in `/cache` ([package caches](package-caches.md)).

**Tags:**
- `<rust toolchain>-<sha7>`, e.g. `1.100.0-<sha7>`: immutable. Pin this in deployments.
- `latest`: moving. There is no moving `<rust toolchain>` tag, because a Flutter or CLI bump would move it silently.

**Signature:** every push to `main` (and every `v*` tag) signs the pushed digest with cosign, keyless, in [`workspace.yml`](../.github/workflows/workspace.yml). The signature covers the digest, so each tag that points at it is signed. Verify before you pin:

```sh
cosign verify ghcr.io/vymalo/another-agentic-images/workspace:<tag> \
  --certificate-identity "https://github.com/vymalo/another-agentic-images/.github/workflows/workspace.yml@refs/heads/main" \
  --certificate-oidc-issuer https://token.actions.githubusercontent.com
```

The identity is the workflow file at the ref that built the image. For an image built from a `v*` tag, end it with `@refs/tags/<that tag>`. Renaming the workflow file breaks every verify. Pull requests build the image and never sign it.

**Bumping:** edit the `ARG`s at the top of [`workspace/Dockerfile`](../workspace/Dockerfile), and the same pins in `agent-canvas/Dockerfile`. New tools go in `toolchains/install.sh` and in both smoke tests. Merging to `main` publishes.

## Related

- arc42: [building block view](architecture/05-building-block-view.md) · [glossary](architecture/12-glossary.md)
