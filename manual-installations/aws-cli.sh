#!/bin/bash

# ==========================================================
# Script Name : aws-cli.sh
# Description : Install or Uninstall AWS CLI v2 on Ubuntu
# Environment : Ubuntu 24.04 (WSL2)
# ==========================================================

# Exit on error, undefined variable, or failed pipeline.
set -euo pipefail

TMP_DIR=""

cleanup() {
    if [[ -n "${TMP_DIR:-}" && -d "$TMP_DIR" ]]; then
        rm -rf "$TMP_DIR"
        TMP_DIR=""
    fi
}
trap cleanup EXIT INT TERM


# ----------------------------------------------------------
# Helper Functions
# ----------------------------------------------------------
require_ubuntu() {
    if [[ ! -r /etc/os-release ]]; then
        echo "ERROR: Cannot identify the operating system (/etc/os-release missing)." >&2
        exit 1
    fi
    # shellcheck disable=SC1091
    source /etc/os-release
    if [[ "${ID:-}" != "ubuntu" ]]; then
        echo "ERROR: This script is intended for Ubuntu. Detected: ${PRETTY_NAME:-unknown}" >&2
        exit 1
    fi
}

detect_arch() {
    local machine
    machine="$(uname -m)"
    case "$machine" in
        x86_64|amd64)
            ARCH_UNAME="x86_64"
            ;;
        aarch64|arm64)
            ARCH_UNAME="aarch64"
            ;;
        *)
            echo "ERROR: Unsupported architecture: ${machine}" >&2
            exit 1
            ;;
    esac
}

ensure_apt_packages() {
    local missing=()
    local pkg
    for pkg in "$@"; do
        if ! dpkg -s "$pkg" >/dev/null 2>&1; then
            missing+=("$pkg")
        fi
    done
    if [[ "${#missing[@]}" -gt 0 ]]; then
        sudo apt-get update
        sudo DEBIAN_FRONTEND=noninteractive apt-get install -y "${missing[@]}"
    fi
}


# ----------------------------------------------------------
# Function 1: Install AWS CLI
# ----------------------------------------------------------
install_aws_cli() {

    echo ""
    echo "======================================"
    echo "        AWS CLI INSTALLATION"
    echo "======================================"

    # Step 1: Verify the OS and detect CPU architecture.
    echo "[1/5] Checking operating system and architecture..."
    require_ubuntu
    detect_arch

    # Step 2: Install required download and extraction tools.
    echo "[2/5] Installing prerequisites..."
    ensure_apt_packages curl unzip ca-certificates

    # Step 3: Download the official AWS CLI v2 archive.
    echo "[3/5] Downloading AWS CLI v2 (${ARCH_UNAME})..."
    TMP_DIR="$(mktemp -d)"
    local url="https://awscli.amazonaws.com/awscli-exe-linux-${ARCH_UNAME}.zip"
    curl -fsSL "$url" -o "${TMP_DIR}/awscliv2.zip"

    # Step 4: Extract and install AWS CLI v2 system-wide.
    echo "[4/5] Installing AWS CLI v2..."
    unzip -q "${TMP_DIR}/awscliv2.zip" -d "$TMP_DIR"
    sudo "${TMP_DIR}/aws/install" --bin-dir /usr/local/bin --install-dir /usr/local/aws-cli --update
    cleanup

    # Step 5: Verify that AWS CLI is installed successfully.
    echo "[5/5] Verifying AWS CLI installation..."
    if ! command -v aws >/dev/null 2>&1; then
        echo "ERROR: 'aws' was not found on PATH after installation." >&2
        exit 1
    fi
    echo "Verified 'aws' at $(command -v aws):"
    aws --version

    echo ""
    echo "======================================"
    echo " AWS CLI installation completed!"
    echo "======================================"
}


# ----------------------------------------------------------
# Function 2: Uninstall AWS CLI
# ----------------------------------------------------------
uninstall_aws_cli() {

    echo ""
    echo "======================================"
    echo "       AWS CLI UNINSTALLATION"
    echo "======================================"

    # Step 1: Remove AWS CLI symlinks.
    echo "[1/4] Removing AWS CLI binaries..."
    sudo rm -f /usr/local/bin/aws /usr/local/bin/aws_completer

    # Step 2: Remove the AWS CLI installation directory.
    echo "[2/4] Removing /usr/local/aws-cli directory..."
    sudo rm -rf /usr/local/aws-cli

    # Step 3: Remove distro awscli package if installed.
    echo "[3/4] Removing apt awscli package if present..."
    if dpkg -s awscli >/dev/null 2>&1; then
        sudo DEBIAN_FRONTEND=noninteractive apt-get purge -y awscli
        sudo DEBIAN_FRONTEND=noninteractive apt-get autoremove -y --purge
    fi

    # Step 4: Verify that AWS CLI has been removed.
    echo "[4/4] Verifying AWS CLI removal..."
    if command -v aws >/dev/null 2>&1; then
        echo "ERROR: 'aws' is still present at $(command -v aws)." >&2
        exit 1
    fi
    echo "Verified 'aws' is removed."
    echo "Note: User configuration in ~/.aws (if any) was preserved."

    echo ""
    echo "======================================"
    echo " AWS CLI uninstallation completed!"
    echo "======================================"
}


# ----------------------------------------------------------
# Optional Non-Interactive CLI Support
# ----------------------------------------------------------
if [[ $# -gt 0 ]]; then
    case "$1" in
        install)
            install_aws_cli
            exit 0
            ;;
        uninstall)
            uninstall_aws_cli
            exit 0
            ;;
        -h|--help)
            echo "Usage: $(basename "$0") [install|uninstall]"
            exit 0
            ;;
        *)
            echo "ERROR: Unknown argument '$1'. Use 'install' or 'uninstall' (or run with no args for menu)." >&2
            exit 2
            ;;
    esac
fi


# ----------------------------------------------------------
# Main Menu
# ----------------------------------------------------------

# Keep displaying the menu until the user chooses Exit.
while true
do

    # Display available operations.
    echo ""
    echo "======================================"
    echo "         AWS CLI MANAGEMENT"
    echo "======================================"
    echo "1. Install AWS CLI"
    echo "2. Uninstall AWS CLI"
    echo "3. Exit"
    echo "======================================"

    # Read the user's choice.
    read -r -p "Enter your choice [1-3]: " choice

    # Execute the corresponding function based on user input.
    case "$choice" in

        # Option 1: Call the installation function.
        1)
            install_aws_cli
            ;;

        # Option 2: Call the uninstallation function.
        2)
            uninstall_aws_cli
            ;;

        # Option 3: Exit the script successfully.
        3)
            echo "Exiting AWS CLI Management Script..."
            exit 0
            ;;

        # Handle invalid menu selections.
        *)
            echo "Invalid choice! Please select 1, 2 or 3."
            ;;

    esac

done
