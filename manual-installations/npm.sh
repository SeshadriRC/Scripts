#!/bin/bash

# ==========================================================
# Script Name : npm.sh
# Description : Install or Uninstall Node.js LTS and npm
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
# Function 1: Install Node.js LTS and npm
# ----------------------------------------------------------
install_npm() {

    echo ""
    echo "======================================"
    echo "     NODE.JS / NPM INSTALLATION"
    echo "======================================"

    # Step 1: Verify the OS and install prerequisites.
    echo "[1/4] Checking OS and installing prerequisites..."
    require_ubuntu
    ensure_apt_packages curl ca-certificates gnupg

    # Step 2: Configure the official NodeSource LTS APT repository.
    echo "[2/4] Configuring NodeSource LTS repository..."
    TMP_DIR="$(mktemp -d)"
    curl -fsSL https://deb.nodesource.com/setup_lts.x -o "${TMP_DIR}/nodesource_setup.sh"
    sudo DEBIAN_FRONTEND=noninteractive bash "${TMP_DIR}/nodesource_setup.sh"
    cleanup

    # Step 3: Install Node.js LTS (includes npm).
    echo "[3/4] Installing Node.js LTS and npm..."
    sudo DEBIAN_FRONTEND=noninteractive apt-get install -y nodejs

    # Step 4: Verify Node.js and npm versions.
    echo "[4/4] Verifying Node.js and npm installation..."
    if ! command -v node >/dev/null 2>&1; then
        echo "ERROR: 'node' was not found on PATH after installation." >&2
        exit 1
    fi
    echo "Verified 'node' at $(command -v node):"
    node -v
    if ! command -v npm >/dev/null 2>&1; then
        echo "ERROR: 'npm' was not found on PATH after installation." >&2
        exit 1
    fi
    echo "Verified 'npm' at $(command -v npm):"
    npm -v

    echo ""
    echo "======================================"
    echo " Node.js / npm installation completed!"
    echo "======================================"
}


# ----------------------------------------------------------
# Function 2: Uninstall Node.js LTS and npm
# ----------------------------------------------------------
uninstall_npm() {

    echo ""
    echo "======================================"
    echo "    NODE.JS / NPM UNINSTALLATION"
    echo "======================================"

    # Step 1: Purge nodejs and npm packages if installed.
    echo "[1/4] Removing nodejs and npm packages..."
    local pkgs=(nodejs npm)
    local installed=()
    local pkg
    for pkg in "${pkgs[@]}"; do
        if dpkg -s "$pkg" >/dev/null 2>&1; then
            installed+=("$pkg")
        fi
    done
    if [[ "${#installed[@]}" -gt 0 ]]; then
        sudo DEBIAN_FRONTEND=noninteractive apt-get purge -y "${installed[@]}"
        sudo DEBIAN_FRONTEND=noninteractive apt-get autoremove -y --purge
    fi

    # Step 2: Remove NodeSource repository and keyring files.
    echo "[2/4] Removing NodeSource repository files..."
    sudo rm -f \
        /etc/apt/sources.list.d/nodesource.list \
        /etc/apt/sources.list.d/nodesource.sources \
        /etc/apt/keyrings/nodesource.gpg \
        /usr/share/keyrings/nodesource.gpg \
        /usr/share/keyrings/nodesource-archive-keyring.gpg \
        /etc/apt/trusted.gpg.d/nodesource.gpg

    # Step 3: Refresh APT package index.
    echo "[3/4] Updating package repositories..."
    sudo apt-get update

    # Step 4: Verify that npm and node have been removed.
    echo "[4/4] Verifying Node.js and npm removal..."
    if command -v npm >/dev/null 2>&1; then
        echo "ERROR: 'npm' is still present at $(command -v npm)." >&2
        exit 1
    fi
    if command -v node >/dev/null 2>&1; then
        echo "ERROR: 'node' is still present at $(command -v node)." >&2
        exit 1
    fi
    echo "Verified 'npm' and 'node' are removed."

    echo ""
    echo "======================================"
    echo " Node.js / npm uninstallation completed!"
    echo "======================================"
}


# ----------------------------------------------------------
# Optional Non-Interactive CLI Support
# ----------------------------------------------------------
if [[ $# -gt 0 ]]; then
    case "$1" in
        install)
            install_npm
            exit 0
            ;;
        uninstall)
            uninstall_npm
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
    echo "      NODE.JS / NPM MANAGEMENT"
    echo "======================================"
    echo "1. Install Node.js and npm"
    echo "2. Uninstall Node.js and npm"
    echo "3. Exit"
    echo "======================================"

    # Read the user's choice.
    read -r -p "Enter your choice [1-3]: " choice

    # Execute the corresponding function based on user input.
    case "$choice" in

        # Option 1: Call the installation function.
        1)
            install_npm
            ;;

        # Option 2: Call the uninstallation function.
        2)
            uninstall_npm
            ;;

        # Option 3: Exit the script successfully.
        3)
            echo "Exiting Node.js / npm Management Script..."
            exit 0
            ;;

        # Handle invalid menu selections.
        *)
            echo "Invalid choice! Please select 1, 2 or 3."
            ;;

    esac

done
