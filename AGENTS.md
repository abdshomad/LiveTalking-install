# Agent notes — LiveTalking-install

This repository is a **thin install wrapper** around the **`LiveTalking` git submodule**. Wrapper shell scripts, **uv** project files (`pyproject.toml`, `uv.lock`), the uv-managed venv **`.venv-livetalking`**, and runtime dirs (`log/`, `run/`) are maintained at the **repo root** only.

## Do not modify the submodule

- Treat `LiveTalking/` as **read-only upstream code**.
- Do **not** edit files inside `LiveTalking/` for wrapper fixes, logging, or CI. Change only root-level files (scripts, `README.md`, `AGENTS.md`, `.gitignore`, `pyproject.toml`, `uv.lock`, etc.).
- If something must change inside LiveTalking, that belongs in the **upstream** repository; document the gap here instead of patching the submodule in place.

## Dependency management (uv)

- **Installer**: `./install.sh` → `livetalking-install.sh` requires **`uv`** on `PATH`, a root **`pyproject.toml`**, and **`uv.lock`**. It runs **`uv venv -p <spec> .venv-livetalking`** (when the venv is missing) and **`uv sync`** (optionally **`--frozen`** if `LIVETALKING_UV_LOCKED=1`).
- **Environment variable**: scripts export **`UV_PROJECT_ENVIRONMENT`** to **`.venv-livetalking`** so `uv sync` targets that directory instead of the default `.venv`.
- **When upstream `LiveTalking/requirements.txt` changes**: from the repo root run **`uv add -r LiveTalking/requirements.txt`**, then commit the updated **`pyproject.toml`** and **`uv.lock`**. Do not hand-edit the submodule’s requirements file.
- **Bootstrapping** (only if recreating the wrapper from scratch): **`uv init --bare --no-package --no-readme`**, then **`uv add -r LiveTalking/requirements.txt`**, set **`requires-python`** appropriately (e.g. `>=3.10`), and commit.

## What belongs in this repo

- Shell entrypoints: `install.sh`, `start.sh`, `stop.sh`, `restart.sh`, `log.sh` (wrappers) and `livetalking-*.sh` (implementation).
- Shared paths: `livetalking-common.sh` (sourced by other scripts; exports `UV_PROJECT_ENVIRONMENT`).
- `.gitignore` ignores `log/`, `run/`, `.venv/`, and `.venv-livetalking/`.

## Submodule and clone

- Submodule path: `LiveTalking` (see `.gitmodules`).
- After clone: `git submodule update --init --recursive` so `LiveTalking/app.py` exists.

## Scripts (run from repo root)

| Script | Purpose |
|--------|---------|
| `./install.sh` | Requires `uv`. Ensures **`.venv-livetalking`** exists (`uv venv`), then **`uv sync`** from **`uv.lock`**; logs to `log/install-*.log`. |
| `./start.sh` | `nohup` **`app.py`** from `LiveTalking/` using **`.venv-livetalking/bin/python`** (or `python3` if `LIVETALKING_USE_VENV=0`); PID in `run/livetalking.pid`. Runs **`livetalking_preflight_runtime_assets`** for default **wav2lip** (requires **`LiveTalking/models/wav2lip.pth`** and avatar under **`LiveTalking/data/avatars/<id>/`**); set **`LIVETALKING_SKIP_ASSET_CHECK=1`** to bypass. |
| `./stop.sh` | Stop process from pid file; remove stale pid if already dead. |
| `./restart.sh` | `stop` then `start`. |
| `./log.sh` | `tail -F` on active log (or pass a file path). |

Environment variables (common):

- `LIVETALKING_ARGS` — override CLI for `app.py` (default: `--transport webrtc --model wav2lip --avatar_id wav2lip256_avatar1`).
- `LIVETALKING_PYTHON` / `UV_PYTHON` — Python spec for **`uv venv -p`** during install (e.g. `3.10` or path to an interpreter).
- `LIVETALKING_USE_VENV=0` — **`start.sh`** only: use `python3` on `PATH` instead of the venv interpreter.
- `LIVETALKING_RECREATE_VENV=1` — next **`install.sh`** removes and recreates `.venv-livetalking`.
- `LIVETALKING_UV_LOCKED=1` — **`install.sh`** runs **`uv sync --frozen`**.
- `LIVETALKING_START_VERIFY_SEC` — seconds to wait after start before declaring success (default 15).
- `LIVETALKING_SKIP_ASSET_CHECK=1` — skip wav2lip **`models/wav2lip.pth`** and **`data/avatars/<id>/`** preflight in **`start.sh`**.

## Upstream documentation

- Detailed usage, models, ports, and FAQs: **`LiveTalking/README-EN.md`** (and Chinese `LiveTalking/README.md`) inside the submodule — read those paths when answering user questions about the app itself.

## When changing scripts

- Keep `set -euo pipefail` and existing naming (`livetalking-*`, `LIVETALKING_*` env vars).
- After edits, run `bash -n` on the touched scripts and smoke-test `./install.sh`, `./stop.sh`, and `./start.sh` if feasible (model files may be missing; expect clean failure + no stale pid after the verify window).
