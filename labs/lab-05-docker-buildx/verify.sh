#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "$0")"

BUILDER_NAME="arm64-guide-builder"
IMAGE_BASE="beyond-x86-lab05"

echo "======================================================="
echo "   Verifying Lab 05: Docker Buildx Multi-Arch Pipeline  "
echo "======================================================="

if ! docker buildx inspect "$BUILDER_NAME" >/dev/null 2>&1; then
    echo "[+] Creating BuildKit builder: $BUILDER_NAME"
    docker buildx create --name "$BUILDER_NAME" --driver docker-container --use
else
    echo "[+] Using existing BuildKit builder: $BUILDER_NAME"
    docker buildx use "$BUILDER_NAME"
fi

docker buildx inspect --bootstrap >/dev/null

echo "[+] Building and loading linux/amd64 image..."
docker buildx build \
    --builder "$BUILDER_NAME" \
    --platform linux/amd64 \
    -t "${IMAGE_BASE}:amd64" \
    --load \
    .

echo "[+] Building and loading linux/arm64 image..."
docker buildx build \
    --builder "$BUILDER_NAME" \
    --platform linux/arm64 \
    -t "${IMAGE_BASE}:arm64" \
    --load \
    .

echo "[+] Running verification container on linux/amd64..."
docker run --rm --platform linux/amd64 "${IMAGE_BASE}:amd64"

echo "[+] Running verification container on linux/arm64..."
docker run --rm --platform linux/arm64 "${IMAGE_BASE}:arm64"

echo "[✔] Lab 05 verification completed successfully!"