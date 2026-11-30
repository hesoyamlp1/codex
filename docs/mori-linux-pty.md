# Mori Linux PTY patch

`mori/0.169.1` starts at `rust-v0.169.1`. The first fork commit stops the Unix
PTY writer when Tokio reports a write-side hangup. This fixes
[openai/codex#64696](https://github.com/openai/codex/issues/64696) with Code Mode
and unified exec available.

## Build and stage

Run on an x86-64 Linux build machine, including Ubuntu WSL on Windows. Install
the Bazel version in `.bazelversion`, the Rust toolchain in
`codex-rs/rust-toolchain.toml`, Git, GNU binutils and standard build tools.
Use a disposable Git checkout because Cargo updates the release workspace lock.

```sh
git clone --branch mori/0.169.1 https://github.com/hesoyamlp1/codex.git
cd codex
scripts/build-mori-linux-x64.sh /absolute/path/to/build
```

Transfer `codex-mori-linux-x64-musl.tar.gz` to the release machine. Install it
under a new `/root/.mori/runtime-upgrades/codex-0.169.1-mori1/` with the same
version's package metadata, ripgrep and voice resources. Put `bwrap` in
`codex-resources/` and the other executables in `bin/`. Run an isolated
app-server and verify the PTY reproducer and existing Agent Hub clients before
switching. Record the existing `readlink /usr/bin/codex` target. The release
operator can then atomically replace the symlink with one to the new `bin/codex`
and restart the service. Roll back by restoring the recorded target and
restarting the service again.

## Upgrade

Fetch the next upstream tag, then rebase the two fork commits onto it on a new
version branch. This keeps older release branches available for rollback.

```sh
git remote add upstream https://github.com/openai/codex.git
git fetch upstream --tags
git switch -c mori/NEXT mori/0.169.1
git rebase --onto rust-vNEXT rust-v0.169.1
```

If the next upstream release has fixed the bug, confirm with the same PTY
reproducer before dropping the patch. Rebuild and rerun the same isolated
checks for each version.
