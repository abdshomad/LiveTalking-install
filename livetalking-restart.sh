#!/usr/bin/env bash
# Stop then start LiveTalking (same env as livetalking-start.sh).
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

"${SCRIPT_DIR}/livetalking-stop.sh"
exec "${SCRIPT_DIR}/livetalking-start.sh"
