#!/usr/bin/env bash
set -Eeuo pipefail

# Install or uninstall kind (Kubernetes in Docker) on Ubuntu (amd64 / arm64).
# Usage: ./kind.sh [install|uninstall]

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=lib/common.sh
source "${SCRIPT_DIR}/lib/common.sh"

print_usage() {
    cat <<EOF
Usage: $(basename "$0") [install|uninstall]

Install or uninstall kind system-wide (/usr/local/bin/kind).
Defaults to 'install' if no action is provided.
EOF
}

install_kind() {
    require_ubuntu
    detect_arch
    ensure_apt_packages curl ca-certificates
    make_temp_dir

    local url="https://kind.sigs.k8s.io/dl/latest/kind-linux-${ARCH_GO}"
    echo "Downloading kind (${ARCH_GO}) from ${url}..."
    curl -fsSL "$url" -o "${TMP_DIR}/kind"

    install -o root -g root -m 0755 "${TMP_DIR}/kind" /usr/local/bin/kind
    verify_command_present kind version
}

uninstall_kind() {
    rm -f /usr/local/bin/kind
    verify_command_absent kind
}

init_script "kind" "$@"
case "$ACTION" in
    install)   install_kind ;;
    uninstall) uninstall_kind ;;
esac
finish_script "kind"
