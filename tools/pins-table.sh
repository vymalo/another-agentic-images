#!/bin/sh
# Prints the Markdown table of every tool the images pin, from the Dockerfiles' ARGs.
# README.md carries the output between <!-- pins:start --> and <!-- pins:end -->;
# tools/check-pins.sh regenerates it and fails when the two disagree.
# Run from anywhere: it cd's to the repository root.
set -eu
cd "$(dirname "$0")/.."

# arg <image dir> <ARG name>: the value, empty when the Dockerfile does not set it.
arg() {
  sed -n "s/^ARG $2=//p" "$1/Dockerfile" | head -n 1
}

# cell <image dir> <ARG name>: the value, `inherited` when the image builds on
# workspace and does not repeat the pin, `—` when the image does not have the tool.
cell() {
  value=$(arg "$1" "$2")
  if [ -n "$value" ]; then
    printf '%s' "$value"
  elif [ "$1" = app-factory ] && [ -n "$(arg workspace "$2")" ]; then
    printf 'inherited'
  else
    printf '—'
  fi
}

# The backticks below are Markdown, not command substitution.
# shellcheck disable=SC2016
printf '| Tool | `ARG` | `agent-canvas` | `workspace` | `app-factory` |\n'
printf '|---|---|---|---|---|\n'
while IFS='|' read -r label name; do
  [ -n "$label" ] || continue
  # shellcheck disable=SC2016
  printf '| %s | `%s` | %s | %s | %s |\n' \
    "$label" "$name" "$(cell agent-canvas "$name")" "$(cell workspace "$name")" \
    "$(cell app-factory "$name")"
done <<'PINS'
rustup|RUSTUP_VERSION
Rust toolchain|RUST_TOOLCHAIN
Flutter|FLUTTER_VERSION
sccache|SCCACHE_VERSION
cargo-binstall|CARGO_BINSTALL_VERSION
just|JUST_VERSION
cargo-nextest|CARGO_NEXTEST_VERSION
cargo-deny|CARGO_DENY_VERSION
Claude Code|CLAUDE_CODE_VERSION
Codex|CODEX_VERSION
OpenCode|OPENCODE_VERSION
obscura|OBSCURA_VERSION
Go|GO_VERSION
gopls|GOPLS_VERSION
TypeScript|TYPESCRIPT_VERSION
typescript-language-server|TYPESCRIPT_LANGUAGE_SERVER_VERSION
Pyright|PYRIGHT_VERSION
yaml-language-server|YAML_LANGUAGE_SERVER_VERSION
vscode-langservers-extracted|VSCODE_LANGSERVERS_EXTRACTED_VERSION
bash-language-server|BASH_LANGUAGE_SERVER_VERSION
dockerfile-language-server-nodejs|DOCKERFILE_LANGUAGE_SERVER_VERSION
taplo|TAPLO_VERSION
Node|NODE_VERSION
Python (python-build-standalone)|PYTHON_VERSION
Python build tag|PYTHON_BUILD_TAG
fsp|FSP_VERSION
cratestack|CRATESTACK_VERSION
sqlx|SQLX_CLI_VERSION
flutter_rust_bridge_codegen|FLUTTER_RUST_BRIDGE_CODEGEN_VERSION
cargo-ndk|CARGO_NDK_VERSION
Android compile SDK|ANDROID_COMPILE_SDK
Android build-tools|ANDROID_BUILD_TOOLS
Android cmdline-tools|ANDROID_CMDLINE_TOOLS_ARCHIVE
Android NDK|ANDROID_NDK_VERSION
PINS
