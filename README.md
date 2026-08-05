# Pilot Auto Dev Environment

Docker Compose layering for two Autoware workflows:

- Full image mode: run a company-provided full-build Autoware image.
- Dev container mode: run an Autoware development image with host-mounted source.

## Setup

Create a local `.env` from the example and adjust paths/images for your host:

```bash
cp .env.example .env
```

At minimum, set `DDS_PATH` and `CYCLONEDDS_URI`.

## Workflows

```bash
# Start or rebuild the long-running dev container
./scripts/dev-up

# Attach a shell to the dev container
./scripts/dev-shell

# Start a full image shell with Agnocast
./scripts/full-shell

# Start a full image shell without Agnocast
./scripts/full-shell --no-agnocast

# Stop the dev compose stack
./scripts/down

# Show dev compose status and configured image metadata
./scripts/status
```

Legacy workflow wrappers are still available:

```bash
./scripts/shell-dev
./scripts/shell-dev-fish
./scripts/shell-full
./scripts/shell-full-no-agnocast
```

`compose.fish.yaml` requires the selected image to include `/usr/bin/fish`.

VS Code Dev Containers can use `.devcontainer/devcontainer.json`, which opens the
same `compose.yaml` + `compose.dev.yaml` service with `/home/aw/autoware` as the
workspace folder.

The Dev Container adds `compose.devcontainer.yaml` on top of dev mode. It keeps
the dev image entrypoint, runs `sleep infinity` for VS Code attachment, connects
as `aw`, and persists VS Code Server, ccache, pip cache, and shell history in
named volumes. GitHub access uses SSH agent forwarding instead of mounting
`~/.ssh`.

In Dev Container mode, host `/opt/autoware` is bind-mounted directly to the same
container path. The startup model copy is disabled in this mode to avoid copying
a bind mount onto itself.

To allow the dev container user to create files such as generated engine files
directly under `/opt/autoware`, align host ownership once:

```bash
./scripts/enable-opt-autoware-rw
```

## Images

Full mode uses:

```text
FULL_IMAGE_NAME=debug_new_streampetr
```

Dev mode uses:

```text
DEV_IMAGE_NAME=ghcr.io/autowarefoundation/autoware@sha256:089b0235c6f8860588ae63ae9923ba85e8e95c3bc1211ef84c18243eb719fbc9
DEV_LOCAL_IMAGE_NAME=pilot-auto-dev:autoware-universe-devel-cuda-humble
AUTOWARE_WS=${HOME}/autoware
```

Override these values in `.env` or in the command environment. The launch
scripts print the configured image reference, local digest or image ID when
available, ROS distro, and CUDA metadata before starting containers.

The legacy wrapper is still available for full image mode:

```bash
# Choose a local Docker image with fzf, Agnocast enabled by default
./run-dockerimage.sh

# Run a specific full image without Agnocast
./run-dockerimage.sh <image-name> --no-agnocast
```

## ML Models

Host `/opt/autoware` is mounted read-only at `/host_opt_autoware`. It is not mounted directly over container `/opt/autoware` by default, so dev image contents remain visible.

At startup, `docker/entrypoint.sh` can copy or sync `model-store` and ML model links from the host mount into the container. `model-store` is synced first so absolute links such as `/opt/autoware/mlmodels/* -> /opt/autoware/model-store/...` can resolve inside the container.

Default safe settings:

```env
SYNC_MLMODELS=1
HOST_OPT_AUTOWARE=/host_opt_autoware
SYNC_MODEL_STORE=1
MODEL_STORE_SRC=/host_opt_autoware/model-store
MODEL_STORE_DST=/opt/autoware/model-store
MLMODEL_SRC=/host_opt_autoware/mlmodels
MLMODEL_DST=/opt/autoware/mlmodels
MLMODEL_SYNC_MODE=copy-no-overwrite
HOST_OPT_AUTOWARE_RW_DIR=/opt/autoware
```

`copy-no-overwrite` preserves existing destination files. `rsync-no-delete` and `rsync-delete` are also supported when the selected image includes `rsync`.

If a legacy full image requires direct host `/opt/autoware` access, add `compose.full-host-opt.yaml` explicitly:

```bash
docker compose -f compose.yaml -f compose.full.yaml -f compose.full-host-opt.yaml run --rm autoware
```

## Existing Helpers

```bash
# Download image
webauto ci firmware-image pull --project-id <id> --firmware-image-id <image-id> --docker-image <base-image>

# Build a derived image
./build-image.sh <base-image> (<target-image>)

# Enter a running Autoware container with fzf selection
./enter_autoware_container.sh
```

## Host Setup Reference

You may follow https://github.com/amadeuszsz/autoware_vscode/blob/main/README.md

```
# Clone this repository
sudo apt -y update && sudo apt -y install git
git clone https://github.com/amadeuszsz/autoware_vscode.git ~/autoware_vscode

# Install dependencies using Ansible (recommended)
sudo apt purge ansible
sudo apt -y update && sudo apt -y install pipx
python3 -m pipx ensurepath
pipx install --include-deps --force "ansible==6.*"
pipx ensurepath && source ~/.bashrc
cd ~/autoware_vscode && ansible-galaxy collection install -f -r "ansible-galaxy-requirements.yaml"
ansible-playbook autoware_vscode.dev_env.setup_host -K
```
