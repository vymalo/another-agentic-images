# 12. Glossary

| Term | Meaning |
| --- | --- |
| ACP adapter | The program Agent Canvas drives a coding CLI through (`claude-agent-acp`, `codex-acp`). Upstream ships them in `/acp-node`; `workspace` has none |
| Agent Canvas | The OpenHands web application that the `agent-canvas` image extends |
| Immutable tag | `<version>-<sha7>`: one build, never moved. Deployments pin it |
| Layout contract | The nine rules every image change keeps: [layout-contract.md](../layout-contract.md) |
| Mock | A WireMock stand-in for a model provider's API, in the compose stack |
| Moving tag | `latest`, and for `agent-canvas` also `<version>`: moves with each build from `main` |
| Package cache | The downloads of cargo, Go modules, npm and pnpm, kept under `/cache` in `workspace` |
| Runtime user | The user the image runs as, uid 10001: `agent` in `workspace` and `app-factory`, `openhands` in `agent-canvas` |
| Scenario | A switch in a prompt, such as `[mock:tool-call]`, that makes a mock answer in a set way |
| Shared pins | The `ARG`s that `agent-canvas` and `workspace` both set, and that must be equal |
| Smoke test | The last `RUN` of a Dockerfile: each tool runs in a login shell as the runtime user |
| Toolchain | A language's compiler and tools, such as Rust with cargo or Flutter with Dart |
