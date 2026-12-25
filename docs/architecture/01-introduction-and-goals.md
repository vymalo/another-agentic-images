# 1. Introduction and goals

another-agentic-images builds container images with the toolchains already in them. The another-agentic family runs its
coder agents in them, and people use them to self-host OpenHands Agent Canvas or as a dev container base.

## Why the images exist

The upstream Agent Canvas image has no Rust or Flutter, so its agent installs them at run time into `$HOME` on the
container filesystem. Every restart then throws them away. These images bake the tools in, under `/opt`, so they
survive a restart and a volume mounted over the home directory.

## Quality goals

| Goal | What it means | How it is kept |
| --- | --- | --- |
| The tools survive mounts | Toolchains live under `/opt`, never under `$HOME` | The [layout contract](../layout-contract.md), rule 1 |
| Every image has the same tools | One install script, and the shared pins are equal in each Dockerfile | `tools/check-pins.sh`, in every image workflow |
| The tools work as the runtime user | The last `RUN` of each Dockerfile is a smoke test in a login shell as uid 10001 | The build fails when the smoke test fails |
| A build is reproducible | A base image is pinned by tag and digest; a download by version and sha256 | `tools/check-pins.sh` for the downloads; review for the rest, as [CONTRIBUTING.md](../../CONTRIBUTING.md) says |

## Stakeholders

| Who | What they need |
| --- | --- |
| The adam-rs coder and its run pods | The `workspace` image as their base and runtime |
| The App Factory coder agents | The `app-factory` image |
| `WhyThatFunction/home-os` | The `agent-canvas` image, pinned by its immutable tag |
| A repository with a `devcontainer.json` | The `workspace` image as a dev container base |
| Contributors | Checks that fail before a broken image is published |
