#!/usr/bin/env bash
# Create/update the uv-managed venv and sync dependencies from uv.lock (submodule is never modified).
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=livetalking-common.sh
source "${SCRIPT_DIR}/livetalking-common.sh"

livetalking_require_uv
livetalking_require_submodule

if [[ ! -f "${LIVETALKING_DIR}/requirements.txt" ]]; then
  echo "error: LiveTalking/requirements.txt missing (submodule not initialized?)" >&2
  exit 1
fi

if [[ ! -f "${LIVETALKING_ROOT}/pyproject.toml" ]]; then
  echo "error: pyproject.toml missing at ${LIVETALKING_ROOT}/pyproject.toml" >&2
  exit 1
fi
if [[ ! -f "${LIVETALKING_ROOT}/uv.lock" ]]; then
  echo "error: uv.lock missing at ${LIVETALKING_ROOT}/uv.lock" >&2
  exit 1
fi

mkdir -p "${LIVETALKING_LOG_DIR}" "${LIVETALKING_RUN_DIR}"

TS="$(livetalking_ts)"
LOG_FILE="${LIVETALKING_LOG_DIR}/install-${TS}.log"

exec > >(tee -a "${LOG_FILE}") 2>&1

echo "[$(date -Is)] log file: ${LOG_FILE}"
echo "[$(date -Is)] repo root: ${LIVETALKING_ROOT}"
echo "[$(date -Is)] submodule path: ${LIVETALKING_DIR}"
echo "[$(date -Is)] uv venv target: ${LIVETALKING_VENV}"

cd "${LIVETALKING_ROOT}"

pick_uv_python_spec() {
  if [[ -n "${LIVETALKING_PYTHON:-}" ]]; then
    printf '%s' "${LIVETALKING_PYTHON}"
    return 0
  fi
  if [[ -n "${UV_PYTHON:-}" ]]; then
    printf '%s' "${UV_PYTHON}"
    return 0
  fi
  local v
  for v in 3.10 3.11 3.12 3.13; do
    if uv python find "${v}" >/dev/null 2>&1; then
      printf '%s' "${v}"
      return 0
    fi
    if command -v "python${v}" >/dev/null 2>&1; then
      printf '%s' "${v}"
      return 0
    fi
  done
  printf '%s' "3.10"
}

PY_SPEC="$(pick_uv_python_spec)"
echo "[$(date -Is)] using Python spec for venv: ${PY_SPEC}"

if [[ "${LIVETALKING_RECREATE_VENV:-0}" == "1" && -d "${LIVETALKING_VENV}" ]]; then
  echo "[$(date -Is)] removing existing venv (LIVETALKING_RECREATE_VENV=1)"
  rm -rf "${LIVETALKING_VENV}"
fi

if [[ ! -x "${LIVETALKING_VENV}/bin/python" ]]; then
  echo "[$(date -Is)] creating venv with: uv venv -p ${PY_SPEC} ${LIVETALKING_VENV}"
  if ! uv venv -p "${PY_SPEC}" "${LIVETALKING_VENV}"; then
    echo "error: uv venv failed for -p ${PY_SPEC}" >&2
    exit 1
  fi
else
  echo "[$(date -Is)] reusing existing venv at ${LIVETALKING_VENV}"
fi

SYNC_FLAGS=()
if [[ "${LIVETALKING_UV_LOCKED:-0}" == "1" ]]; then
  SYNC_FLAGS+=(--frozen)
fi

if ((${#SYNC_FLAGS[@]} > 0)); then
  echo "[$(date -Is)] running: uv sync ${SYNC_FLAGS[*]}"
else
  echo "[$(date -Is)] running: uv sync"
fi
uv sync "${SYNC_FLAGS[@]}"

echo "[$(date -Is)] install finished"
