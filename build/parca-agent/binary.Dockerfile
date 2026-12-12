# Builds the patched parca-agent binary the way upstream's goreleaser release does: the BPF probes, then the dynamically linked GPU build.
ARG BUILDER_IMAGE=docker.io/goreleaser/goreleaser-cross:v1.27.3@sha256:1820cee53c4c06cfb43c2203caca73f9497042f5b6061c8916a251228a321975

FROM --platform=${BUILDPLATFORM} ${BUILDER_IMAGE} AS build
RUN apt-get update \
    && apt-get install -y --no-install-recommends libbpf-dev linux-libc-dev \
    && rm -rf /var/lib/apt/lists/*
WORKDIR /src
# Copies the whole tree first: go.mod may replace ebpf-profiler with the patched copy in ebpf-profiler/.
COPY . .
RUN go mod download
RUN make probes-bpf
ARG TARGETARCH
ARG VERSION=dev
ARG COMMIT=
ARG COMMIT_DATE=
# Matches the linux-amd64-gpu and linux-arm64-gpu builds in upstream's
# .goreleaser.yml, which package the ghcr.io/parca-dev/parca-agent image.
RUN set -eu; \
    case "${TARGETARCH}" in \
      amd64) cc=x86_64-linux-gnu; tags=osusergo,netgo,gpumetrics,debugtracer ;; \
      arm64) cc=aarch64-linux-gnu; tags=osusergo,netgo,gpumetrics ;; \
      *) echo "unsupported architecture ${TARGETARCH}" >&2; exit 1 ;; \
    esac; \
    CGO_ENABLED=1 GOOS=linux GOARCH="${TARGETARCH}" CC="${cc}-gcc" CXX="${cc}-g++" \
      go build -mod=readonly -trimpath -tags "${tags}" \
      -ldflags "-X main.version=${VERSION} -X main.commit=${COMMIT} -X main.date=${COMMIT_DATE} -X main.goArch=${TARGETARCH} -extldflags=-Wl,-z,lazy" \
      -o /out/parca-agent .

FROM scratch AS binary
COPY --from=build /out/parca-agent /parca-agent
