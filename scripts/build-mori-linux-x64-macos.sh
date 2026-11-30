#!/usr/bin/env bash
# Cross-build the Linux x86-64 musl codex executable on an Apple Silicon Mac.
# Bubblewrap's C library only builds on a Linux host, so this build embeds the
# digest of the bwrap from the same upstream npm release and ships that file.
# Needs Homebrew make: the make that Bazel bootstraps crashes on macOS 27.
set -euo pipefail

output=$(python3 -c 'import os, sys; print(os.path.abspath(sys.argv[1]))' "${1:?Usage: $0 OUTPUT_DIRECTORY BWRAP_SHA256}")
bwrap_sha256=${2:?Usage: $0 OUTPUT_DIRECTORY BWRAP_SHA256}
gmake=$(command -v gmake)
cd "$(dirname "$0")/.."

python3 scripts/mori_lock_versions.py codex-rs/Cargo.lock
python3 - "$bwrap_sha256" <<'EOF'
import re
import sys

def edit(path, change):
    text = open(path).read()
    new = change(text)
    assert new != text, path
    open(path, "w").write(new)

edit("codex-rs/bwrap/BUILD.bazel", lambda s: re.sub(
    r'genrule\(\n    name = "bwrap-sha256-env",.*?\n\)\n',
    'genrule(\n    name = "bwrap-sha256-env",\n    outs = ["bwrap.sha256.env"],\n'
    f'    cmd = "echo CODEX_BWRAP_SHA256={sys.argv[1]} > $@",\n'
    '    visibility = ["//codex-rs/linux-sandbox:__pkg__"],\n)\n',
    s.replace('"@platforms//os:linux": [":bwrap-ffi"],', '"@platforms//os:linux": [],')
     .replace('            "--cfg=bwrap_available",\n', ''),
    flags=re.S))
for path in ["codex-rs/cli/BUILD.bazel", "codex-rs/linux-sandbox/BUILD.bazel"]:
    edit(path, lambda s: s.replace('    extra_binaries = [\n        "//codex-rs/bwrap:bwrap",\n    ],\n', ""))
EOF

bazel --output_user_root="$output/bazel" build \
    --jobs="${BUILD_JOBS:-6}" \
    --disk_cache= \
    --repository_cache="$output/repository-cache" \
    --repo_contents_cache="$output/repo-contents-cache" \
    --platforms=@rules_rs//rs/platforms:x86_64-unknown-linux-musl \
    --compilation_mode=opt \
    --action_env=X86_64_UNKNOWN_LINUX_MUSL_MAKE="$gmake" \
    //codex-rs/cli:codex

llvm_strip=$(find "$output/bazel" -path '*llvm-toolchain-minimal-darwin-arm64/bin/llvm-strip' -print -quit)
mkdir -p "$output/bin"
"$llvm_strip" --strip-debug --strip-unneeded -o "$output/bin/codex" bazel-bin/codex-rs/cli/codex
shasum -a 256 "$output/bin/codex"
