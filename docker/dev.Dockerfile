ARG DEV_IMAGE_NAME=ghcr.io/autowarefoundation/autoware@sha256:089b0235c6f8860588ae63ae9923ba85e8e95c3bc1211ef84c18243eb719fbc9
FROM ${DEV_IMAGE_NAME}

ARG DEV_IMAGE_NAME=ghcr.io/autowarefoundation/autoware@sha256:089b0235c6f8860588ae63ae9923ba85e8e95c3bc1211ef84c18243eb719fbc9
ARG USERNAME=aw
ARG USER_UID=1000
ARG USER_GID=1000

USER root

RUN apt-get update && \
    apt-get install -y --no-install-recommends \
      bash-completion \
      ccache \
      clangd \
      fish \
      gdb \
      git \
      less \
      python3-argcomplete \
      python3-pip \
      rsync \
      vim && \
    rm -rf /var/lib/apt/lists/*

RUN set -eux; \
    if getent group "${USERNAME}" >/dev/null; then \
      groupmod -o -g "${USER_GID}" "${USERNAME}"; \
    else \
      groupadd -o -g "${USER_GID}" "${USERNAME}"; \
    fi; \
    if id -u "${USERNAME}" >/dev/null 2>&1; then \
      usermod -o -u "${USER_UID}" -g "${USER_GID}" -d "/home/${USERNAME}" -s /usr/bin/fish "${USERNAME}"; \
    else \
      useradd -m -o -u "${USER_UID}" -g "${USER_GID}" -s /usr/bin/fish "${USERNAME}"; \
    fi; \
    mkdir -p \
      "/home/${USERNAME}/autoware" \
      "/home/${USERNAME}/.cache/pip" \
      "/home/${USERNAME}/.ccache" \
      "/home/${USERNAME}/.local/share/fish" \
      "/home/${USERNAME}/.vscode-server" \
      /commandhistory \
      /opt/autoware/model-store \
      /opt/autoware/mlmodels \
      /etc/pilot-auto-dev-env; \
    chown -R "${USER_UID}:${USER_GID}" \
      "/home/${USERNAME}" \
      /commandhistory \
      /opt/autoware/model-store \
      /opt/autoware/mlmodels

RUN printf '%s\n' "${DEV_IMAGE_NAME}" > /etc/pilot-auto-dev-env/base-image

WORKDIR /home/${USERNAME}/autoware
