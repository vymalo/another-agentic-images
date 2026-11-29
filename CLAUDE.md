# Agent guide — another-agentic-images

`AGENTS.md` is a symlink to this file. Edit `CLAUDE.md` only.

## What this is

Container images for the another-agentic family and for self-hosting OpenHands Agent Canvas, with toolchains baked in:
`agent-canvas`, `workspace` and `app-factory`. Every tool change goes in `toolchains/install.sh` (run by `agent-canvas` and
`workspace`) and in **both** Dockerfiles' pins and smoke tests. What each image holds, who consumes it and how it is
checked: [docs/reference/images.md](docs/reference/images.md). All docs: [docs/README.md](docs/README.md).

## How we work

This repository follows AA-SSDLC. Load the `aa-ssdlc` skill before any change. It holds the
gates, the risk tiers and the documentation rules. Install or update the skills with
`npx skills add vaam-apps/aa-ssdlc`, pinned in `skills-lock.json`.

Rules of this repository that override the skills:

- For an image change, the guardrails are the "Layout contract" and the smoke test the `change-image` skill describes. Do not loosen them.
- Merge only after the pull request's own image build is green (see "Release").

## Layout contract — every change must keep these true

The whole text is [docs/reference/layout-contract.md](docs/reference/layout-contract.md); do not loosen it. In short:

1. Toolchains live under `/opt`, never under `$HOME`.
2. Pre-create the parents of nested mount points as the runtime user.
3. `PATH` and tool env go in `/etc/profile.d/10-toolchains.sh` as well as `ENV`.
4. Configure each tool in its own config file.
5. Keep npm postinstall scripts; self-updaters off.
6. Don't reinstall what upstream ships.
7. The last `RUN` is the smoke test.
8. One recipe: `toolchains/install.sh`, in a single `RUN`.
9. Package caches live under `/cache`.

Skill: `change-image` (`.agents/skills/change-image/SKILL.md`). Other skills: [docs/reference/skills.md](docs/reference/skills.md).

## Release

Don't merge before the PR's own image build is green. Deployments pin the immutable `<agent-canvas version>-<sha7>`
tag. How it works: [docs/explanation/release-flow.md](docs/explanation/release-flow.md).

## Commands

```sh
sh tools/check-pins.sh                                  # shared pins equal; README's pinned-tools table current
docker buildx build --check --platform linux/amd64 -f workspace/Dockerfile .   # lint; repo root is the context
git config core.hooksPath .githooks                     # once per clone
```

The full list, and local testing with the mocks: [docs/how-to/check-a-change.md](docs/how-to/check-a-change.md),
[docs/how-to/test-locally.md](docs/how-to/test-locally.md).

## Commits

Conventional Commits, enforced by `tools/commit-lint.sh` (local hook and CI).

## Pull requests

- Branch + PR against `main`; `gh`/`git push` via `zsh -i -c '…'`.
- Body follows `.github/PULL_REQUEST_TEMPLATE.md` (AI governance; the
  `AI Governance` check enforces it).
- Checks: `AI Governance`, `Commit Lint`, `Build agent-canvas` / `Build workspace` / `Build app-factory` when an image or `toolchains/` changes, and `Compose` when `compose.yaml` or `dev/` changes.
