"""Set release versions for workspace packages in Cargo.lock.

Release tags bump Cargo.toml but leave workspace packages at 0.0.0 in the lock.
`cargo update --workspace` fixes that too, but it fetches every Git dependency
with submodules, including the full rusty_v8 Chromium tree.
"""
import re
import sys

lock_path = sys.argv[1]
manifest = open("codex-rs/Cargo.toml").read()
version = re.search(r'^version = "([^"]+)"', manifest, re.M).group(1)
blocks = open(lock_path).read().split("\n\n")
for i, block in enumerate(blocks):
    if block.startswith("[[package]]") and "source = " not in block:
        blocks[i] = block.replace('version = "0.0.0"', f'version = "{version}"', 1)
open(lock_path, "w").write("\n\n".join(blocks))
