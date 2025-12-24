#!/usr/bin/env bash

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "${SCRIPT_DIR}/.." && pwd)"
OUT_DIR="${1:-${REPO_ROOT}/_out_win32}"

mkdir -p "${OUT_DIR}"

# Clean confusing leftovers from prior runs.
rm -f "${OUT_DIR}/EmptyEpsilon.exe" || true
rm -f "${OUT_DIR}/EmptyEpsilon.zip" || true
rm -f "${OUT_DIR}/Win32_EmptyEpsilon_EE-"*.zip || true

IMAGE="emptyepsilon-win-cross:local"

docker build -f "${REPO_ROOT}/docker/Dockerfile.win-cross" -t "${IMAGE}" "${REPO_ROOT}"
docker run --rm \
  -v "${REPO_ROOT}:/src" \
  -v "${OUT_DIR}:/out" \
  "${IMAGE}"

echo "Artifacts are in: ${OUT_DIR}"
