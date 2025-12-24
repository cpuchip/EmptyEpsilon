#!/usr/bin/env bash

set -euo pipefail

SRC_DIR="${SRC_DIR:-/src}"
OUT_DIR="${OUT_DIR:-/out}"
BUILD_DIR="${BUILD_DIR:-/work/_build_win32}"
SERIOUS_PROTON_DIR="${SERIOUS_PROTON_DIR:-/work/SeriousProton}"

if [ ! -d "${SRC_DIR}" ]; then
  echo "SRC_DIR does not exist: ${SRC_DIR}" >&2
  exit 2
fi

mkdir -p "${OUT_DIR}"

# Determine SeriousProton branch: prefer current git branch name if it exists upstream.
detect_branch() {
  local repo_dir="$1"

  if git -C "${repo_dir}" rev-parse --is-inside-work-tree >/dev/null 2>&1; then
    local branch
    branch="$(git -C "${repo_dir}" rev-parse --abbrev-ref HEAD 2>/dev/null || true)"
    if [ -n "${branch}" ] && [ "${branch}" != "HEAD" ]; then
      echo "${branch}"
      return 0
    fi
  fi

  echo "master"
}

SERIOUS_PROTON_BRANCH="${SERIOUS_PROTON_BRANCH:-$(detect_branch "${SRC_DIR}")}"
SERIOUS_PROTON_BRANCH="$(basename "${SERIOUS_PROTON_BRANCH}")"

# If the branch doesn't exist in SeriousProton, fall back to master.
if ! git ls-remote --exit-code --heads https://github.com/daid/SeriousProton "${SERIOUS_PROTON_BRANCH}" >/dev/null 2>&1; then
  echo "SeriousProton branch [${SERIOUS_PROTON_BRANCH}] not found; falling back to [master]."
  SERIOUS_PROTON_BRANCH="master"
fi

echo "Using SeriousProton branch: ${SERIOUS_PROTON_BRANCH}"

echo "Cloning SeriousProton into ${SERIOUS_PROTON_DIR} ..."
rm -rf "${SERIOUS_PROTON_DIR}"
git clone --depth=1 -b "${SERIOUS_PROTON_BRANCH}" https://github.com/daid/SeriousProton.git "${SERIOUS_PROTON_DIR}"

echo "Configuring build in ${BUILD_DIR} ..."
rm -rf "${BUILD_DIR}"
mkdir -p "${BUILD_DIR}"

cmake "${SRC_DIR}" \
  -S "${SRC_DIR}" \
  -B "${BUILD_DIR}" \
  -G Ninja \
  -DCMAKE_MAKE_PROGRAM=ninja \
  -DCMAKE_TOOLCHAIN_FILE="${SRC_DIR}/cmake/mingw.toolchain" \
  -DSERIOUS_PROTON_DIR="${SERIOUS_PROTON_DIR}" \
  -DWARNING_IS_ERROR=0

cmake --build "${BUILD_DIR}" --target package

# Extract version from cache for release-like artifact naming.
get_version() {
  local build_dir="$1"

  # Prefer CPack config: it's always generated for packaging and contains the version actually used.
  if [ -f "${build_dir}/CPackConfig.cmake" ]; then
    local cpack_version
    cpack_version="$(grep -E '^set\(CPACK_PACKAGE_VERSION ' "${build_dir}/CPackConfig.cmake" | head -n 1 | sed -E 's/^set\(CPACK_PACKAGE_VERSION "?([^\"]+)"?\).*/\1/')"
    if [ -n "${cpack_version}" ]; then
      echo "${cpack_version}"
      return 0
    fi
  fi

  # Fallback: project version in cache (may not exist if not cached).
  if [ -f "${build_dir}/CMakeCache.txt" ]; then
    local cache_version
    cache_version="$(grep -E '^EmptyEpsilon_VERSION:[A-Z]+=' "${build_dir}/CMakeCache.txt" | head -n 1 | sed -E 's/^EmptyEpsilon_VERSION:[A-Z]+=//')"
    if [ -n "${cache_version}" ]; then
      echo "${cache_version}"
      return 0
    fi
  fi

  return 1
}

VERSION="$(get_version "${BUILD_DIR}" || true)"
if [ -z "${VERSION}" ]; then
  VERSION="unknown"
fi

echo "Copying artifacts to ${OUT_DIR} ..."
shopt -s nullglob
zips=("${BUILD_DIR}"/*.zip)
if [ ${#zips[@]} -eq 0 ]; then
  echo "No packaging artifacts found in ${BUILD_DIR}." >&2
  echo "Listing build directory:" >&2
  ls -la "${BUILD_DIR}" >&2 || true
  exit 3
fi

zip="${zips[0]}"
OUT_NAME="Win32_EmptyEpsilon_EE-${VERSION}.zip"
cp -v "${zip}" "${OUT_DIR}/${OUT_NAME}"

echo "Done. Artifacts:" 
ls -la "${OUT_DIR}"
