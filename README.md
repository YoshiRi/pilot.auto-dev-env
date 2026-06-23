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
# Full image mode with Agnocast
./scripts/shell-full

# Full image mode without Agnocast
./scripts/shell-full-no-agnocast

# Dev container mode
./scripts/shell-dev

# Dev container mode with fish shell
./scripts/shell-dev-fish
```

`compose.fish.yaml` requires the selected image to include `/usr/bin/fish`.

## Images

Full mode uses:

```text
FULL_IMAGE_NAME=debug_new_streampetr
```

Dev mode uses:

```text
DEV_IMAGE_NAME=ghcr.io/autowarefoundation/autoware:universe-devel-cuda-humble
```

Override either value in `.env` or in the command environment.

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
