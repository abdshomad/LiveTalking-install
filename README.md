# LiveTalking-install

Wrapper repository for running [**LiveTalking**](https://github.com/lipku/LiveTalking) as a **git submodule** at `LiveTalking/`, without forking or patching upstream inside this tree.

## Prerequisites

- Git with submodule support  
- Python **3.10+** (3.10–3.12 recommended; the install script falls back across versions and venv-capable interpreters)  
- For full runtime behavior, follow upstream: CUDA/PyTorch where needed, models under `LiveTalking/models/` and avatars under `LiveTalking/data/avatars/` — see **`LiveTalking/README-EN.md`**.

## Clone

```bash
git clone <this-repo-url>
cd LiveTalking-install
git submodule update --init --recursive
```

## Install (venv in repo root)

Creates **`.venv-livetalking`** and installs **`LiveTalking/requirements.txt`**. Logs to **`log/install-<timestamp>.log`**.

```bash
./install.sh
```

Useful options:

- `LIVETALKING_USE_VENV=0 ./install.sh` — use your current `python3` instead of the project venv  
- `LIVETALKING_RECREATE_VENV=1 ./install.sh` — delete and recreate `.venv-livetalking`  
- `LIVETALKING_PYTHON=/path/to/python3.10 ./install.sh` — force a specific interpreter for venv creation  

## Run (background + logs)

```bash
./start.sh    # writes run/livetalking.pid, log/livetalking-<timestamp>.log, log/livetalking-latest.log
./log.sh      # tail -F the active server log (optional: ./log.sh 100  or  ./log.sh /path/to.log 50)
./stop.sh
./restart.sh
```

Override default `app.py` arguments:

```bash
export LIVETALKING_ARGS="--transport webrtc --model wav2lip --avatar_id your_avatar_id"
./start.sh
```

After start, the script waits **`LIVETALKING_START_VERIFY_SEC`** seconds (default **15**) and exits with an error if the process already died (e.g. missing checkpoint). Increase the value if startup legitimately takes longer.

## Layout

| Path | Role |
|------|------|
| `LiveTalking/` | Submodule (upstream app; do not commit local edits here) |
| `.venv-livetalking/` | Local Python venv (created by `./install.sh`) |
| `log/` | Timestamped install and server logs (ignored by git) |
| `run/` | `livetalking.pid`, `livetalking.logpath` (ignored by git) |
| `livetalking-*.sh`, `install.sh`, … | Wrapper scripts at repo root |

## Agent / automation

See **`AGENTS.md`** for rules when AI or automation touches this repo (especially: **do not modify the `LiveTalking` submodule** in this wrapper project).

## License

Upstream LiveTalking is Apache-2.0; this wrapper adds only scripts and docs — respect the license of the submodule and its dependencies.
