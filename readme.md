# Parca Patches

[![CI](https://github.com/simonepri/parca-patches/actions/workflows/ci.yaml/badge.svg)](https://github.com/simonepri/parca-patches/actions/workflows/ci.yaml)
[![Release Please](https://github.com/simonepri/parca-patches/actions/workflows/release-please.yaml/badge.svg)](https://github.com/simonepri/parca-patches/actions/workflows/release-please.yaml)
[![License](https://img.shields.io/badge/License-Apache_2.0-blue.svg)](license)
<!-- renovate: datasource=github-releases depName=parca-dev/parca -->
[![Tested on Parca](https://img.shields.io/badge/tested%20on%20parca-v0.30.0-blue)](https://github.com/parca-dev/parca/releases/tag/v0.30.0)
[![Tested on parcagpu](https://img.shields.io/badge/tested%20on%20parcagpu-main%2043988b7-blue)](https://github.com/parca-dev/parcagpu/commit/43988b7ad0ea93b5dc6e4117af805e707febef3f)
[![Tested on parca-agent](https://img.shields.io/badge/tested%20on%20parca--agent-main%2084bca8b-blue)](https://github.com/parca-dev/parca-agent/commit/84bca8b8abf339f0c0dc8a89754be3c5d71f35ec)

[Parca](https://github.com/parca-dev/parca) server, [parca-agent](https://github.com/parca-dev/parca-agent), and [parcagpu](https://github.com/parca-dev/parcagpu) images with upstream fixes applied as patches, for running Parca with its ClickHouse storage backend and profiling GPUs with parca-agent and parcagpu before those fixes ship upstream.

Every patch is the diff of an open upstream pull request, unchanged and credited to its author. A patch is deleted as soon as upstream ships it (a Parca or parca-agent release), and the repository is archived once no patches remain.

## Patch Catalog

### Parca

Patches marked pending fix problems whose upstream issues and pull requests are not open yet; they will be replaced by the upstream pull requests once those exist.

| Patch | Upstream | Fixes |
| --- | --- | --- |
| [`0001`](patches/parca/0001-fix-append-clickhouse-column-number-for-each-line-to-stop-flamegraph-crashes.patch) | [parca-dev/parca#6420](https://github.com/parca-dev/parca/pull/6420) | Flamegraph queries crash on the ClickHouse backend with `arrow/array: index out of range` ([#6409](https://github.com/parca-dev/parca/issues/6409)) |
| [`0002`](patches/parca/0002-fix-make-hasprofiledata-an-existence-probe-to-stop-full-table-scans.patch) | [parca-dev/parca#6402](https://github.com/parca-dev/parca/pull/6402) | `HasProfileData` scans the whole ClickHouse table instead of stopping at the first row |
| [`0003`](patches/parca/0003-fix-store-merge-profile-timestamps-in-milliseconds-to-stop-pprof-time-overflow.patch) | [parca-dev/parca#6508](https://github.com/parca-dev/parca/pull/6508) | Merged pprof downloads carry a wrong time because a nanosecond timestamp overflows |
| [`0004`](patches/parca/0004-fix-skip-the-column-when-decoding-clickhouse-lines-to-stop-dropping-interpreted-function-names.patch) | [parca-dev/parca#6510](https://github.com/parca-dev/parca/pull/6510) | The ClickHouse backend stores interpreted frames, such as Python frames, without function names, so flame graphs show them as `0x0` |
| [`0005`](patches/parca/0005-fix-take-the-write-lock-in-lru-cache-get-to-stop-debuginfod-cache-panics.patch) | [parca-dev/parca#6537](https://github.com/parca-dev/parca/pull/6537) | The server panics with `interface conversion: interface {} is nil, not lru.entry[...]` in the debuginfod exists cache, because the `pkg/cache` LRU wrappers move entries to the front of their list under a read lock, so concurrent lookups corrupt it |
| [`0006`](patches/parca/0006-fix-apply-match-selectors-in-clickhouse-labels-and-values-to-stop-ignoring-label-filters.patch) | pending | The ClickHouse backend ignores the `match` selectors of label name and label value requests, so a request filtered to one series returns the labels or values of every series |
| [`0007`](patches/parca/0007-fix-update-clickhouse-go-to-stop-cancelled-requests-leaking-connection-pool-slots.patch) | pending | clickhouse-go v2.43.0 keeps a connection pool slot whenever a request's context is cancelled while it acquires a connection ([ClickHouse/clickhouse-go#1759](https://github.com/ClickHouse/clickhouse-go/pull/1759)), so once ingest requests past their deadline have leaked all 10 slots, every insert and query fails with `clickhouse: acquire conn timeout` until the server restarts; v2.44.0 gives the slot back |
| [`0008`](patches/parca/0008-fix-check-for-cancelled-requests-before-clickhouse-inserts-to-stop-converting-abandoned-uploads.patch) | pending | Uploads keep being converted and inserted after their callers give up, because nothing between decoding an upload and inserting it checks the request context; a CPU-bound server spends its time on abandoned uploads and takes a ClickHouse connection for each |
| [`0009`](patches/parca/0009-fix-raise-the-rest-gateway-receive-limit-to-stop-large-query-responses-failing.patch) | pending | REST queries whose response exceeds 4 MiB fail with `grpc: received message larger than max`, because the REST gateway reads the gRPC server with gRPC's default receive limit while the server sends up to 64 MiB |
| [`0010`](patches/parca/0010-feat-add-a-flag-to-open-the-ui-without-a-default-query-to-stop-fleet-wide-first-loads.patch) | [parca-dev/parca#6509](https://github.com/parca-dev/parca/pull/6509) | Opening the UI without a query runs a default query over every series; `--ui-disable-auto-query` opens it empty instead |
| [`0011`](patches/parca/0011-feat-add-a-flag-to-skip-clickhouse-schema-creation-to-stop-local-tables-shadowing-a-cluster-table.patch) | pending | At startup the ClickHouse backend creates a local `MergeTree` table on whichever server it reaches if that server lacks the table, which shadows a `Distributed` table managed on a cluster and splits inserts and query results between servers; `--clickhouse-skip-schema-creation` leaves the schema to its manager |
| [`0012`](patches/parca/0012-feat-add-clickhouse-pool-and-insert-limit-flags-to-stop-uploads-starving-queries.patch) | pending | The ClickHouse backend always uses the driver's 10 connections and 30 second wait, shared by inserts and queries; `--clickhouse-max-open-conns`, `--clickhouse-dial-timeout`, and `--clickhouse-max-concurrent-inserts` set the pool size, the wait, and a cap on inserts that leaves connections for queries |

### parcagpu

Patches in `patches/parcagpu/proton` apply inside the `proton` submodule, after the ones in `patches/parcagpu`, which may move the submodule to another commit.

Patches marked pending fix problems whose upstream issues and pull requests are not open yet; they will be replaced by the upstream pull requests once those exist.

| Patch | Upstream | Fixes |
| --- | --- | --- |
| `proton/0001` | [parca-dev/proton#1](https://github.com/parca-dev/proton/pull/1) (merged) | Proton looks each CUPTI and driver function up with `dlsym` at its first call, often inside a CUDA callback; `resolveDispatch()` looks them all up at once. No longer a patch: `0001` moves the `proton` submodule to the merge commit `320156e` |
| [`0001`](patches/parcagpu/0001-fix-take-no-loader-lock-in-callbacks-to-stop-dlopen-deadlocks.patch) | [parca-dev/parcagpu#83](https://github.com/parca-dev/parcagpu/pull/83) | A process deadlocks when one thread is inside `dlopen` of a library whose constructor loads CUDA modules while a CUPTI or driver callback takes the dynamic loader lock |
| [`0002`](patches/parcagpu/0002-fix-skip-cupti-cleanup-in-a-forked-child-to-stop-exit-hangs.patch) | [parca-dev/parcagpu#84](https://github.com/parca-dev/parcagpu/pull/84) | A child forked after CUDA is initialized hangs forever in `exit()`, because cleanup waits for a CUPTI worker thread the child does not have |
| [`0003`](patches/parcagpu/0003-fix-expire-unseen-graph-entries-by-time-to-stop-dropping-graph-kernels.patch) | [parca-dev/parcagpu#85](https://github.com/parca-dev/parcagpu/pull/85) | Most kernels of sampled CUDA graph launches never emit `kernel_executed`, because their graph entries expire after 100 activity buffers, which a busy process fills in under a second |
| [`0004`](patches/parcagpu/0004-fix-catch-exceptions-in-completebuffer-to-stop-process-aborts.patch) | [parca-dev/parcagpu#88](https://github.com/parca-dev/parcagpu/pull/88) | An exception while processing an activity buffer, such as `bad_alloc`, unwinds into CUPTI and terminates the process |
| [`0005`](patches/parcagpu/0005-fix-rate-limit-error-lines-on-stderr-to-stop-blocking-cuda-calls.patch) | [parca-dev/parcagpu#88](https://github.com/parca-dev/parcagpu/pull/88) | An error raised on every CUDA call prints a stderr line per call, which blocks the application inside the call when stderr is a full pipe |
| [`0006`](patches/parcagpu/0006-fix-set-up-pc-sampling-on-the-first-grant-to-stop-slowing-every-launch.patch) | [issue parca-dev/parcagpu#76](https://github.com/parca-dev/parcagpu/issues/76) | Under agent control every process loads `libnvperf_host` (about 100 MB) and passes every driver call through the PC sampling gate, about 1.3 us per launch, even if the agent never grants it a device |
| [`0007`](patches/parcagpu/0007-fix-record-kernel-activity-in-windows-to-stop-slowing-every-launch.patch) | pending | CUPTI kernel activity costs about 3 us per kernel launch and stays on for the life of the process; it now records 10 ms windows every 100 ms (`PARCAGPU_KERNEL_ACTIVITY_GAP_MS=0` or the agent feature `PARCAGPU_FEATURE_ALL_KERNELS` keeps every launch) |
| [`0008`](patches/parcagpu/0008-fix-expire-correlation-filter-entries-by-time-to-stop-filter-growth-during-capture.patch) | [parca-dev/parcagpu#86](https://github.com/parca-dev/parcagpu/pull/86) | Launches made while a stream is captured never get a kernel record, so their correlation filter entries pile up without bound in a process that keeps capturing graphs |
| [`0009`](patches/parcagpu/0009-fix-re-emit-a-still-loaded-cubin-copy-to-stop-pointing-at-freed-memory.patch) | [parca-dev/parcagpu#87](https://github.com/parca-dev/parcagpu/pull/87) | With PC sampling on, a cubin loaded twice whose first module unloads is re-emitted from freed memory on every metadata refresh |
| [`0010`](patches/parcagpu/0010-fix-bound-the-idle-wait-and-skip-nccl-kernels-to-stop-pc-sampling-hangs.patch) | [issue parca-dev/parcagpu#75](https://github.com/parca-dev/parcagpu/issues/75) | With PC sampling on, NCCL ranks hang: a sampled NCCL launch waits for its kernel to finish, and opening a window waits for the GPU to go idle with no timeout |
| [`0011`](patches/parcagpu/0011-fix-wait-for-idle-with-a-bound-before-disabling-pc-sampling-to-stop-nccl-hangs-on-agent-changes.patch) | [issue parca-dev/parcagpu#75](https://github.com/parca-dev/parcagpu/issues/75) | With PC sampling on, applying an agent configuration that stops it disables PC sampling with no timeout and can wait forever behind an NCCL kernel whose peer rank is waiting for this one |
| [`0012`](patches/parcagpu/0012-fix-set-up-pc-sampling-at-the-first-launch-to-stop-context-creation-deadlocks.patch) | [issue parca-dev/parcagpu#74](https://github.com/parca-dev/parcagpu/issues/74) | With PC sampling on, setting a new context up in the context-created callback makes CUPTI `dlopen` `libnvperf_host` while the driver holds its context lock, which deadlocks against a thread in `dlopen` that creates a context |
| [`0013`](patches/parcagpu/0013-fix-apply-agent-changes-on-the-release-thread-to-stop-pc-sampling-lock-cycles.patch) | [issue parca-dev/parcagpu#74](https://github.com/parca-dev/parcagpu/issues/74) | With PC sampling on, a thread waits inside a CUPTI call while holding a lock that CUDA callbacks take, so agent changes now apply only on the release thread and no lock is held across CUPTI calls |
| [`0014`](patches/parcagpu/0014-fix-set-the-nvtx-injection-path-only-where-setenv-is-thread-safe-to-stop-environment-reader-crashes.patch) | [issue parca-dev/parcagpu#81](https://github.com/parca-dev/parcagpu/issues/81) | On glibc before 2.41, setting `NVTX_INJECTION64_PATH` inside `cuInit` frees the environment array under threads reading it, which then crash ([parca-dev/parcagpu#81](https://github.com/parca-dev/parcagpu/issues/81)); it is now set only on glibc 2.41 and later, so older systems record NVTX ranges only if the launcher sets it |
| [`0015`](patches/parcagpu/0015-fix-wait-for-running-callbacks-before-exit-cleanup-to-stop-exit-crashes.patch) | [parca-dev/parcagpu#89](https://github.com/parca-dev/parcagpu/pull/89) | Exit cleanup returns while other threads are still inside parcagpu callbacks, and the static destructors that run next free the state those use ([parca-dev/parcagpu#82](https://github.com/parca-dev/parcagpu/issues/82)) |
| [`0016`](patches/parcagpu/0016-fix-disable-pc-sampling-and-run-cleanup-first-at-exit-to-stop-exit-crashes-and-hangs.patch) | pending | With PC sampling on, a process that exits while other threads launch kernels crashes in `libnvperf_host`, whose exit handlers ran before parcagpu's cleanup, or hangs in cleanup's flush while CUPTI still handles launches in `libnvperf_host`; cleanup now runs first, after any PC sampling setup in progress, and disables PC sampling before the flush |
| [`0017`](patches/parcagpu/0017-fix-drop-stale-cuda-graph-kernel-records-to-stop-inflating-graph-kernel-time.patch) | pending | With kernel activity in windows (`0007`), CUPTI reports the kernels of a CUDA graph launch made in a window as ending at the last launch of that graph made between windows, so `kernel_executed` and `kernel_stats` showed CUDA graph workloads using up to hundreds of times their real GPU time; records of a graph launch with such a stale end are now dropped, and kernel and graph launches are scaled apart; the launch after a sampled graph launch is recorded so the sample keeps its records, once per sample and never sampled itself, so these recordings can't keep kernel activity on |

### parca-agent

The image builds a pinned upstream `main` commit, because upstream publishes images only for releases and the fixes we need (such as [parca-dev/parca-agent#3294](https://github.com/parca-dev/parca-agent/pull/3294)) are merged but not yet released. Once a release includes them, deployments can switch to upstream's image.

Patches in `patches/parca-agent/ebpf-profiler` apply to a copy of the [parca-dev/opentelemetry-ebpf-profiler](https://github.com/parca-dev/opentelemetry-ebpf-profiler) module that parca-agent's `go.mod` pins, and `go.mod` then builds that copy.

Patches marked pending fix problems whose upstream issues and pull requests are not open yet; they will be replaced by the upstream pull requests once those exist.

| Patch | Upstream | Fixes |
| --- | --- | --- |
| [`ebpf-profiler/0001`](patches/parca-agent/ebpf-profiler/0001-fix-release-executables-of-a-failed-maps-read-to-stop-filling-the-unwind-maps.patch) | pending | A process reaped while the agent reads its `/proc/PID/maps` keeps a reference on every executable read so far, so those executables never unload and the stack delta maps fill up; every executable loaded afterwards fails with `key too big for map` and gets no interpreter or USDT probes, such as parcagpu's ([parca-dev/parca-agent#3290](https://github.com/parca-dev/parca-agent/issues/3290)) |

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
