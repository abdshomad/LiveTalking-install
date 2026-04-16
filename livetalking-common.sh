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

# Install project dependencies into this venv (not uv's default .venv).
export UV_PROJECT_ENVIRONMENT="${LIVETALKING_VENV}"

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

livetalking_require_uv() {
  if ! command -v uv >/dev/null 2>&1; then
    echo "error: uv is not installed or not on PATH (https://docs.astral.sh/uv/getting-started/installation/)" >&2
    return 1
  fi
}

livetalking_resolve_python() {
  if [[ -n "${LIVETALKING_PYTHON:-}" ]]; then
    printf '%s' "${LIVETALKING_PYTHON}"
    return 0
  fi
  if [[ "${LIVETALKING_USE_VENV:-1}" != "1" ]]; then
    command -v python3
    return 0
  fi
  if [[ -x "${LIVETALKING_VENV}/bin/python" ]]; then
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

# Parse argv-style arrays (e.g. app.py CLI) without running Python.
livetalking_arg_value_after() {
  local flag="$1"
  shift
  local -a argv=("$@")
  local i
  for ((i = 0; i < ${#argv[@]}; i++)); do
    if [[ "${argv[i]}" == "${flag}" && $((i + 1)) -lt ${#argv[@]} ]]; then
      printf '%s' "${argv[$((i + 1))]}"
      return 0
    fi
  done
  return 1
}

livetalking_arg_equals_form() {
  local prefix="$1" # e.g. --model=
  shift
  local -a argv=("$@")
  local a
  for a in "${argv[@]}"; do
    if [[ "${a}" == "${prefix}"* ]]; then
      printf '%s' "${a#"${prefix}"}"
      return 0
    fi
  done
  return 1
}

livetalking_detect_model_from_argv() {
  local -a argv=("$@")
  local v
  if v="$(livetalking_arg_value_after --model "${argv[@]}")"; then
    printf '%s' "${v}"
    return 0
  fi
  if v="$(livetalking_arg_equals_form --model= "${argv[@]}")"; then
    printf '%s' "${v}"
    return 0
  fi
  printf '%s' "wav2lip"
}

livetalking_detect_avatar_id_from_argv() {
  local -a argv=("$@")
  local v
  if v="$(livetalking_arg_value_after --avatar_id "${argv[@]}")"; then
    printf '%s' "${v}"
    return 0
  fi
  if v="$(livetalking_arg_equals_form --avatar_id= "${argv[@]}")"; then
    printf '%s' "${v}"
    return 0
  fi
  printf '%s' "wav2lip256_avatar1"
}

livetalking_preflight_runtime_assets() {
  if [[ "${LIVETALKING_SKIP_ASSET_CHECK:-0}" == "1" ]]; then
    return 0
  fi
  local model avatar_id
  model="$(livetalking_detect_model_from_argv "$@")"
  avatar_id="$(livetalking_detect_avatar_id_from_argv "$@")"

  if [[ "${model}" == "wav2lip" ]]; then
    if [[ ! -f "${LIVETALKING_DIR}/models/wav2lip.pth" ]]; then
      echo "error: missing wav2lip weights: ${LIVETALKING_DIR}/models/wav2lip.pth" >&2
      echo "Fix: copy wav2lip256.pth into LiveTalking/models/ and rename to wav2lip.pth (see LiveTalking/README-EN.md → Quick Start → Download Models)." >&2
      return 1
    fi
    if [[ ! -d "${LIVETALKING_DIR}/data/avatars/${avatar_id}" ]]; then
      echo "error: missing wav2lip avatar data: ${LIVETALKING_DIR}/data/avatars/${avatar_id}/" >&2
      echo "Fix: extract wav2lip256_avatar1.tar.gz (or your avatar archive) into LiveTalking/data/avatars/ (see LiveTalking/README-EN.md → Quick Start)." >&2
      return 1
    fi
  fi
  return 0
}
