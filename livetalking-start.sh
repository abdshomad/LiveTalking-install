#!/usr/bin/env bash
# Start LiveTalking app.py in the background; stdout/stderr go to a timestamped log under log/.
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=livetalking-common.sh
source "${SCRIPT_DIR}/livetalking-common.sh"

livetalking_require_submodule
mkdir -p "${LIVETALKING_LOG_DIR}" "${LIVETALKING_RUN_DIR}"

if [[ -f "${LIVETALKING_PID_FILE}" ]]; then
  if livetalking_is_running; then
    echo "LiveTalking already running (pid $(tr -d ' \n\r\t' <"${LIVETALKING_PID_FILE}"))."
    echo "log: $(cat "${LIVETALKING_LOGPATH_FILE}" 2>/dev/null || true)"
    exit 1
  fi
  echo "Removing stale pid file (process no longer running)."
  rm -f "${LIVETALKING_PID_FILE}"
fi

PY="$(livetalking_resolve_python)"
TS="$(livetalking_ts)"
LOG_FILE="${LIVETALKING_LOG_DIR}/livetalking-${TS}.log"
DEFAULT_ARGS=(--transport webrtc --model wav2lip --avatar_id wav2lip256_avatar1)
if [[ -n "${LIVETALKING_ARGS:-}" ]]; then
  # shellcheck disable=SC2206
  ARGS=(${LIVETALKING_ARGS})
else
  ARGS=("${DEFAULT_ARGS[@]}")
fi

if ! livetalking_preflight_runtime_assets "${ARGS[@]}"; then
  exit 1
fi

(
  cd "${LIVETALKING_DIR}"
  export PYTHONUNBUFFERED=1
  nohup "${PY}" app.py "${ARGS[@]}" >>"${LOG_FILE}" 2>&1 &
  echo $! >"${LIVETALKING_PID_FILE}"
  echo "${LOG_FILE}" >"${LIVETALKING_LOGPATH_FILE}"
)

PID="$(tr -d ' \n\r\t' <"${LIVETALKING_PID_FILE}")"
echo "Started LiveTalking pid ${PID}"
echo "log: ${LOG_FILE}"
ln -sfn "${LOG_FILE}" "${LIVETALKING_LOG_DIR}/livetalking-latest.log"

# Default 15s: imports and first model IO often finish after the first couple of seconds.
VERIFY_SEC="${LIVETALKING_START_VERIFY_SEC:-15}"
sleep "${VERIFY_SEC}"
if ! kill -0 "${PID}" 2>/dev/null; then
  echo "warning: process ${PID} exited within ${VERIFY_SEC}s; see ${LOG_FILE}" >&2
  rm -f "${LIVETALKING_PID_FILE}"
  exit 1
fi
