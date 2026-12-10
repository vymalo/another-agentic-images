# Roadmap

This is the roadmap of another-agentic-images: the toolchain container images that agents work in. It says what is
built, what is left, and where you can help. Its items come from the family's roadmap as it was on 2026-11-28, and
each keeps its date.

The other repositories of the family keep their own roadmaps:
[another-agentic-system](https://github.com/vymalo/another-agentic-system/blob/main/ROADMAP.md),
[another-adam-rs](https://github.com/vymalo/another-adam-rs/blob/main/ROADMAP.md) and
[another-agentic-platform](https://github.com/vymalo/another-agentic-platform/blob/main/ROADMAP.md).
The milestones and their epics are in another-agentic-system, which this page calls sys.

## Where it stands (2026-12-09)

**Built and proven.** The three images build, pass their smoke test as uid 10001 and answer the language-server and
dev-container checks in CI. The last runs on `main` passed: the image builds for `a42cb19` and the Compose run for `89f9fbe` (both 2026-12-08, conclusion `success`). All three pull anonymously
(*verified 2026-11-28* with a manifest request to `ghcr.io`: `agent-canvas`, `workspace` and the third image answered
200).

**Releases.** This repository has no release-please, on purpose. It publishes `<version>-<sha7>` tags from `main`, as
[How an image is released](docs/release-flow.md) says.

## What is missing, incomplete and long

*Read on 2026-12-09 from `main`, its README and its CLAUDE.md.* Open issues that day: 1. A row says what proves it,
or what has never run.

| Missing: not started | What it is | Card |
|---|---|---|
| linux/arm64 | Flutter and several release tarballs are x86_64 only (the README's statement, *unverified* here) | no card yet |
| `workspace` as the default dev container for a repository without a `devcontainer.json` | adam's planned slice 7b; the image is ready as a base, the consumer is not | adam ADR 0052 |

| Incomplete: started, or built but unproven | What proves it, or what has never run | Card |
|---|---|---|
| The three CLIs (Claude Code, Codex, OpenCode) | Run only against WireMock stand-ins; never against a real model | no card yet |
| The obscura browser | In the smoke tests; the `workspace` smoke test serves a page, runs `obscura fetch ... --screenshot` and asserts the PNG is non-empty (`workspace/Dockerfile` lines 193-215) | no card yet |
| The six language servers of adam-rs ADR 0091 (taplo, YAML, JSON, shell, Dockerfile, clangd; 2026-12-10) | Built in the install script, both Dockerfiles and the check script, which now proves ten servers. Each probe ran against the real server, with the coder's no-schema settings, outside the image (2026-12-10). The image build and `tools/check-language-servers.sh` in CI have not run on `main` yet. Then adam-rs bumps its `WORKSPACE_TAG` | [#21](https://github.com/vymalo/another-agentic-images/issues/21) |
| A pinned Python interpreter in `workspace` (3.14.11, python-build-standalone, 2026-12-10) | Built in the install script and the `workspace` Dockerfile and smoke test; the image build in CI has not run on `main` yet. `agent-canvas` keeps the Python its base ships, so it has no pin | no card yet |
| The shared `/cache` volume | Proven on the image; sharing it across pods is a deployment's own test | no card yet |

| Needs more time | Why it is big | Card |
|---|---|---|
| arm64 for every tool | Each upstream tool needs an arm64 build; Flutter may have none | no card yet |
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
