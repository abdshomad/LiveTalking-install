#!/usr/bin/env bash
# Install Python dependencies for LiveTalking into a venv in the parent repo (submodule is never modified).
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=livetalking-common.sh
source "${SCRIPT_DIR}/livetalking-common.sh"

livetalking_require_submodule
mkdir -p "${LIVETALKING_LOG_DIR}" "${LIVETALKING_RUN_DIR}"

TS="$(livetalking_ts)"
LOG_FILE="${LIVETALKING_LOG_DIR}/install-${TS}.log"

exec > >(tee -a "${LOG_FILE}") 2>&1

echo "[$(date -Is)] log file: ${LOG_FILE}"
echo "[$(date -Is)] LiveTalking root: ${LIVETALKING_ROOT}"
echo "[$(date -Is)] submodule path: ${LIVETALKING_DIR}"

if [[ ! -f "${LIVETALKING_DIR}/requirements.txt" ]]; then
  echo "error: requirements.txt missing in submodule tree" >&2
  exit 1
fi

pick_venv_python() {
  if [[ -n "${LIVETALKING_PYTHON:-}" ]]; then
    command -v "${LIVETALKING_PYTHON}"
    return 0
  fi
  local p
  for p in python3.10 python3.11 python3.12; do
    if command -v "${p}" >/dev/null 2>&1; then
      command -v "${p}"
      return 0
    fi
  done
  command -v python3
}

try_create_venv() {
  local py_exe="$1"
  echo "[$(date -Is)] trying: ${py_exe} ($("${py_exe}" --version 2>&1))"
  rm -rf "${LIVETALKING_VENV}"
  if ! "${py_exe}" -c 'import sys; sys.exit(0 if sys.version_info[:2] >= (3, 10) else 1)'; then
    echo "[$(date -Is)] skip ${py_exe}: need Python >= 3.10"
    return 1
  fi
  if "${py_exe}" -m venv "${LIVETALKING_VENV}"; then
    return 0
  fi
  return 1
}

if [[ "${LIVETALKING_USE_VENV:-1}" != "1" ]]; then
  PY="$(pick_venv_python)"
  echo "[$(date -Is)] venv disabled; using ${PY}"
  if ! "${PY}" -c 'import sys; sys.exit(0 if sys.version_info[:2] >= (3, 10) else 1)'; then
    echo "error: need Python >= 3.10 (got $("${PY}" --version))" >&2
    exit 1
  fi
  "${PY}" -m pip install -U pip setuptools wheel
  "${PY}" -m pip install -r "${LIVETALKING_DIR}/requirements.txt"
  echo "[$(date -Is)] install finished"
  exit 0
fi

if [[ "${LIVETALKING_RECREATE_VENV:-0}" == "1" && -d "${LIVETALKING_VENV}" ]]; then
  echo "[$(date -Is)] removing existing venv (LIVETALKING_RECREATE_VENV=1)"
  rm -rf "${LIVETALKING_VENV}"
fi

if [[ -x "${LIVETALKING_VENV}/bin/python" && "${LIVETALKING_RECREATE_VENV:-0}" != "1" ]]; then
  echo "[$(date -Is)] reusing existing venv at ${LIVETALKING_VENV}"
  if ! "${LIVETALKING_VENV}/bin/python" -c 'import sys; sys.exit(0 if sys.version_info[:2] < (3, 13) else 1)'; then
    echo "[$(date -Is)] warning: this venv uses Python 3.13+; prefer 3.10–3.12 or set LIVETALKING_RECREATE_VENV=1." >&2
  fi
  # shellcheck disable=SC1090
  source "${LIVETALKING_VENV}/bin/activate"
  python -m pip install -U pip setuptools wheel
  python -m pip install -r "${LIVETALKING_DIR}/requirements.txt"
  echo "[$(date -Is)] install finished"
  exit 0
fi

CREATED=0
if [[ -n "${LIVETALKING_PYTHON:-}" ]]; then
  VENV_PY="$(command -v "${LIVETALKING_PYTHON}")"
  if try_create_venv "${VENV_PY}"; then
    CREATED=1
  fi
else
  for name in python3.10 python3.11 python3.12 python3; do
    command -v "${name}" >/dev/null 2>&1 || continue
    VENV_PY="$(command -v "${name}")"
    if try_create_venv "${VENV_PY}"; then
      CREATED=1
      break
    fi
  done
fi

if [[ "${CREATED}" != "1" ]]; then
  echo "error: could not create a venv under ${LIVETALKING_VENV}." >&2
  echo "hint: install python3.x-venv (Debian/Ubuntu) or set LIVETALKING_PYTHON to an interpreter with venv support." >&2
  exit 1
fi

if ! "${LIVETALKING_VENV}/bin/python" -c 'import sys; sys.exit(0 if sys.version_info[:2] < (3, 13) else 1)'; then
  echo "[$(date -Is)] warning: Python 3.13+ often breaks this stack; prefer 3.10–3.12 (set LIVETALKING_PYTHON)." >&2
fi

echo "[$(date -Is)] venv ready at ${LIVETALKING_VENV}"
# shellcheck disable=SC1090
source "${LIVETALKING_VENV}/bin/activate"
python -m pip install -U pip setuptools wheel
python -m pip install -r "${LIVETALKING_DIR}/requirements.txt"
echo "[$(date -Is)] install finished"
