# Package caches

The caches of cargo, Go modules, npm and pnpm live in `/cache`, not in the home, which is lost when a run's environment is released. A deployment mounts one volume there (in Kubernetes a ReadWriteMany one) and the downloads survive. With nothing mounted `/cache` is a plain directory owned by `agent` and everything works as before, without sharing. `agent-canvas` is unchanged: its caches stay under its home.

| Tool | Setting | Value | Where it is set |
|---|---|---|---|
| cargo | `CARGO_HOME` | `/cache/cargo`: registry, git checkouts, the package-cache lock | `ENV` and `/etc/profile.d/10-toolchains.sh` |
| `cargo install`, cargo-binstall | `CARGO_INSTALL_ROOT` | `/home/agent/.cargo`: private, first on `PATH` as before | same |
| Go | `GOMODCACHE` | `/cache/go/mod`: downloaded modules. `GOPATH` stays `~/go` and the build cache `~/.cache/go-build`, private | `ENV` and `/etc/profile.d/10-toolchains.sh` |
| npm | `cache` | `/cache/npm` | the global npmrc of Node's prefix, `/usr/local/etc/npmrc` |
| pnpm | `store-dir`, `storeDir` | `/cache/pnpm-store` | `~/.config/pnpm/rc` (pnpm 10) and `config.yaml` (pnpm 12) |

```yaml
# Pod spec, trimmed: one shared claim, writable by uid/gid 10001.
securityContext: { fsGroup: 10001 }          # or chown the volume once, where the driver ignores fsGroup
containers:
  - name: agent
    image: ghcr.io/vymalo/another-agentic-images/workspace:<tag>
    volumeMounts: [{ name: cache, mountPath: /cache }]
volumes:
  - name: cache
    persistentVolumeClaim: { claimName: agent-cache }   # ReadWriteMany
```

- **Only `/cache` exists in the image.** A mounted volume hides what the image put there, so each tool creates its own subdirectory on first use. The volume's root must be writable by uid 10001, and a Kubernetes volume brings its own owner, which the image cannot set.
- **One trust domain.** Every run that mounts the volume trusts everything on it: a run can write `/cache/cargo/config.toml`, and rustup puts `$CARGO_HOME/bin` first on the `PATH` of everything cargo starts. pnpm's [docs](https://pnpm.io/settings/store) say the same of its store. Do not share the volume between tenants, and do not `cargo login` there (the token goes to `$CARGO_HOME/credentials.toml`, *verified 2026-10-11*, [cargo-login](https://doc.rust-lang.org/cargo/commands/cargo-login.html)). Only `cargo install` binaries stay private, in `~/.cargo/bin`.
- **Different filesystem, different behaviour.** pnpm copies packages instead of hard-linking them when `/cache` is on another filesystem than the project (`/work`). Cargo skips file locking on an NFS mount, so concurrent cargo processes there are not serialised by the package-cache lock (*verified 2026-10-11*, pnpm docs and cargo's `src/cargo/util/flock.rs`).
- **Not moved:** Dart's `PUB_CACHE` (`~/.pub-cache`: `dart pub global activate` puts executables in its `bin/`, and pub's concurrency handling for git sources is not documented), corepack's cache, pnpm's metadata cache (`~/.cache/pnpm`) and sccache (an S3 backend is planned).
- **The pnpm settings are in the home.** A volume mounted over `~/.config/pnpm` hides them and pnpm falls back to its default store.

## Related

- arc42: [building block view](architecture/05-building-block-view.md) · [glossary](architecture/12-glossary.md)
