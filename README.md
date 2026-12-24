# rattle-prebuilt

The [Rattle](https://github.com/anthropics/rattle) compiler for x86-64 Linux, already built, and a GitHub Action that installs it. Building it yourself takes four to six hours.

[![Rattle at commit 3237c14](https://img.shields.io/badge/Rattle-3237c14-5cc8b8)](https://github.com/anthropics/rattle/tree/3237c1496bb7566637d2bacf51c67d8c984d4e56)
[![platform: x86-64 Linux](https://img.shields.io/badge/platform-x86--64%20Linux-e9a93c)](#limits)
[![license: Apache-2.0](https://img.shields.io/badge/license-Apache--2.0-blue)](LICENSE)

This is an unofficial build. The compiler has the sha256 that [other people got](https://github.com/anthropics/rattle/issues/13) when they built the same commit.

## In GitHub Actions

```yaml
- uses: actions/checkout@v4
- uses: BackendCat/rattle-prebuilt@v1
  with:
    url: https://github.com/BackendCat/rattle-prebuilt/releases/download/rattle-3237c1496/rattle-3237c1496-linux-x86_64.tar.zst
    sha256: b731d6d0c3fdf9127c165cf757b36b632e22212b0be28afb4628922cb0bb698f
- run: bazel build --jobs=4 //...
```

The action unpacks Rattle into `.cache/upstream`, and fails if the sha256 differs. In `MODULE.bazel`, point to it:

```starlark
bazel_dep(name = "rattle")
local_path_override(
    module_name = "rattle",
    path = ".cache/upstream/rattle",
)
```

[A complete workflow](examples/workflow.yml) also frees disk space and runs the tests.

## On your computer

Download the archive from the [release](https://github.com/BackendCat/rattle-prebuilt/releases), then:

```sh
sha256sum rattle-3237c1496-linux-x86_64.tar.zst
mkdir -p .cache/upstream
tar --zstd -xf rattle-3237c1496-linux-x86_64.tar.zst -C .cache/upstream
```

The compiler is `.cache/upstream/rattle/build/rattle`. Its sha256 is `f33002fbf311d44a0c1d4df229dbcbed5bdb06e401a992fb12f615fdc35747e0`.

## What is inside

The compiler, and all files of the commit, unchanged. Its folder `skills` has instructions for AI agents that write Rattle. The download is 123 MB, and unpacked it takes 956 MB on disk. `scripts/pack.sh` makes the same archive from a checkout and a compiler that you built.

## Limits

- x86-64 Linux with AVX2, and this one commit of Rattle.
- The first build of a project also checks Rattle's own library. Expect 9 to 20 minutes, up to 14 GB of memory and 7 GB of disk. These are estimates for a free GitHub runner, where it has not been tried yet.
- Bazel downloads a Rust toolchain and some crates during that build.
- The same sha256 as others shows that this file was not changed. It does not show that the compiler has no bugs.

## License

The scripts are under [Apache-2.0](LICENSE). So are Rattle, AnTT and the x86 model, copyright 2026 Anthropic PBC: see [NOTICE](NOTICE).
