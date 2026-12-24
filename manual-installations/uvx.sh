#!/bin/bash

# ==========================================================
# Script Name : uvx.sh
# Description : Install or Uninstall uv and uvx on Ubuntu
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
# Function 1: Install uv and uvx
# ----------------------------------------------------------
install_uvx() {

    echo ""
    echo "======================================"
    echo "       UV / UVX INSTALLATION"
    echo "======================================"

    # Step 1: Verify the OS and install prerequisites.
    echo "[1/4] Checking OS and installing prerequisites..."
    require_ubuntu
    ensure_apt_packages curl ca-certificates

    # Step 2: Download the official Astral uv installer.
    echo "[2/4] Downloading official uv installer..."
    TMP_DIR="$(mktemp -d)"
    curl -LsSf https://astral.sh/uv/install.sh -o "${TMP_DIR}/install-uv.sh"

    # Step 3: Install uv and uvx system-wide into /usr/local/bin.
    echo "[3/4] Installing uv and uvx..."
    sudo env UV_INSTALL_DIR="/usr/local/bin" UV_NO_MODIFY_PATH=1 sh "${TMP_DIR}/install-uv.sh"
    sudo chmod 0755 /usr/local/bin/uv /usr/local/bin/uvx
    cleanup

    # Step 4: Verify uvx and uv versions.
    echo "[4/4] Verifying uv and uvx installation..."
    if ! command -v uvx >/dev/null 2>&1; then
        echo "ERROR: 'uvx' was not found on PATH after installation." >&2
        exit 1
    fi
    echo "Verified 'uvx' at $(command -v uvx):"
    uvx --version
    if ! command -v uv >/dev/null 2>&1; then
        echo "ERROR: 'uv' was not found on PATH after installation." >&2
        exit 1
    fi
    echo "Verified 'uv' at $(command -v uv):"
    uv --version

    echo ""
    echo "======================================"
    echo " uv / uvx installation completed!"
    echo "======================================"
}


# ----------------------------------------------------------
# Function 2: Uninstall uv and uvx
# ----------------------------------------------------------
uninstall_uvx() {

    echo ""
    echo "======================================"
    echo "      UV / UVX UNINSTALLATION"
    echo "======================================"

    # Step 1: Remove uvx and uv binaries.
    echo "[1/2] Removing uvx and uv binaries..."
    sudo rm -f /usr/local/bin/uvx /usr/local/bin/uv

    # Step 2: Verify that uvx and uv have been removed.
    echo "[2/2] Verifying uv and uvx removal..."
    if command -v uvx >/dev/null 2>&1; then
        echo "ERROR: 'uvx' is still present at $(command -v uvx)." >&2
        exit 1
    fi
    if command -v uv >/dev/null 2>&1; then
        echo "ERROR: 'uv' is still present at $(command -v uv)." >&2
        exit 1
    fi
    echo "Verified 'uvx' and 'uv' are removed."
    echo "Note: User uv cache/data (~/.cache/uv, ~/.local/share/uv) was preserved."

    echo ""
    echo "======================================"
    echo " uv / uvx uninstallation completed!"
    echo "======================================"
}


# ----------------------------------------------------------
# Optional Non-Interactive CLI Support
# ----------------------------------------------------------
if [[ $# -gt 0 ]]; then
    case "$1" in
        install)
            install_uvx
            exit 0
            ;;
        uninstall)
            uninstall_uvx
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
    echo "        UV / UVX MANAGEMENT"
    echo "======================================"
    echo "1. Install uv and uvx"
    echo "2. Uninstall uv and uvx"
    echo "3. Exit"
    echo "======================================"

    # Read the user's choice.
    read -r -p "Enter your choice [1-3]: " choice

    # Execute the corresponding function based on user input.
    case "$choice" in

        # Option 1: Call the installation function.
        1)
            install_uvx
            ;;

        # Option 2: Call the uninstallation function.
        2)
            uninstall_uvx
            ;;

        # Option 3: Exit the script successfully.
        3)
            echo "Exiting uv / uvx Management Script..."
            exit 0
            ;;

        # Handle invalid menu selections.
        *)
            echo "Invalid choice! Please select 1, 2 or 3."
            ;;

    esac

done
