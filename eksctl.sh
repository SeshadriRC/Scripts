#!/usr/bin/env bash
set -Eeuo pipefail

# Install or uninstall eksctl on Ubuntu (amd64 / arm64).
# Usage: ./eksctl.sh [install|uninstall]

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=lib/common.sh
source "${SCRIPT_DIR}/lib/common.sh"

print_usage() {
    cat <<EOF
Usage: $(basename "$0") [install|uninstall]

Install or uninstall eksctl system-wide (/usr/local/bin/eksctl).
Defaults to 'install' if no action is provided.
EOF
}

install_eksctl() {
    require_ubuntu
    detect_arch
    ensure_apt_packages curl tar gzip ca-certificates
    make_temp_dir

    local archive="eksctl_Linux_${ARCH_GO}.tar.gz"
    local base_url="https://github.com/eksctl-io/eksctl/releases/latest/download"

    echo "Downloading eksctl (${archive}) and checksums..."
    curl -fsSL "${base_url}/${archive}" -o "${TMP_DIR}/${archive}"
    curl -fsSL "${base_url}/eksctl_checksums.txt" -o "${TMP_DIR}/eksctl_checksums.txt"

    (
        cd "$TMP_DIR"
        grep -F "${archive}" eksctl_checksums.txt | sha256sum --check
        tar -xzf "${archive}"
    )

    install -o root -g root -m 0755 "${TMP_DIR}/eksctl" /usr/local/bin/eksctl
    verify_command_present eksctl version
}

uninstall_eksctl() {
    rm -f /usr/local/bin/eksctl
    verify_command_absent eksctl
}

init_script "eksctl" "$@"
case "$ACTION" in
    install)   install_eksctl ;;
    uninstall) uninstall_eksctl ;;
esac
finish_script "eksctl"
