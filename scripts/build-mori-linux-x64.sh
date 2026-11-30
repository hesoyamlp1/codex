#!/usr/bin/env bash
set -euo pipefail

output=$(realpath -m "${1:?Usage: $0 OUTPUT_DIRECTORY}")
cd "$(dirname "$0")/.."

# Release tags change workspace versions in Cargo.toml.
(cd codex-rs && cargo update --workspace)

bazel --output_user_root="$output/bazel" build \
    --jobs="${BUILD_JOBS:-8}" \
    --disk_cache= \
    --repository_cache="$output/repository-cache" \
    --repo_contents_cache="$output/repo-contents-cache" \
    --platforms=@rules_rs//rs/platforms:x86_64-unknown-linux-musl \
    --//codex-rs:runtime_package_build_mode=release \
    //codex-rs:runtime_package_primary

mkdir -p "$output/bin"
tar -xzf bazel-bin/codex-rs/runtime_package_primary.tar.gz -C "$output/bin"
# The Codex build embeds the digest of bwrap, which Bazel has already stripped.
strip --strip-debug --strip-unneeded "$output/bin"/codex{,-code-mode-host,-exec-server,-responses-api-proxy}
tar -czf "$output/codex-mori-linux-x64-musl.tar.gz" -C "$output/bin" \
    codex codex-code-mode-host codex-exec-server codex-responses-api-proxy bwrap
sha256sum "$output/codex-mori-linux-x64-musl.tar.gz"
