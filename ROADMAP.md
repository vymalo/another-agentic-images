# Roadmap

This is the roadmap of another-agentic-images: the toolchain container images that agents work in. It says what is
built, what is left, and where you can help. Its items come from the family's roadmap as it was on 2026-11-28, and
each keeps its date.

The other repositories of the family keep their own roadmaps:
[another-agentic-system](https://github.com/vymalo/another-agentic-system/blob/main/ROADMAP.md),
[another-adam-rs](https://github.com/vymalo/another-adam-rs/blob/main/docs/reference/roadmap.md) and
[another-agentic-platform](https://github.com/vymalo/another-agentic-platform/blob/main/ROADMAP.md).
The milestones and their epics are in another-agentic-system, which this page calls sys.

## Where it stands (2026-11-28)

**Built and proven.** The three images build, pass their smoke test as uid 10001 and answer the language-server and
dev-container checks in CI. The last runs on `main` passed (2026-11-26 and 2026-11-27). All three pull anonymously
(*verified 2026-11-28* with a manifest request to `ghcr.io`: `agent-canvas`, `workspace` and the third image answered
200).

**Releases.** This repository has no release-please, on purpose. It publishes `<version>-<sha7>` tags from `main`, as
[How an image is released](docs/release-flow.md) says.

## What is missing, incomplete and long

*Read on 2026-11-28 from `main`, its README and its CLAUDE.md.* Open issues that day: 1. A row says what proves it,
or what has never run.

| Missing: not started | What it is | Card |
|---|---|---|
| linux/arm64 | Flutter and several release tarballs are x86_64 only (the README's statement, *unverified* here) | no card yet |
| A Python interpreter | In no image; `pyright` runs on Node | no card yet |
| `workspace` as the default dev container for a repository without a `devcontainer.json` | adam's planned slice 7b; the image is ready as a base, the consumer is not | adam ADR 0052 |

| Incomplete: started, or built but unproven | What proves it, or what has never run | Card |
|---|---|---|
| The three CLIs (Claude Code, Codex, OpenCode) | Run only against WireMock stand-ins; never against a real model | no card yet |
| The obscura browser | In the smoke tests; a page rendered by it is not checked in CI | no card yet |
| The shared `/cache` volume | Proven on the image; sharing it across pods is a deployment's own test | no card yet |
| Local compose | Pins `workspace` and `agent-canvas` at `bc97d51`, older than `main` | no card yet |
| GitHub Actions on Node 20 | Workflows still to move | [img#13](https://github.com/vymalo/another-agentic-images/issues/13) |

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

| Issue | Size | What it takes |
|---|---|---|
| [Move GitHub Actions off Node 20](https://github.com/vymalo/another-agentic-images/issues/13) | S | Update the `actions/*` majors |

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
