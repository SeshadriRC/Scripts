#!/usr/bin/env bash
set -Eeuo pipefail

# Install or uninstall Docker Engine + CLI (docker-ce, docker-ce-cli, containerd.io, buildx) on Ubuntu.
# Usage: ./docker.sh [install|uninstall]

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=lib/common.sh
source "${SCRIPT_DIR}/lib/common.sh"

print_usage() {
    cat <<EOF
Usage: $(basename "$0") [install|uninstall]

Install or uninstall Docker Engine, Docker CLI, containerd, and Buildx plugin.
Defaults to 'install' if no action is provided.
EOF
}

install_docker() {
    require_ubuntu

    # Remove older or conflicting distro packages if present.
    local conflicts=(
        docker.io docker-doc docker-compose docker-compose-v2
        docker-buildx podman-docker containerd runc
    )
    local to_remove=()
    local pkg
    for pkg in "${conflicts[@]}"; do
        if dpkg -s "$pkg" >/dev/null 2>&1; then
            to_remove+=("$pkg")
        fi
    done
    if [[ "${#to_remove[@]}" -gt 0 ]]; then
        apt-get remove -y "${to_remove[@]}"
    fi

    setup_docker_apt_repo
    apt-get install -y docker-ce docker-ce-cli containerd.io docker-buildx-plugin

    systemctl enable --now docker

    if [[ -n "${SUDO_USER:-}" && "${SUDO_USER}" != "root" ]] && id "${SUDO_USER}" >/dev/null 2>&1; then
        usermod -aG docker "${SUDO_USER}"
        echo "Added user '${SUDO_USER}' to 'docker' group (log out and back in or run 'newgrp docker' to apply)."
    fi

    verify_command_present docker --version
    systemctl --no-pager is-active docker
}

uninstall_docker() {
    local unit
    for unit in docker.service docker.socket containerd.service; do
        if systemctl list-unit-files "$unit" >/dev/null 2>&1 && systemctl list-unit-files "$unit" | grep -q "^${unit}"; then
            systemctl stop "$unit" || true
            systemctl disable "$unit" || true
        fi
    done

    purge_apt_packages_if_installed \
        docker-ce docker-ce-cli containerd.io docker-buildx-plugin docker-ce-rootless-extras

    rm -rf /var/lib/docker /var/lib/containerd /etc/docker

    if getent group docker >/dev/null 2>&1; then
        groupdel docker || true
    fi

    remove_docker_apt_repo_if_unused
    verify_command_absent docker
}

init_script "docker" "$@"
case "$ACTION" in
    install)   install_docker ;;
    uninstall) uninstall_docker ;;
esac
finish_script "docker"
