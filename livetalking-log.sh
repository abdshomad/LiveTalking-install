#!/usr/bin/env bash
# Follow the active LiveTalking server log (or a given file).
# Usage: livetalking-log.sh [n]
#        livetalking-log.sh /path/to.log [n]
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=livetalking-common.sh
source "${SCRIPT_DIR}/livetalking-common.sh"

N_LINES=50
LOG_FILE=""

if [[ $# -ge 1 && "${1}" =~ ^[0-9]+$ ]]; then
  N_LINES="${1}"
  shift
fi

if [[ $# -ge 1 ]]; then
  LOG_FILE="${1}"
  if [[ $# -ge 2 && "${2}" =~ ^[0-9]+$ ]]; then
    N_LINES="${2}"
  fi
fi

if [[ -z "${LOG_FILE}" ]]; then
  if [[ -f "${LIVETALKING_LOGPATH_FILE}" ]]; then
    LOG_FILE="$(tr -d '\n\r' <"${LIVETALKING_LOGPATH_FILE}")"
  elif [[ -e "${LIVETALKING_LOG_DIR}/livetalking-latest.log" ]]; then
    LOG_FILE="${LIVETALKING_LOG_DIR}/livetalking-latest.log"
  else
    echo "No log path recorded. Start the server first, or pass a log file path." >&2
    exit 1
  fi
fi

if [[ ! -e "${LOG_FILE}" ]]; then
  echo "Log file not found: ${LOG_FILE}" >&2
  exit 1
fi

echo "Tailing ${LOG_FILE} (last ${N_LINES} lines, then follow; Ctrl+C to exit)"
exec tail -n "${N_LINES}" -F "${LOG_FILE}"
