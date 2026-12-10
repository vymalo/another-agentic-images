# Check a change before you push

```sh
docker buildx build --check --platform linux/amd64 -f agent-canvas/Dockerfile .   # lint (repo root is the context)
docker buildx build --check --platform linux/amd64 -f workspace/Dockerfile .      # lint
docker buildx build --check --platform linux/amd64 -f app-factory/Dockerfile .    # lint
sh tools/pins-table.sh                                                           # the README's pinned-tools table, generated
sh -n toolchains/install.sh && sh tools/check-pins.sh                             # syntax; shared pins equal and the README table current
shellcheck tools/pins-table.sh tools/check-pins.sh                               # clean
sh tools/check-devcontainer.sh <image>                                            # the devcontainer CLI can use a built workspace image (docker, node, jq)
shellcheck tools/check-devcontainer.sh                                            # clean
sh tools/check-language-servers.sh <image>                                        # the ten language servers answer in a built image (docker; no network); --first-four for app-factory, until its base has all ten
shellcheck tools/check-language-servers.sh && node --check tools/lsp-probe.mjs    # clean
sh tools/image-size.sh --layers <registry/name:tag | oci.tar>                     # compressed size (bytes on stdout) + per-layer table (stderr)
docker compose --profile '*' config -q && shellcheck dev/*.sh                     # compose.yaml valid for every profile; dev scripts clean
docker compose up -d --wait mock-openai mock-anthropic                            # the mocks (docs/local-testing.md)
git config core.hooksPath .githooks                                               # once per clone
```
