#!/bin/sh
# Fails when the pins shared by the images differ between their Dockerfiles, and
# when README.md's pinned-tools table is not what tools/pins-table.sh generates,
# and when a mise.toml pin is not an exact version or its flutter differs from the images'.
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
            TYPESCRIPT_VERSION TYPESCRIPT_LANGUAGE_SERVER_VERSION PYRIGHT_VERSION \
            YAML_LANGUAGE_SERVER_VERSION VSCODE_LANGSERVERS_EXTRACTED_VERSION \
            BASH_LANGUAGE_SERVER_VERSION DOCKERFILE_LANGUAGE_SERVER_VERSION \
            TAPLO_VERSION TAPLO_SHA256; do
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

# mise.toml pins the host tools of the checks; CI installs them from it
# (jdx/mise-action), so each must be an exact version, never "latest" or a range.
loose="$(sed -n 's/^\([A-Za-z0-9:_./"-]*\) *= *"\([^"]*\)".*/\1 \2/p' mise.toml | grep -Ev ' [0-9]+\.[0-9]+\.[0-9]+$' || true)"
if [ -n "$loose" ]; then
  echo "mise.toml: not an exact X.Y.Z version: ${loose}" >&2
  status=1
fi

# mise.toml's Flutter is the one the images bake in, so a laptop and an image run the same Dart.
mise_flutter="$(sed -n 's/^flutter *= *"\([^"]*\)".*/\1/p' mise.toml)"
image_flutter="$(sed -n 's/^ARG FLUTTER_VERSION=//p' "$a")"
if [ "$mise_flutter" != "$image_flutter" ]; then
  echo "mise.toml: flutter is '${mise_flutter}', ${a} FLUTTER_VERSION is '${image_flutter}'" >&2
  status=1
fi

[ "$status" = 0 ] && echo "shared pins match, README's pinned-tools table is current, mise.toml pins are exact and flutter matches the images"
exit "$status"
