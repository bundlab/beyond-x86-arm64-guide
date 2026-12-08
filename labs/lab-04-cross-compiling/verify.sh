#!/usr/bin/env bash
set -euo pipefail

echo "======================================================="
echo "   Verifying Lab 04: Cross-Compilation Pipelines       "
echo "======================================================="

cd "$(dirname "$0")"

# Clean previous builds
make clean

ARCH=$(uname -m)

if command -v aarch64-linux-gnu-gcc >/dev/null 2>&1; then
    echo "[+] Found native cross-compiler: aarch64-linux-gnu-gcc"
    make all
    echo "[+] Executing native binary:"
    ./app_native
    if [ -f app_cross ]; then
        echo "[+] Executing cross-compiled ARM64 binary via qemu-aarch64:"
        qemu-aarch64 ./app_cross
    fi
else
    echo "[+] Cross-compiler not found on host. Running verification via Docker container..."
    
    # Determine correct Docker platform flag based on host architecture
    DOCKER_PLATFORM="linux/amd64"
    if [ "$ARCH" = "aarch64" ] || [ "$ARCH" = "arm64" ]; then
        DOCKER_PLATFORM="linux/arm64"
    fi

    docker run --rm --platform "$DOCKER_PLATFORM" -v "$(pwd)":/work -w /work gcc:13-bookworm bash -c "
        apt-get update && apt-get install -y gcc-aarch64-linux-gnu libc6-arm64-cross qemu-user
        aarch64-linux-gnu-gcc main.c -o app_cross_docker
        echo '[+] Binary file inspection:'
        file app_cross_docker
        echo '[+] Executing cross-compiled binary via QEMU with ARM64 sysroot:'
        QEMU_LD_PREFIX=/usr/aarch64-linux-gnu qemu-aarch64 ./app_cross_docker
    "
fi

echo "[✔] Lab 04 verification completed successfully!"