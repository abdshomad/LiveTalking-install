#!/usr/bin/env bash
# Stop the background LiveTalking process recorded in run/livetalking.pid.
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=livetalking-common.sh
source "${SCRIPT_DIR}/livetalking-common.sh"

mkdir -p "${LIVETALKING_RUN_DIR}"

if [[ ! -f "${LIVETALKING_PID_FILE}" ]]; then
  echo "No pid file at ${LIVETALKING_PID_FILE}; nothing to stop."
  exit 0
fi

PID="$(tr -d ' \n\r\t' <"${LIVETALKING_PID_FILE}")"
if [[ -z "${PID}" ]]; then
  echo "Pid file empty; removing ${LIVETALKING_PID_FILE}"
  rm -f "${LIVETALKING_PID_FILE}"
  exit 0
fi

if ! kill -0 "${PID}" 2>/dev/null; then
  echo "Process ${PID} not running; cleaning pid file."
  rm -f "${LIVETALKING_PID_FILE}"
  exit 0
fi

echo "Stopping LiveTalking pid ${PID}..."
kill "${PID}" || true
for _ in $(seq 1 40); do
  if ! kill -0 "${PID}" 2>/dev/null; then
    break
  fi
  sleep 0.25
done

if kill -0 "${PID}" 2>/dev/null; then
  echo "Sending SIGKILL to ${PID}"
  kill -9 "${PID}" || true
fi

rm -f "${LIVETALKING_PID_FILE}"
echo "Stopped."
