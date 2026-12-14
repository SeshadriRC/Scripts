#!/usr/bin/env bash
set -Eeuo pipefail

# Install or uninstall Node.js LTS and npm via NodeSource on Ubuntu.
# Usage: ./npm.sh [install|uninstall]

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=lib/common.sh
source "${SCRIPT_DIR}/lib/common.sh"

print_usage() {
    cat <<EOF
Usage: $(basename "$0") [install|uninstall]

Install or uninstall Node.js LTS and npm using the official NodeSource repository.
Defaults to 'install' if no action is provided.
EOF
}

install_npm() {
    require_ubuntu
    ensure_apt_packages curl ca-certificates gnupg
    make_temp_dir

    echo "Configuring NodeSource LTS repository..."
    curl -fsSL https://deb.nodesource.com/setup_lts.x -o "${TMP_DIR}/nodesource_setup.sh"
    bash "${TMP_DIR}/nodesource_setup.sh"

    apt-get install -y nodejs
    verify_command_present node -v
    verify_command_present npm -v
}

uninstall_npm() {
    purge_apt_packages_if_installed nodejs npm

    rm -f \
        /etc/apt/sources.list.d/nodesource.list \
        /etc/apt/sources.list.d/nodesource.sources \
        /etc/apt/keyrings/nodesource.gpg \
        /usr/share/keyrings/nodesource.gpg \
        /usr/share/keyrings/nodesource-archive-keyring.gpg \
        /etc/apt/trusted.gpg.d/nodesource.gpg

    apt-get update
    verify_command_absent npm
    verify_command_absent node
}

init_script "npm" "$@"
case "$ACTION" in
    install)   install_npm ;;
    uninstall) uninstall_npm ;;
esac
finish_script "npm"
