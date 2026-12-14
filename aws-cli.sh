#!/usr/bin/env bash
set -Eeuo pipefail

# Install or uninstall AWS CLI v2 on Ubuntu (x86_64 / arm64).
# Usage: ./aws-cli.sh [install|uninstall]

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=lib/common.sh
source "${SCRIPT_DIR}/lib/common.sh"

print_usage() {
    cat <<EOF
Usage: $(basename "$0") [install|uninstall]

Install or uninstall AWS CLI v2 system-wide (/usr/local/bin/aws).
Defaults to 'install' if no action is provided.
EOF
}

install_aws_cli() {
    require_ubuntu
    detect_arch
    ensure_apt_packages curl unzip ca-certificates
    make_temp_dir

    local url="https://awscli.amazonaws.com/awscli-exe-linux-${ARCH_UNAME}.zip"
    echo "Downloading AWS CLI v2 from ${url}..."
    curl -fsSL "$url" -o "${TMP_DIR}/awscliv2.zip"

    unzip -q "${TMP_DIR}/awscliv2.zip" -d "$TMP_DIR"
    "${TMP_DIR}/aws/install" --bin-dir /usr/local/bin --install-dir /usr/local/aws-cli --update

    verify_command_present aws --version
}

uninstall_aws_cli() {
    rm -f /usr/local/bin/aws /usr/local/bin/aws_completer
    rm -rf /usr/local/aws-cli
    purge_apt_packages_if_installed awscli

    verify_command_absent aws
    echo "Note: User configuration in ~/.aws (if any) was preserved."
}

init_script "aws-cli" "$@"
case "$ACTION" in
    install)   install_aws_cli ;;
    uninstall) uninstall_aws_cli ;;
esac
finish_script "aws-cli"
