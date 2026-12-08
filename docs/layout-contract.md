# The layout contract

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
   through `ARG`s. `workspace` deletes npm and npx after the last global install.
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

## Related

- arc42: [building block view](architecture/05-building-block-view.md) · [glossary](architecture/12-glossary.md)
