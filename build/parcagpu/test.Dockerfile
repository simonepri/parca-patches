# Runs the parcagpu unit and mock tests that need no GPU or root, with the same CUDA headers and build toolchain images as upstream's Dockerfile.
ARG CUDA_HEADERS=ghcr.io/parca-dev/cuda-headers:12
ARG BUILDER=ghcr.io/parca-dev/parcagpu-builder:24.04

FROM ${CUDA_HEADERS} AS cuda-headers

FROM ${BUILDER}
COPY --from=cuda-headers /usr/local/cuda /usr/local/cuda
WORKDIR /src
COPY . .
# The gate and kernel-activity tests run setarch, whose personality call the build sandbox's seccomp profile denies; upstream CI runs them on the host.
RUN make PARCAGPU_VERSION=test CTEST_ARGS='-E "^(gate|kernel-activity)$$"' test
