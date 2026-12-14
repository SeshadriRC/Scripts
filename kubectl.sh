#!/usr/bin/env bash
set -Eeuo pipefail

# Install or uninstall kubectl on Ubuntu (amd64 / arm64).
# Usage: ./kubectl.sh [install|uninstall]

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=lib/common.sh
source "${SCRIPT_DIR}/lib/common.sh"

print_usage() {
    cat <<EOF
Usage: $(basename "$0") [install|uninstall]

Install or uninstall the latest stable kubectl release (/usr/local/bin/kubectl).
Defaults to 'install' if no action is provided.
EOF
}

install_kubectl() {
    require_ubuntu
    detect_arch
    ensure_apt_packages curl ca-certificates
    make_temp_dir

    local version
    version="$(curl -fsSL https://dl.k8s.io/release/stable.txt)"
    local base_url="https://dl.k8s.io/release/${version}/bin/linux/${ARCH_GO}"

    echo "Downloading kubectl ${version} (${ARCH_GO})..."
    curl -fsSL "${base_url}/kubectl" -o "${TMP_DIR}/kubectl"
    curl -fsSL "${base_url}/kubectl.sha256" -o "${TMP_DIR}/kubectl.sha256"

    (
        cd "$TMP_DIR"
        echo "$(cat kubectl.sha256)  kubectl" | sha256sum --check
    )

    install -o root -g root -m 0755 "${TMP_DIR}/kubectl" /usr/local/bin/kubectl
    verify_command_present kubectl version --client
}

uninstall_kubectl() {
    rm -f /usr/local/bin/kubectl
    purge_apt_packages_if_installed kubectl
    verify_command_absent kubectl
    echo "Note: User kubeconfig (~/.kube) was preserved."
}

init_script "kubectl" "$@"
case "$ACTION" in
    install)   install_kubectl ;;
    uninstall) uninstall_kubectl ;;
esac
finish_script "kubectl"
