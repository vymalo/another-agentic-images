# Local testing: working detail (agent page)

For people: [local-testing.md](local-testing.md)

`compose.yaml` (repo root) runs the images beside WireMock mocks of the model
providers, so the baked CLIs work offline: `mock-openai` (the Responses API,
`/v1/responses`, for OpenCode and Codex: Responses is the default API, never Chat Completions), `mock-anthropic` (`/v1/messages` for
Claude Code), `workspace` (published image, pinned), `workspace-build` (profile
`build`, from `workspace/Dockerfile`), `agent-canvas` (profile `agent-canvas`).
Mappings live in `dev/wiremock/<mock>/`; scenario switches (`[mock:tool-call]`,
`[mock:rate-limit]`, `[mock:server-error]`) are in `dev/wiremock/README.md`.
`dev/probe-mocks.sh` curls every endpoint and scenario from the host.
`dev/try-{opencode,claude,codex}.sh` run inside the container (mounted at
`/dev-scripts`) and assert the agent created `hello.txt`; keep them POSIX sh and
shellcheck-clean. [local-testing.md](local-testing.md) is the user-facing guide.

- **The layout contract applies to compose too.** Never mount a volume or file
  under the runtime user's `$HOME` unless the image pre-creates the directory
  (a missing mount parent is root-owned). Volumes go on `/work` and on paths
  the agent-canvas image declares (`~/.openhands`, `/projects`).
- **Pins.** Pin WireMock, `workspace` and `agent-canvas` by
  tag and digest. After a release you want to try, bump them in
  `compose.yaml` and check anonymous pull (see [the how-to](check-anonymous-pull.md)).
- **Mocks must match real client behaviour.** Verify a mapping change with the
  real CLIs at the versions in the Dockerfiles, not only with `curl` (Codex
  rejects `wire_api = "chat"` and ignores `OPENAI_BASE_URL`; Claude Code
  retries 429/5xx for minutes unless `CLAUDE_CODE_MAX_RETRIES` is set).
- `.github/workflows/compose.yml` (paths: `compose.yaml`, `dev/**`) validates
  the file for every profile, starts the mocks, runs `probe-mocks.sh` and the three
  `try-*.sh` scripts in the pinned workspace image.
