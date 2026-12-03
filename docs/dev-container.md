# Use it as a dev container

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
- **Size.** The image is large (the toolchains of [`workspace`](workspace.md)), and amd64 only. A repository that needs one tool can use a smaller image of its own.
- **Who uses it.** The adam-rs coder (`vymalo/another-adam-rs`) takes it as its base image and, on Kubernetes, as the default image of a run pod. A repository can also name it as the `image` of its own `devcontainer.json`, and the coder then runs a run's commands in a run pod of that image (adam-rs ADR 0052; no container engine runs at run time). `/work/workspaces` is the parent of the coder's per-run workspace folders.

`tools/check-devcontainer.sh <image>` proves the above against a built image: the CLI merges the label, `up` succeeds, and in a login shell `whoami` is `agent`, `rustc`, `cargo`, `node`, `git` and `opencode` run, `/work/workspaces` and `/workspaces` belong to uid 10001, and a file made in the mounted folder belongs to the host user. `workspace.yml` runs it after every build (needs `docker`, `node`, `jq`; with the setup-buildx builder, `BUILDX_BUILDER=default`, see the script).

## Related

- arc42: [building block view](architecture/05-building-block-view.md) · [glossary](architecture/12-glossary.md)
