#!/usr/bin/env sh
set -eu

echo "=========================================="
echo "   LAB 05: Docker Buildx Multi-Arch Check"
echo "=========================================="
echo "Kernel Machine : $(uname -m)"
echo "OS Kernel      : $(uname -s) $(uname -r)"
echo "Target Arg     : ${TARGET_PLATFORM:-unspecified}"
