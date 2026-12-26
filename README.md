# rattle-prebuilt

The [Rattle](https://github.com/anthropics/rattle) compiler for x86-64 Linux, already built, and a GitHub Action that installs it. <br>
[Building it yourself](#how-it-was-built) takes about **1.5 to 6 hours**.

[![proved build](https://github.com/BackendCat/rattle-prebuilt/actions/workflows/proved.yml/badge.svg)](https://github.com/BackendCat/rattle-prebuilt/actions/workflows/proved.yml)
[![Rattle at commit 3237c14](https://img.shields.io/badge/Rattle-3237c14-5cc8b8)](https://github.com/anthropics/rattle/tree/3237c1496bb7566637d2bacf51c67d8c984d4e56)
[![platform: x86-64 Linux](https://img.shields.io/badge/platform-x86--64%20Linux-e9a93c)](#limits)
[![license: Apache-2.0](https://img.shields.io/badge/license-Apache--2.0-blue)](LICENSE)

> [!WARNING]
> This is an unofficial build. [Anthropic](https://www.anthropic.com) did not make or check it.
> It needs x86-64 Linux with AVX2. A first build can use 14 GB of memory and 7 GB of disk.
> Version 2 refuses a nonempty destination, including one with hidden files. Version 1 can overwrite files and leave old files mixed in.

## In GitHub Actions

Start with a Rattle project on an Ubuntu runner with Bazelisk. The [sample project](image/project) includes a program and its proof. Copy its [.bazelversion](image/project/.bazelversion) for Bazel 9.3.1. Add `.cache` on its own line in [`.bazelignore`](image/project/.bazelignore) so that `//...` skips the downloaded sources. Include the [`user.bazelrc` import](image/project/.bazelrc) in `.bazelrc` for Rattle's build options.

```yaml
- uses: actions/checkout@3d3c42e5aac5ba805825da76410c181273ba90b1
- uses: BackendCat/rattle-prebuilt@d659636e0ac3d153a9e726d05bb61c16e03cdcf0 # v2
  with:
    url: https://github.com/BackendCat/rattle-prebuilt/releases/download/rattle-3237c1496/rattle-3237c1496-linux-x86_64.tar.zst
    sha256: b731d6d0c3fdf9127c165cf757b36b632e22212b0be28afb4628922cb0bb698f
- run: bazel build --jobs=4 //...
```

The Action checks the SHA-256 before unpacking Rattle into `.cache/upstream`.
When upgrading from v1, remove any step that creates the destination. The Action creates it if needed.
If you restore a trusted installation cached for this exact archive hash, skip the install step on an exact cache hit.
Otherwise choose a new or empty folder with `into`. Point `MODULE.bazel` at the `rattle` folder inside it.
With the default destination, use the following override.

```starlark
bazel_dep(name = "rattle")
local_path_override(
    module_name = "rattle",
    path = ".cache/upstream/rattle",
)
```

[A complete workflow](examples/workflow.yml) also frees disk space and runs the tests.

## In a container

```sh
docker pull ghcr.io/backendcat/rattle-prebuilt:3237c1496-warm
```

It has the compiler, Bazel and a C compiler. The `warm` image also contains the checked Rattle library. The [sample project](image/project) builds offline there. Other project dependencies can still need a download.

| Image | Download | On disk | First proved build of a small program |
|---|---|---|---|
| `3237c1496` | 0.4 GB | 2 GB | 12.5 minutes |
| `3237c1496-warm` | 2.9 GB | 13.4 GB | **72 seconds** |

Measured on a free GitHub runner on 2026-12-24.

## On your computer

Download the [archive](https://github.com/BackendCat/rattle-prebuilt/releases/download/rattle-3237c1496/rattle-3237c1496-linux-x86_64.tar.zst) to the project root. With GNU tar, zstd and sha256sum, run:

```sh
echo 'b731d6d0c3fdf9127c165cf757b36b632e22212b0be28afb4628922cb0bb698f  rattle-3237c1496-linux-x86_64.tar.zst' | sha256sum -c - &&
mkdir -p .cache && mkdir .cache/upstream &&
tar --zstd -xf rattle-3237c1496-linux-x86_64.tar.zst -C .cache/upstream
```

Use the same Bazel files as [above](#in-github-actions). The compiler is `.cache/upstream/rattle/build/rattle`. Its sha256 is `f33002fbf311d44a0c1d4df229dbcbed5bdb06e401a992fb12f615fdc35747e0`.

## How it was built

Rattle has no official binaries, so the compiler is built from source with its `bootstrap.sh`. As of 2026-12-24, that uses many cores poorly: the longest stage runs mostly on one. Depending on the machine, it can take from an hour and a half to six hours. People report [81 minutes on 96 cores and 4 hours on 4](https://github.com/anthropics/rattle/issues/13). It needs about **20 GB of disk**, and Rattle's README asks for **32 GB of memory**.

> [!NOTE]
> The compiler in this release took **3 hours 15 minutes** on a rented server with 8 cores and 32 GB of memory, from the unchanged source. Its sha256 is the one that [other people got](https://github.com/anthropics/rattle/issues/13) for this commit.

## What is inside

The compiler, and all files of the commit, unchanged. Its folder `skills` has instructions for AI agents that write Rattle. The download is **123 MB**, and unpacked it takes **956 MB** on disk. `scripts/pack.sh` packs the same files from a clean checkout and a compiler that you built. The compressed bytes can differ. Check the compiler hash separately. Give it the absolute path of a new output directory. Older versions can replace an existing archive and then fail with a relative path.

## Limits

- x86-64 Linux with AVX2, and this one commit of Rattle.
- The first build of a project also checks Rattle's own library. On a free GitHub runner with 4 cores, that took 13 minutes. It can use up to **14 GB of memory** and **7 GB of disk**.
- Bazel downloads a Rust toolchain and some crates during that build.
- The same sha256 as others shows that the compiler matches their builds. It does not show that the compiler has no bugs.

## License

The scripts are under [Apache-2.0](LICENSE). So are Rattle, AnTT and the x86 model, copyright 2026 Anthropic PBC: see [NOTICE](NOTICE).
