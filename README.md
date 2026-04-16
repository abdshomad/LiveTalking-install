# LiveTalking-install

Wrapper repository for running [**LiveTalking**](https://github.com/lipku/LiveTalking) as a **git submodule** at `LiveTalking/`, without forking or patching upstream inside this tree.

Python dependencies are managed with [**uv**](https://docs.astral.sh/uv/) at the repo root: **`pyproject.toml`** + **`uv.lock`**. The install script creates **`.venv-livetalking`** via `uv venv` and installs packages with **`uv sync`**.

## Prerequisites

- Git with submodule support  
- [**uv**](https://docs.astral.sh/uv/getting-started/installation/) on your `PATH`  
- A Python **3.10+** interpreter (3.10–3.12 recommended for upstream parity; the install script picks `3.10` → `3.13` via `uv python find` / `python3.x` when choosing `uv venv -p …`)  
- For full runtime behavior, follow upstream: CUDA/PyTorch where needed, models under `LiveTalking/models/` and avatars under `LiveTalking/data/avatars/` — see **`LiveTalking/README-EN.md`**.

## Clone

```bash
git clone <this-repo-url>
cd LiveTalking-install
git submodule update --init --recursive
```

## What you must do manually

These steps are **outside** the wrapper shell scripts: you (or your OS admin) perform them once per machine or when upstream assets change.

1. **Host tools** — Install **Git**, [**uv**](https://docs.astral.sh/uv/getting-started/installation/), and a supported **Python** (see [Prerequisites](#prerequisites)). On Debian/Ubuntu you may need **`python3-venv`** if you rely on system interpreters with `uv venv`.

2. **Submodule** — After clone, ensure **`LiveTalking/`** is populated (`git submodule update --init --recursive`). If the clone used **`--recursive`**, you can skip this when it already ran.

3. **GPU / CUDA (optional but typical)** — Install NVIDIA drivers and a CUDA stack compatible with **PyTorch** for your setup. LiveTalking’s upstream docs describe tested versions; see **`LiveTalking/README-EN.md`** (Installation).

4. **Weights and avatars (required for default wav2lip)** — Download archives from the links in **`LiveTalking/README-EN.md`** (Quick Start → Download Models: Quark / Google Drive). Then **by hand**:
   - Create **`LiveTalking/models/`** if it does not exist.
   - Copy **`wav2lip256.pth`** into that folder and **rename** it to **`wav2lip.pth`**.
   - Extract **`wav2lip256_avatar1.tar.gz`** (or your chosen avatar) under **`LiveTalking/data/avatars/`** so you have a directory **`LiveTalking/data/avatars/<avatar_id>/`** matching the **`--avatar_id`** you pass to **`./start.sh`** (default **`wav2lip256_avatar1`**).

5. **Other models** — If you use **`musetalk`**, **`ultralight`**, or **ernerf** instead of wav2lip, download and place the files those modes expect; see **`LiveTalking/README-EN.md`** and upstream FAQs.

6. **Network / Hugging Face** — If downloads or runtime need Hugging Face and your region blocks it, set the mirror **before** running the app, e.g. `export HF_ENDPOINT=https://hf-mirror.com` (see upstream README).

7. **Firewall / ports** — Open the TCP/UDP ports LiveTalking needs (e.g. **TCP 8010** and WebRTC UDP range described in **`LiveTalking/README-EN.md`**). The wrapper does not configure the firewall.

8. **Then run the scripts** — **`./install.sh`** (Python deps) and **`./start.sh`** (server). Use **`./stop.sh`** / **`./restart.sh`** / **`./log.sh`** for lifecycle and logs.

**Maintainers only:** when **`LiveTalking/requirements.txt`** changes, run **`uv add -r LiveTalking/requirements.txt`** at the repo root, review **`pyproject.toml`** / **`uv.lock`**, and commit (see **Maintaining dependencies** below).

## Install (uv venv + uv sync)

Creates **`.venv-livetalking`**, then runs **`uv sync`** against the committed **`uv.lock`**. Logs to **`log/install-<timestamp>.log`**.

**`uv` is required for `./install.sh` only** (and for dependency maintenance commands below). **`./start.sh`** runs **`LiveTalking/app.py`** with **`.venv-livetalking/bin/python`** and does not shell out to `uv`.

```bash
./install.sh
```

Useful options:

- `LIVETALKING_RECREATE_VENV=1 ./install.sh` — delete `.venv-livetalking` and recreate the environment (use when switching Python versions or fixing a broken venv).  
- `LIVETALKING_PYTHON=3.11 ./install.sh` — pass a **`uv venv -p`** spec (e.g. `3.11` or a path to a `python` binary). Same as setting **`UV_PYTHON`**.  
- `LIVETALKING_UV_LOCKED=1 ./install.sh` — run **`uv sync --frozen`** (fail if `uv.lock` is out of date).  
- `LIVETALKING_USE_VENV=0` on **`./start.sh`** only — run `app.py` with **`python3`** on `PATH` instead of the project venv (you must install dependencies yourself).

## Maintaining dependencies (uv init / add / sync)

Initial project metadata was created with **`uv init`**, dependencies were bulk-imported from the submodule with **`uv add -r LiveTalking/requirements.txt`**, and the lockfile is updated with **`uv lock`** / **`uv sync`** as needed.

When **`LiveTalking/requirements.txt`** changes upstream, refresh this repo’s lock without editing the submodule:

```bash
uv add -r LiveTalking/requirements.txt
# review pyproject.toml + uv.lock, then commit
```

For a brand-new checkout of this wrapper (without `pyproject.toml`), run **`uv init --bare --no-package --no-readme`**, then **`uv add -r LiveTalking/requirements.txt`**, and commit the generated files (only needed if you are bootstrapping a fork).

## Run (background + logs)

```bash
./start.sh    # uses .venv-livetalking/bin/python; writes run/livetalking.pid, log/livetalking-<timestamp>.log, log/livetalking-latest.log
./log.sh      # tail -F the active server log (optional: ./log.sh 100  or  ./log.sh /path/to.log 50)
./stop.sh
./restart.sh
```

Override default `app.py` arguments:

```bash
export LIVETALKING_ARGS="--transport webrtc --model wav2lip --avatar_id your_avatar_id"
./start.sh
```

- **`LIVETALKING_SKIP_ASSET_CHECK=1`** — skip the wav2lip model/avatar path checks in **`./start.sh`** (not recommended unless you know your layout is valid).

After start, the script waits **`LIVETALKING_START_VERIFY_SEC`** seconds (default **15**) and exits with an error if the process already died (e.g. missing checkpoint). Increase the value if startup legitimately takes longer.

### Wav2Lip assets (common `FileNotFoundError`)

If the log shows **`./models/wav2lip.pth`** missing, **`./start.sh`** now stops **before** launching the server and prints the same fix in the terminal:

1. Download weights per **`LiveTalking/README-EN.md`** (Quick Start → Download Models).  
2. Put **`wav2lip256.pth`** in **`LiveTalking/models/`** and rename it to **`wav2lip.pth`**.  
3. Extract **`wav2lip256_avatar1.tar.gz`** (or your avatar pack) under **`LiveTalking/data/avatars/`** so **`LiveTalking/data/avatars/<your --avatar_id>/`** exists.

To skip these checks (e.g. custom layout), set **`LIVETALKING_SKIP_ASSET_CHECK=1 ./start.sh`** (you will still get runtime errors if files are missing).

## Layout

| Path | Role |
|------|------|
| `LiveTalking/` | Submodule (upstream app; do not commit local edits here) |
| `pyproject.toml`, `uv.lock` | uv project metadata and lockfile (commit both) |
| `.venv-livetalking/` | uv-managed virtual environment (ignored by git) |
| `log/` | Timestamped install and server logs (ignored by git) |
| `run/` | `livetalking.pid`, `livetalking.logpath` (ignored by git) |
| `livetalking-*.sh`, `install.sh`, … | Wrapper scripts at repo root |

## Agent / automation

See **`AGENTS.md`** for rules when AI or automation touches this repo (especially: **do not modify the `LiveTalking` submodule** in this wrapper project).

## License

Upstream LiveTalking is Apache-2.0; this wrapper adds only scripts and docs — respect the license of the submodule and its dependencies.
