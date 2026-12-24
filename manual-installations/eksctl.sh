#!/bin/bash

# ==========================================================
# Script Name : eksctl.sh
# Description : Install or Uninstall eksctl on Ubuntu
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
            ARCH_GO="amd64"
            ;;
        aarch64|arm64)
            ARCH_GO="arm64"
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
# Function 1: Install eksctl
# ----------------------------------------------------------
install_eksctl() {

    echo ""
    echo "======================================"
    echo "        EKSCTL INSTALLATION"
    echo "======================================"

    # Step 1: Verify the OS and detect CPU architecture.
    echo "[1/5] Checking operating system and architecture..."
    require_ubuntu
    detect_arch

    # Step 2: Install required download and extraction tools.
    echo "[2/5] Installing prerequisites..."
    ensure_apt_packages curl tar gzip ca-certificates

    # Step 3: Download the latest eksctl archive and checksums.
    echo "[3/5] Downloading eksctl (${ARCH_GO}) and checksums..."
    TMP_DIR="$(mktemp -d)"
    local archive="eksctl_Linux_${ARCH_GO}.tar.gz"
    local base_url="https://github.com/eksctl-io/eksctl/releases/latest/download"
    curl -fsSL "${base_url}/${archive}" -o "${TMP_DIR}/${archive}"
    curl -fsSL "${base_url}/eksctl_checksums.txt" -o "${TMP_DIR}/eksctl_checksums.txt"

    # Step 4: Verify SHA-256 checksum and extract the archive.
    echo "[4/5] Verifying checksum and extracting eksctl..."
    (
        cd "$TMP_DIR"
        grep -F "${archive}" eksctl_checksums.txt | sha256sum --check
        tar -xzf "${archive}"
    )

    # Step 5: Install eksctl binary and verify version.
    echo "[5/5] Installing and verifying eksctl..."
    sudo install -o root -g root -m 0755 "${TMP_DIR}/eksctl" /usr/local/bin/eksctl
    cleanup
    if ! command -v eksctl >/dev/null 2>&1; then
        echo "ERROR: 'eksctl' was not found on PATH after installation." >&2
        exit 1
    fi
    echo "Verified 'eksctl' at $(command -v eksctl):"
    eksctl version

    echo ""
    echo "======================================"
    echo " eksctl installation completed!"
    echo "======================================"
}


# ----------------------------------------------------------
# Function 2: Uninstall eksctl
# ----------------------------------------------------------
uninstall_eksctl() {

    echo ""
    echo "======================================"
    echo "       EKSCTL UNINSTALLATION"
    echo "======================================"

    # Step 1: Remove the eksctl binary.
    echo "[1/2] Removing eksctl binary..."
    sudo rm -f /usr/local/bin/eksctl

    # Step 2: Verify that eksctl has been removed.
    echo "[2/2] Verifying eksctl removal..."
    if command -v eksctl >/dev/null 2>&1; then
        echo "ERROR: 'eksctl' is still present at $(command -v eksctl)." >&2
        exit 1
    fi
    echo "Verified 'eksctl' is removed."

    echo ""
    echo "======================================"
    echo " eksctl uninstallation completed!"
    echo "======================================"
}


# ----------------------------------------------------------
# Optional Non-Interactive CLI Support
# ----------------------------------------------------------
if [[ $# -gt 0 ]]; then
    case "$1" in
        install)
            install_eksctl
            exit 0
            ;;
        uninstall)
            uninstall_eksctl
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
    echo "         EKSCTL MANAGEMENT"
    echo "======================================"
    echo "1. Install eksctl"
    echo "2. Uninstall eksctl"
    echo "3. Exit"
    echo "======================================"

    # Read the user's choice.
    read -r -p "Enter your choice [1-3]: " choice

    # Execute the corresponding function based on user input.
    case "$choice" in

        # Option 1: Call the installation function.
        1)
            install_eksctl
            ;;

        # Option 2: Call the uninstallation function.
        2)
            uninstall_eksctl
            ;;

        # Option 3: Exit the script successfully.
        3)
            echo "Exiting eksctl Management Script..."
            exit 0
            ;;

        # Handle invalid menu selections.
        *)
            echo "Invalid choice! Please select 1, 2 or 3."
            ;;

    esac

done
