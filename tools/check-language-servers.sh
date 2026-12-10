#!/bin/sh
# Proves that the ten language servers baked into an image answer: rust-analyzer,
# typescript-language-server, pyright, gopls, taplo, yaml-language-server,
# vscode-json-language-server, bash-language-server, docker-langserver and clangd.
# The servers of adam-rs ADR 0091 are started with the settings the coder uses, so
# none fetches a schema. For each language the script runs
# the image as its runtime user, with no network, in a login shell, and drives the
# server over stdio with tools/lsp-probe.mjs against a tiny fixture from
# tools/lsp-fixtures/<language>/ (copied to a writable directory first):
#   initialize, didOpen of a file that holds ONE deliberate error, an error
#   diagnostic for that file, a definition request that lands on the known line
#   (not for taplo, vscode-json-language-server and docker-langserver, which
#   answer no definition: their fixtures prove the diagnostic only), shutdown, exit.
# Prints one line per language and exits non-zero when any of them missed.
# Used by agent-canvas.yml and workspace.yml after the build; also runnable by
# hand against any image the local Docker daemon has (or can pull).
#
# The slowest server is rust-analyzer (it loads the sysroot): its probe may wait
# 180 s. The fixtures need no network and the container gets none, so a server
# that wants to fetch something fails here instead of passing by luck.
# needs: docker.
# usage: tools/check-language-servers.sh [--first-four] <image>
# --first-four checks only rust-analyzer, typescript-language-server, pyright and
# gopls. app-factory uses it while its pinned base workspace image predates the
# other six; drop it from app-factory.yml when that pin moves to an image that has
# them. Every other caller checks all ten.
set -eu

usage() { echo "usage: $0 [--first-four] <image>" >&2; exit 2; }

only_first_four=0
if [ "${1:-}" = "--first-four" ]; then only_first_four=1; shift; fi
[ $# -eq 1 ] || usage
image=$1
command -v docker >/dev/null 2>&1 || { echo "check-language-servers: missing prerequisite: docker" >&2; exit 1; }

here="$(cd "$(dirname "$0")" && pwd)"
[ -f "${here}/lsp-probe.mjs" ] && [ -d "${here}/lsp-fixtures" ] || {
  echo "check-language-servers: lsp-probe.mjs or lsp-fixtures not found next to this script" >&2
  exit 1
}

# probe <label> <fixture dir> <timeout s> <probe flags and server...>
# The container script gets the fixture name and the probe's arguments as
# positional parameters ($0 is `bash`).
# shellcheck disable=SC2016 # the script runs in the container: $-expansions are meant for it
probe() {
  label=$1
  fixture=$2
  shift 2
  if out="$(docker run --rm --network none \
      --entrypoint bash \
      -e GOPROXY=off \
      -v "${here}/lsp-probe.mjs:/probe/lsp-probe.mjs:ro" \
      -v "${here}/lsp-fixtures:/probe/fixtures:ro" \
      "$image" -lc '
        set -eu
        d="$(mktemp -d)"
        cp -r "/probe/fixtures/$1/." "$d"
        shift
        cd "$d"
        exec node /probe/lsp-probe.mjs --root . "$@"
      ' bash "$fixture" "$@" 2>&1)"; then
    echo "ok   ${label}: $(printf '%s\n' "$out" | grep -E '^(diagnostic|definition):' | tr '\n' ' ')"
  else
    echo "FAIL ${label}"
    printf '%s\n' "$out" | sed 's/^/     /'
    failed=1
  fi
}

failed=0
probe rust-analyzer rust \
  --file src/main.rs --language rust --def 4:29 --expect src/util.rs:0 --timeout 180 -- rust-analyzer
probe typescript-language-server typescript \
  --file src/main.ts --language typescript --def 3:13 --expect src/util.ts:0 --timeout 60 -- typescript-language-server --stdio
probe pyright python \
  --file main.py --language python --def 3:7 --expect util.py:0 --timeout 60 -- pyright-langserver --stdio
probe gopls go \
  --file main.go --language go --def 6:14 --expect util.go:2 --timeout 90 -- gopls serve

if [ "$only_first_four" = 1 ]; then
  [ "$failed" = 0 ] && echo "ok: the first four language servers answer in ${image}"
  exit "$failed"
fi

# ADR 0091: the coder starts each of these with no schema download.
probe taplo toml \
  --file config.toml --language toml --timeout 60 \
  --settings '{"evenBetterToml":{"schema":{"enabled":false}}}' -- taplo lsp stdio
probe yaml-language-server yaml \
  --file config.yaml --language yaml --def 2:11 --expect config.yaml:0 --timeout 60 \
  --settings '{"yaml":{"schemaStore":{"enable":false},"kubernetesCRDStore":{"enable":false}}}' \
  -- yaml-language-server --stdio
probe vscode-json-language-server json \
  --file config.json --language json --timeout 60 \
  --init '{"handledSchemaProtocols":["file"]}' -- vscode-json-language-server --stdio
probe bash-language-server shell \
  --file main.sh --language shellscript --def 7:2 --expect main.sh:2 --timeout 60 -- bash-language-server start
probe docker-langserver dockerfile \
  --file Dockerfile --language dockerfile --timeout 60 -- docker-langserver --stdio
probe clangd c \
  --file main.c --language c --def 5:9 --expect main.c:0 --timeout 60 -- clangd --background-index=false

[ "$failed" = 0 ] && echo "ok: all ten language servers answer in ${image}"
exit "$failed"
