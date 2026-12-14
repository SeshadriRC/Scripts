#!/usr/bin/env bash
set -Eeuo pipefail

# Install or uninstall Docker Compose v2 plugin (docker-compose-plugin) on Ubuntu.
# Usage: ./docker-compose.sh [install|uninstall]

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=lib/common.sh
source "${SCRIPT_DIR}/lib/common.sh"

print_usage() {
    cat <<EOF
Usage: $(basename "$0") [install|uninstall]

Install or uninstall the Docker Compose v2 CLI plugin (docker-compose-plugin).
Defaults to 'install' if no action is provided.
EOF
}

install_docker_compose() {
    require_ubuntu
    setup_docker_apt_repo
    apt-get install -y docker-compose-plugin

    if command -v docker >/dev/null 2>&1; then
        echo "Verified 'docker compose':"
        docker compose version
    elif [[ -x /usr/libexec/docker/cli-plugins/docker-compose ]]; then
        echo "Verified Docker Compose plugin binary:"
        /usr/libexec/docker/cli-plugins/docker-compose version
    else
        echo "ERROR: Docker Compose plugin binary not found after installation." >&2
        exit 1
    fi
}

uninstall_docker_compose() {
    purge_apt_packages_if_installed docker-compose-plugin docker-compose docker-compose-v2
    rm -f /usr/local/bin/docker-compose /usr/libexec/docker/cli-plugins/docker-compose
    remove_docker_apt_repo_if_unused

    if dpkg -s docker-compose-plugin >/dev/null 2>&1; then
        echo "ERROR: docker-compose-plugin is still installed." >&2
        exit 1
    fi
    echo "Verified Docker Compose plugin is removed."
}

init_script "docker-compose" "$@"
case "$ACTION" in
    install)   install_docker_compose ;;
    uninstall) uninstall_docker_compose ;;
esac
finish_script "docker-compose"
