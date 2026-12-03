# Docs

The agent guide is [`CLAUDE.md`](../CLAUDE.md) (`AGENTS.md` is a link to it). The user-facing guide is
[`README.md`](../README.md); how to contribute is [`CONTRIBUTING.md`](../CONTRIBUTING.md).

| Page | What it holds |
| --- | --- |
| [Architecture](architecture/README.md) | The arc42: goals, context, building blocks and glossary |
| [The `agent-canvas` image](agent-canvas.md) | What it adds to upstream Agent Canvas, its tags and how to bump it |
| [The `workspace` image](workspace.md) | The toolchains on Debian, the runtime user, its tags |
| [The `app-factory` image](app-factory.md) | The App Factory tools on top of `workspace` |
| [Use it as a dev container](dev-container.md) | `workspace` as a containers.dev base image |
| [Package caches](package-caches.md) | The shared `/cache` volume |
| [The images and what is in them](images.md) | How the images are built: the install script, the pins and the checks |
| [The layout contract](layout-contract.md) | The rules every image change keeps |
| [How an image is released](release-flow.md) | Builds, tags and publishing |
| [Local testing](local-testing.md) | The images beside mocks of the model providers |
| [Local testing: working detail](local-testing.agent.md) | For agents: the rules of the compose stack and the mocks |
| [Check a change before you push](check-a-change.md) | The commands |
| [Check anonymous pull of a new package path](check-anonymous-pull.md) | The commands |
| [Skills](skills.md) | Which skill to load for which change |
