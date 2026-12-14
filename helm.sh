#!/usr/bin/env bash
set -Eeuo pipefail

# Install or uninstall Helm v3 on Ubuntu.
# Usage: ./helm.sh [install|uninstall]

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=lib/common.sh
source "${SCRIPT_DIR}/lib/common.sh"

print_usage() {
    cat <<EOF
Usage: $(basename "$0") [install|uninstall]

Install or uninstall Helm v3 system-wide (/usr/local/bin/helm).
Defaults to 'install' if no action is provided.
EOF
}

install_helm() {
    require_ubuntu
    ensure_apt_packages curl tar gzip ca-certificates
    make_temp_dir

    echo "Downloading official Helm v3 installer..."
    curl -fsSL https://raw.githubusercontent.com/helm/helm/main/scripts/get-helm-3 -o "${TMP_DIR}/get_helm.sh"
    chmod 0700 "${TMP_DIR}/get_helm.sh"
    "${TMP_DIR}/get_helm.sh"

    verify_command_present helm version
}

uninstall_helm() {
    rm -f /usr/local/bin/helm
    purge_apt_packages_if_installed helm
    verify_command_absent helm
    echo "Note: User Helm config/cache (~/.config/helm, ~/.cache/helm) was preserved."
}

init_script "helm" "$@"
case "$ACTION" in
    install)   install_helm ;;
    uninstall) uninstall_helm ;;
esac
finish_script "helm"
