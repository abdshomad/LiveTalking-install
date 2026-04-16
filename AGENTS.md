# Agent notes — LiveTalking-install

This repository is a **thin install wrapper** around the **`LiveTalking` git submodule**. Wrapper shell scripts, Python venv (`.venv-livetalking`), and runtime dirs (`log/`, `run/`) live in the **parent repo root** only.

## Do not modify the submodule

- Treat `LiveTalking/` as **read-only upstream code**.
- Do **not** edit files inside `LiveTalking/` for wrapper fixes, logging, or CI. Change only root-level files (scripts, `README.md`, `AGENTS.md`, `.gitignore`, etc.).
- If something must change inside LiveTalking, that belongs in the **upstream** repository; document the gap here instead of patching the submodule in place.

## What belongs in this repo

- Shell entrypoints: `install.sh`, `start.sh`, `stop.sh`, `restart.sh`, `log.sh` (wrappers) and `livetalking-*.sh` (implementation).
- Shared paths: `livetalking-common.sh` (sourced by other scripts).
- `.gitignore` ignores `log/` and `run/` (runtime artifacts).

## Submodule and clone

- Submodule path: `LiveTalking` (see `.gitmodules`).
- After clone: `git submodule update --init --recursive` so `LiveTalking/app.py` exists.

## Scripts (run from repo root)

| Script | Purpose |
|--------|---------|
| `./install.sh` | Create/use `.venv-livetalking`, `pip install -r LiveTalking/requirements.txt`, log to `log/install-*.log`. |
| `./start.sh` | `nohup` `app.py` from `LiveTalking/` cwd; PID in `run/livetalking.pid`; server log under `log/livetalking-*.log`. |
| `./stop.sh` | Stop process from pid file; remove stale pid if already dead. |
| `./restart.sh` | `stop` then `start`. |
| `./log.sh` | `tail -F` on active log (or pass a file path). |

Environment variables (common):

- `LIVETALKING_ARGS` — override CLI for `app.py` (default: `--transport webrtc --model wav2lip --avatar_id wav2lip256_avatar1`).
- `LIVETALKING_PYTHON` — interpreter hint for venv creation / override when not using venv python.
- `LIVETALKING_USE_VENV=0` — install/start without `.venv-livetalking`.
- `LIVETALKING_RECREATE_VENV=1` — next install removes and recreates the venv.
- `LIVETALKING_START_VERIFY_SEC` — seconds to wait after start before declaring success (default 15).

## Python / venv behavior

- Install prefers `python3.10`, then `3.11`, `3.12`, then `python3`, and tries `python -m venv` until one succeeds (handles missing `python3.x-venv` on Debian/Ubuntu).
- **Do not** commit `.venv-livetalking/` unless the project explicitly asks for it (normally gitignored if added later).

## Upstream documentation

- Detailed usage, models, ports, and FAQs: **`LiveTalking/README-EN.md`** (and Chinese `LiveTalking/README.md`) inside the submodule — read those paths when answering user questions about the app itself.

## When changing scripts

- Keep `set -euo pipefail` and existing naming (`livetalking-*`, `LIVETALKING_*` env vars).
- After edits, run `bash -n` on the touched scripts and smoke-test `./stop.sh` and `./start.sh` if feasible (model files may be missing; expect clean failure + no stale pid).
