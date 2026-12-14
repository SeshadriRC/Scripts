#!/usr/bin/env bash
set -Eeuo pipefail

# Install or uninstall uv and uvx system-wide on Ubuntu.
# Usage: ./uvx.sh [install|uninstall]

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=lib/common.sh
source "${SCRIPT_DIR}/lib/common.sh"

print_usage() {
    cat <<EOF
Usage: $(basename "$0") [install|uninstall]

Install or uninstall uv and uvx system-wide (/usr/local/bin/uv, /usr/local/bin/uvx).
Defaults to 'install' if no action is provided.
EOF
}

install_uvx() {
    require_ubuntu
    ensure_apt_packages curl ca-certificates
    make_temp_dir

    echo "Downloading official uv installer..."
    curl -LsSf https://astral.sh/uv/install.sh -o "${TMP_DIR}/install-uv.sh"
    env UV_INSTALL_DIR="/usr/local/bin" UV_NO_MODIFY_PATH=1 sh "${TMP_DIR}/install-uv.sh"

    chmod 0755 /usr/local/bin/uv /usr/local/bin/uvx
    verify_command_present uvx --version
    verify_command_present uv --version
}

uninstall_uvx() {
    rm -f /usr/local/bin/uvx /usr/local/bin/uv
    verify_command_absent uvx
    verify_command_absent uv
    echo "Note: User uv cache/data (~/.cache/uv, ~/.local/share/uv) was preserved."
}

init_script "uvx" "$@"
case "$ACTION" in
    install)   install_uvx ;;
    uninstall) uninstall_uvx ;;
esac
finish_script "uvx"
