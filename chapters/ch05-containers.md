# Chapter 5: Multi-Architecture Container Engineering: OCI Manifests, `docker buildx`, and BuildKit

Containers package an application and its user-space dependencies, but a container image is not architecture-agnostic on its own. A compiled binary or native extension inside a layer still targets a specific instruction set such as `linux/amd64` or `linux/arm64`.

To ship software seamlessly across x86_64 servers, AWS Graviton or Ampere instances, and Apple Silicon workstations under a single image tag, you need **OCI image indexes (multi-arch manifests)**, **BuildKit**, and **`docker buildx`**.

---

## 5.1 How Multi-Architecture Container Images Work

A single-architecture container image consists of an image manifest pointing to a configuration JSON object and one or more filesystem layer tarballs built for one target platform.

A **multi-architecture image** uses an **OCI Image Index** (historically called a *Docker manifest list*). Instead of pointing directly to one architecture's layers, the index maps platform tuples (`os`, `architecture`, and optional `variant`) to separate platform-specific manifests:

```
my-org/service:1.4.0  (OCI Image Index / Manifest List)
 ├── linux/amd64   ──▶ Manifest (amd64) ──▶ Config + Layers (x86_64)
 ├── linux/arm64   ──▶ Manifest (arm64/v8) ──▶ Config + Layers (aarch64)
 └── linux/arm/v7  ──▶ Manifest (arm/v7) ──▶ Config + Layers (ARMv7)

```

When a container runtime pulls `my-org/service:1.4.0`, it fetches the index first, inspects the host's platform, and downloads only the matching platform manifest and layers.

### Why Native Builds Beat Emulated Builds in CI/CD

* **Emulation (`QEMU`)** works well for local testing and occasional builds, but translating instructions for CPU-heavy compiles (`gcc`, `rustc`, `cargo`, `npm install` with native add-ons) adds significant overhead and can stress memory limits.
* **Native builders** (ARM64 runners for `linux/arm64` and x86_64 runners for `linux/amd64`) compile at full hardware speed and can publish a combined multi-arch index using `docker buildx imagetools create` or a shared builder instance.

---

## 5.2 Setting Up `docker buildx` and BuildKit Builders

`docker buildx` is the CLI plugin for managing **BuildKit** builder instances. Unlike the legacy builder, BuildKit executes build graphs concurrently, prunes unused stages, and supports exporting multi-platform artifacts directly to a container registry.

### Inspecting and Creating a Multi-Platform Builder

Ensure `binfmt_misc` is already registered on Linux hosts if you plan to emulate foreign platforms locally, then create and bootstrap a `docker-container` driver instance:

```bash
# Create a dedicated BuildKit builder backed by a container
docker buildx create --name multiarch-builder --driver docker-container --use

# Start the builder and inspect supported platforms
docker buildx inspect --bootstrap

```

Under `Platforms:`, you should see `linux/amd64`, `linux/arm64` (and `linux/arm/v7`, `linux/s390x`, `linux/riscv64`, etc., depending on registered `binfmt` handlers).

---

## 5.3 Writing Architecture-Aware Dockerfiles

Keep `Dockerfile` definitions clean by letting BuildKit inject platform build arguments automatically:

* `TARGETPLATFORM` — e.g., `linux/amd64` or `linux/arm64`
* `TARGETOS` — e.g., `linux`
* `TARGETARCH` — e.g., `amd64` or `arm64`
* `TARGETVARIANT` — e.g., `v8` or `v7` (when applicable)
* `BUILDPLATFORM` / `BUILDARCH` — the platform of the node running the build step

### Multi-Stage Example (Go + Alpine)

```dockerfile
# syntax=docker/dockerfile:1

FROM --platform=$BUILDPLATFORM golang:1.23-alpine AS builder
ARG TARGETOS
ARG TARGETARCH

WORKDIR /src
COPY go.mod go.sum ./
RUN go mod download

COPY . .
RUN CGO_ENABLED=0 GOOS=$TARGETOS GOARCH=$TARGETARCH go build -trimpath -o /out/app ./cmd/server

FROM alpine:3.20
RUN apk add --no-cache ca-certificates
COPY --from=builder /out/app /usr/local/bin/app
USER nobody
ENTRYPOINT ["/usr/local/bin/app"]

```

Notice how `FROM --platform=$BUILDPLATFORM` keeps the Go compiler running natively on the build host while `GOOS=$TARGETOS GOARCH=$TARGETARCH` cross-compiles the binary for the target runtime stage.

---

## 5.4 Building, Caching, and Pushing Multi-Arch Images

### Building and Pushing to a Registry

Multi-platform builds that produce an OCI index normally push directly to a registry (`--push`) because the local Docker daemon image store historically favored single-platform images (though newer Docker Desktop / containerd image store setups can load single or selected platforms locally with `--load`):

```bash
docker buildx build \
  --platform linux/amd64,linux/arm64 \
  -t ghcr.io/your-org/multiarch-demo:latest \
  --push \
  .

```

### BuildKit Cache Mounts and Registry Caches

Slow CI builds usually come from re-downloading packages or recompiling dependencies from scratch. Use `--mount=type=cache` inside `RUN` steps and remote cache flags (`--cache-from` / `--cache-to`) so each architecture maintains its own dependency cache:

```dockerfile
RUN --mount=type=cache,target=/root/.cache/go-build,id=gobuild-${TARGETARCH} \
    --mount=type=cache,target=/go/pkg/mod,id=gomod-${TARGETARCH} \
    CGO_ENABLED=0 GOOS=$TARGETOS GOARCH=$TARGETARCH go build -o /out/app ./cmd/server

```

Using `${TARGETARCH}` in cache IDs prevents `amd64` and `arm64` build artifacts from clobbering one another.

---

## 5.5 Inspecting Manifests and Verifying Runtime Behavior

Before promoting an image to staging or production, verify both the registry manifest index and runtime execution on each target architecture:

```bash
# Inspect the OCI image index and per-platform digests
docker buildx imagetools inspect ghcr.io/your-org/multiarch-demo:latest

# Verify runtime execution on linux/arm64
docker run --rm --platform linux/arm64 ghcr.io/your-org/multiarch-demo:latest --version

# Verify runtime execution on linux/amd64
docker run --rm --platform linux/amd64 ghcr.io/your-org/multiarch-demo:latest --version

