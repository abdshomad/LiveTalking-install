# Shared paths for LiveTalking wrapper scripts (parent repo only; do not modify submodule).
# shellcheck shell=bash
# shellcheck disable=SC2034

LIVETALKING_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
LIVETALKING_DIR="${LIVETALKING_ROOT}/LiveTalking"
LIVETALKING_RUN_DIR="${LIVETALKING_ROOT}/run"
LIVETALKING_LOG_DIR="${LIVETALKING_ROOT}/log"
LIVETALKING_PID_FILE="${LIVETALKING_RUN_DIR}/livetalking.pid"
LIVETALKING_LOGPATH_FILE="${LIVETALKING_RUN_DIR}/livetalking.logpath"
LIVETALKING_VENV="${LIVETALKING_ROOT}/.venv-livetalking"

livetalking_ts() {
  date +%Y%m%d-%H%M%S
}

livetalking_require_submodule() {
  if [[ ! -d "${LIVETALKING_DIR}" ]]; then
    echo "error: LiveTalking directory missing at ${LIVETALKING_DIR}" >&2
    echo "hint: git submodule update --init --recursive" >&2
    return 1
  fi
  if [[ ! -f "${LIVETALKING_DIR}/app.py" ]]; then
    echo "error: ${LIVETALKING_DIR}/app.py not found (submodule not checked out?)" >&2
    return 1
  fi
}

livetalking_resolve_python() {
  if [[ -n "${LIVETALKING_PYTHON:-}" ]]; then
    printf '%s' "${LIVETALKING_PYTHON}"
    return 0
  fi
  if [[ "${LIVETALKING_USE_VENV:-1}" == "1" && -x "${LIVETALKING_VENV}/bin/python" ]]; then
    printf '%s' "${LIVETALKING_VENV}/bin/python"
    return 0
  fi
  command -v python3
}

livetalking_is_running() {
  local pid
  if [[ ! -f "${LIVETALKING_PID_FILE}" ]]; then
    return 1
  fi
  pid="$(tr -d ' \n\r\t' <"${LIVETALKING_PID_FILE}")"
  if [[ -z "${pid}" ]]; then
    return 1
  fi
  if kill -0 "${pid}" 2>/dev/null; then
    return 0
  fi
  return 1
}
