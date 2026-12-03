# Parca Patches

[![CI](https://github.com/simonepri/parca-patches/actions/workflows/ci.yaml/badge.svg)](https://github.com/simonepri/parca-patches/actions/workflows/ci.yaml)
[![Release Please](https://github.com/simonepri/parca-patches/actions/workflows/release-please.yaml/badge.svg)](https://github.com/simonepri/parca-patches/actions/workflows/release-please.yaml)
[![License](https://img.shields.io/badge/License-Apache_2.0-blue.svg)](license)
<!-- renovate: datasource=github-releases depName=parca-dev/parca -->
[![Tested on Parca](https://img.shields.io/badge/tested%20on%20parca-v0.30.0-blue)](https://github.com/parca-dev/parca/releases/tag/v0.30.0)
[![Tested on parcagpu](https://img.shields.io/badge/tested%20on%20parcagpu-main%20e3072ab-blue)](https://github.com/parca-dev/parcagpu/commit/e3072ab07a9da3e2201665d6f8eb9c352e46b1ec)
[![Tested on parca-agent](https://img.shields.io/badge/tested%20on%20parca--agent-main%2084bca8b-blue)](https://github.com/parca-dev/parca-agent/commit/84bca8b8abf339f0c0dc8a89754be3c5d71f35ec)

[Parca](https://github.com/parca-dev/parca) server, [parca-agent](https://github.com/parca-dev/parca-agent), and [parcagpu](https://github.com/parca-dev/parcagpu) images with upstream fixes applied as patches, for running Parca with its ClickHouse storage backend and profiling GPUs with parca-agent and parcagpu before those fixes ship upstream.

Every patch is the diff of an open upstream pull request, unchanged and credited to its author. A patch is deleted as soon as upstream ships it (a Parca or parca-agent release), and the repository is archived once no patches remain.

## Patch Catalog

### Parca

| Patch | Upstream | Fixes |
| --- | --- | --- |
| [`0001`](patches/parca/0001-fix-append-clickhouse-column-number-for-each-line-to-stop-flamegraph-crashes.patch) | [parca-dev/parca#6420](https://github.com/parca-dev/parca/pull/6420) | Flamegraph queries crash on the ClickHouse backend with `arrow/array: index out of range` ([#6409](https://github.com/parca-dev/parca/issues/6409)) |
| [`0002`](patches/parca/0002-fix-make-hasprofiledata-an-existence-probe-to-stop-full-table-scans.patch) | [parca-dev/parca#6402](https://github.com/parca-dev/parca/pull/6402) | `HasProfileData` scans the whole ClickHouse table instead of stopping at the first row |
| [`0003`](patches/parca/0003-fix-store-merge-profile-timestamps-in-milliseconds-to-stop-pprof-time-overflow.patch) | [parca-dev/parca#6508](https://github.com/parca-dev/parca/pull/6508) | Merged pprof downloads carry a wrong time because a nanosecond timestamp overflows |
| [`0004`](patches/parca/0004-fix-skip-the-column-when-decoding-clickhouse-lines-to-stop-dropping-interpreted-function-names.patch) | [parca-dev/parca#6510](https://github.com/parca-dev/parca/pull/6510) | The ClickHouse backend stores interpreted frames, such as Python frames, without function names, so flame graphs show them as `0x0` |
| [`0005`](patches/parca/0005-feat-add-a-flag-to-open-the-ui-without-a-default-query-to-stop-fleet-wide-first-loads.patch) | [parca-dev/parca#6509](https://github.com/parca-dev/parca/pull/6509) | Opening the UI without a query runs a default query over every series; `--ui-disable-auto-query` opens it empty instead |

### parcagpu

No patches: the image builds a pinned upstream `main` commit, which includes [parca-dev/parcagpu#66](https://github.com/parca-dev/parcagpu/pull/66), so CUPTI keeps its activity flush period while kernel activity is on and CUDA graph launches stop slowing down the longer a process runs. Upstream publishes images for `main` commits too, so deployments can switch to upstream's image; this one stays so the next patch can ship without waiting on upstream.

### parca-agent

No patches: the image builds a pinned upstream `main` commit, because upstream publishes images only for releases and the fixes we need (such as [parca-dev/parca-agent#3294](https://github.com/parca-dev/parca-agent/pull/3294)) are merged but not yet released. Once a release includes them, deployments can switch to upstream's image.

## Images


Releases publish `ghcr.io/simonepri/parca:<upstream>-p<patch version>` for `linux/amd64` and `linux/arm64`, for example `ghcr.io/simonepri/parca:v0.30.0-p0.1.0`. The image runs `/parca` as user `nobody`, with the same layout as the upstream `ghcr.io/parca-dev/parca` image, so it replaces it without other changes. Pin it by digest.

Releases publish `ghcr.io/simonepri/parcagpu:<upstream commit>-p<patch version>` for `linux/amd64` and `linux/arm64`, where the upstream commit is the first 7 characters of the pinned parcagpu commit, for example `ghcr.io/simonepri/parcagpu:41d37f9-p0.2.0`. It is built from the `runtime` stage of upstream's own Dockerfile, so it has the same layout as `ghcr.io/parca-dev/parcagpu`: a busybox image with `/usr/lib/libparcagpucupti.so` and the bundled CUPTI it falls back to, `/usr/lib/libcupti.so.12`, `/usr/lib/libcupti.so.13`, `/usr/lib/libnvperf_host.so.12`, and `/usr/lib/libnvperf_host.so.13`. Pin it by digest.

Releases publish `ghcr.io/simonepri/parca-agent:<upstream commit>-p<patch version>` for `linux/amd64` and `linux/arm64`, where the upstream commit is the first 7 characters of the pinned `parca-dev/parca-agent` `main` commit, for example `ghcr.io/simonepri/parca-agent:84bca8b-p0.2.0`. It is built like the upstream `ghcr.io/parca-dev/parca-agent` image: the same goreleaser-cross toolchain compiles the BPF probes and the dynamically linked GPU metrics build of `/parca-agent`, which upstream's own Dockerfile then packages on the same base image, so it replaces it without other changes. Pin it by digest.

## Development

[mise](https://github.com/jdx/mise) installs the pinned tools and runs every task:

```sh
mise run patch   # clone the pinned upstreams into third_party/parca, third_party/parcagpu, and third_party/parca-agent and apply the patches
mise run test    # run the unit tests the patches touch or add (the parcagpu tests need Docker)
mise run build   # build the images for the local platform (needs Docker)
```

Each task also runs for one upstream, such as `mise run build:parca-agent`. To change a patch, delete `third_party/<upstream>`, run `mise run patch`, edit the code, and regenerate the patch with `git format-patch` from a commit on top of the pinned upstream.

Renovate proposes new Parca releases and new parca-agent and parcagpu `main` commits by updating `PARCA_UPSTREAM`, `PARCA_AGENT_UPSTREAM`, and `PARCAGPU_UPSTREAM` in `mise.toml`.

## Releases

[release-please](https://github.com/googleapis/release-please) opens a release pull request when commits change `patches/parca`, `patches/parcagpu`, or `patches/parca-agent`. Merging it tags `parca-v<version>`, `parcagpu-v<version>`, or `parca-agent-v<version>` and updates `PARCA_PATCH_VERSION`, `PARCAGPU_PATCH_VERSION`, or `PARCA_AGENT_PATCH_VERSION` in `mise.toml`. Every push to `main` publishes each image whose tag is not in GHCR yet, so a new upstream pin publishes its image without a release, and an existing tag is never overwritten.
