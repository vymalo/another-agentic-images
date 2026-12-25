# Roadmap

This is the roadmap of another-agentic-images: the toolchain container images that agents work in. It says what is
built, what is left, and where you can help. Its items come from the family's roadmap as it was on 2026-11-28, and
each keeps its date.

The other repositories of the family keep their own roadmaps:
[another-agentic-system](https://github.com/vymalo/another-agentic-system/blob/main/ROADMAP.md),
[another-adam-rs](https://github.com/vymalo/another-adam-rs/blob/main/ROADMAP.md) and
[another-agentic-platform](https://github.com/vymalo/another-agentic-platform/blob/main/ROADMAP.md).
The milestones and their epics are in another-agentic-system, which this page calls sys.

## Where it stands (2026-12-18)

**Built and proven.** The three images build, pass their smoke test as uid 10001 and answer the language-server and
dev-container checks in CI. The last runs on `main` passed: the workspace and agent-canvas builds for `e0ada7d` (2026-12-16) and the Compose run for `d9eceb0` (2026-12-14), conclusion `success`. All three pull anonymously
(*verified 2026-11-28* with a manifest request to `ghcr.io`: `agent-canvas`, `workspace` and the third image answered
200).

**Proven on `main` on 2026-12-10.** The image builds for `ad9df5b` passed (conclusion `success`). The workspace and
agent-canvas builds ran the language-server check, which now proves ten servers, including the six of adam-rs ADR 0091
([#21](https://github.com/vymalo/another-agentic-images/issues/21)). The `workspace` smoke test proves the pinned
Python 3.14.11.

**Go 1.27.5, 2026-12-16 ([#47](https://github.com/vymalo/another-agentic-images/pull/47)).** `GO_VERSION` and `GO_SHA256` moved
in both Dockerfiles, and gopls is rebuilt with that Go. Proof: `sh tools/check-pins.sh` and the `Build workspace` and
`Build agent-canvas` jobs for `e0ada7d`, all `success`. The Trivy result that motivated it is read in
adam-rs#993, not re-run here.

**The consumer's pin.** adam-rs's `deploy/coder/values.yaml` pins `1.100.0-6fde59f` (read 2026-12-25), so the
language servers, Python and Go 1.27.5 reach the coder. `compose.yaml` pins the same tag (`compose.yaml:103`).

**Built and proven: image signing.** The three image workflows sign the pushed digest with cosign, keyless, and verify it
right after against their own workflow identity. The first signing runs on `main` passed: `workspace`
([50438189271](https://github.com/vymalo/another-agentic-images/actions/runs/50438189271)), then on 2026-12-25
`agent-canvas` ([51738881215](https://github.com/vymalo/another-agentic-images/actions/runs/51738881215)) and
`app-factory` ([51738881252](https://github.com/vymalo/another-agentic-images/actions/runs/51738881252)).

**Decided: no linux/arm64.** There is no linux/arm64 build, and none is planned (the owner decided on 2026-12-10;
[the image guide](docs/images.md)).

**Built and proven: the obscura browser.** The `workspace` smoke test serves a page, runs `obscura fetch ... --screenshot`
and asserts the PNG is non-empty (`workspace/Dockerfile`, from line 213).

**Built: every download is checked, 2026-12-25.** Before, rustup, cargo-binstall, sccache and Flutter came down without a
checksum. And `just`, `cargo-nextest` and `cargo-deny` were whatever was newest on the build day. Now each has a fixed
version and a sha256, and `tools/check-pins.sh` fails on a download without one. [What checks a
download](docs/images.md) names the three tools whose publisher states no checksum.

**Releases.** This repository has no release-please, on purpose. It publishes `<version>-<sha7>` tags from `main`, as
[How an image is released](docs/release-flow.md) says.

## What is missing, incomplete and long

*Read on 2026-12-18 from `main`, its README and its CLAUDE.md.* Open issues that day: 0. A row says what proves it,
or what has never run.

| Missing: not started | What it is | Card |
|---|---|---|
| `workspace` as the default dev container for a repository without a `devcontainer.json` | Built on the adam-rs side (slice 7b, decided 2026-12-12, and its chart, 7c). The image is ready as a base. The consumer pins `1.100.0-6fde59f` | adam ADR 0052 |

| Incomplete: started, or built but unproven | What proves it, or what has never run | Card |
|---|---|---|
| The three CLIs (Claude Code, Codex, OpenCode) | Run only against WireMock stand-ins; never against a real model | no card yet |
| `agent-canvas` pin in `compose.yaml` | It is still `1.24.0-ad9df5b`, built before Go 1.27.5 (#47) and before signing. The `workspace` pin there and the `app-factory` base are `1.100.0-6fde59f` | no card yet |
| The shared `/cache` volume | Proven on the image; sharing it across pods is a deployment's own test | no card yet |

| Needs more time | Why it is big | Card |
|---|---|---|
| Proving a pin bump on real work | The smoke test proves tools start; only real tasks in a run pod prove they work, and that waits for R3 | [sys#359](https://github.com/vymalo/another-agentic-system/issues/359) |

## Where this repository's work sits

The family ships in steps, agreed with the owner on 2026-11-19: layer 2 (chat in production), then R2 (agents on the
person's computer). R3 follows: agents in the cloud, safe for many people. The steps name no must of this
repository. Its work is part of one track:

- **No Podman** ([sys#359](https://github.com/vymalo/another-agentic-system/issues/359)), decided on 2026-11-19, with
  adam, sys and plat. A repository's own environment becomes a run pod of its image. The track is exempt from the
  release rule (the owner, 2026-11-19), so it merges as it is built.

## Good first issues

No good first issue is open in this repository today. Ask in the family's other roadmaps.

## How the work is organised

Decisions are ADRs in another-agentic-system and another-adam-rs, and `AD-NNN` entries in another-agentic-platform.
This repository keeps its rules in its README and CLAUDE.md.

## How to help

1. **Pick an issue.** Start with a [good first issue](#good-first-issues).
2. **Claim it** by commenting on the issue. If you stop, say so, so someone else can take it.
3. **Agree the approach first** on a large ticket, or any change to a toolchain pin.
4. **Follow the [contributing guide](CONTRIBUTING.md).** AI-assisted work is welcome and is declared in the pull request.
5. **Report a security problem privately,** never in a public issue: [SECURITY.md](SECURITY.md).

## Keeping this current

Change `ROADMAP.md` when a row moves: a gap closed, a proof run, a new gap found. A pull request that closes a row
updates this file in the same pull request.
