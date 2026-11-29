#!/bin/sh
# Fails when the pins shared by the images differ between their Dockerfiles, and
# when README.md's pinned-tools table is not what tools/pins-table.sh generates.
# Both images run toolchains/install.sh and must provide the same tools, so
# these ARGs must be equal in agent-canvas/Dockerfile and workspace/Dockerfile.
# Run from the repo root (every image workflow does, before building).
set -eu

a=agent-canvas/Dockerfile
b=workspace/Dockerfile
status=0
for name in RUST_TOOLCHAIN FLUTTER_VERSION SCCACHE_VERSION CARGO_BINSTALL_VERSION \
            CLAUDE_CODE_VERSION CODEX_VERSION OPENCODE_VERSION \
            OBSCURA_VERSION OBSCURA_SHA256 GO_VERSION GO_SHA256 GOPLS_VERSION \
            TYPESCRIPT_VERSION TYPESCRIPT_LANGUAGE_SERVER_VERSION PYRIGHT_VERSION; do
  va="$(sed -n "s/^ARG ${name}=//p" "$a")"
  vb="$(sed -n "s/^ARG ${name}=//p" "$b")"
  if [ -z "$va" ] || [ "$va" != "$vb" ]; then
    echo "pin mismatch: ${name}: ${a}='${va}' ${b}='${vb}'" >&2
    status=1
  fi
done
# The README's table of tools and versions is generated from the Dockerfiles.
# A stale table is a documentation defect: the reader sees a version the image
# no longer bakes in.
expected="$(sh tools/pins-table.sh)"
actual="$(sed -n '/^<!-- pins:start -->$/,/^<!-- pins:end -->$/p' README.md | sed '1d;$d')"
if [ "$actual" != "$expected" ]; then
  echo "README.md: the pinned-tools table is stale; run tools/pins-table.sh and replace the lines between <!-- pins:start --> and <!-- pins:end -->" >&2
  status=1
fi

[ "$status" = 0 ] && echo "shared pins match, README's pinned-tools table is current"
exit "$status"
