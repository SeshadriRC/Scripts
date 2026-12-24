#!/bin/bash

# ==========================================================
# Script Name : helm.sh
# Description : Install or Uninstall Helm v3 on Ubuntu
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
# Function 1: Install Helm
# ----------------------------------------------------------
install_helm() {

    echo ""
    echo "======================================"
    echo "         HELM INSTALLATION"
    echo "======================================"

    # Step 1: Verify the OS and install prerequisites.
    echo "[1/4] Checking OS and installing prerequisites..."
    require_ubuntu
    ensure_apt_packages curl tar gzip ca-certificates

    # Step 2: Download the official Helm v3 installer script.
    echo "[2/4] Downloading official Helm v3 installer..."
    TMP_DIR="$(mktemp -d)"
    curl -fsSL https://raw.githubusercontent.com/helm/helm/main/scripts/get-helm-3 -o "${TMP_DIR}/get_helm.sh"
    chmod 0700 "${TMP_DIR}/get_helm.sh"

    # Step 3: Run the Helm v3 installer.
    echo "[3/4] Installing Helm v3..."
    sudo "${TMP_DIR}/get_helm.sh"
    cleanup

    # Step 4: Verify that Helm is installed successfully.
    echo "[4/4] Verifying Helm installation..."
    if ! command -v helm >/dev/null 2>&1; then
        echo "ERROR: 'helm' was not found on PATH after installation." >&2
        exit 1
    fi
    echo "Verified 'helm' at $(command -v helm):"
    helm version

    echo ""
    echo "======================================"
    echo " Helm installation completed!"
    echo "======================================"
}


# ----------------------------------------------------------
# Function 2: Uninstall Helm
# ----------------------------------------------------------
uninstall_helm() {

    echo ""
    echo "======================================"
    echo "        HELM UNINSTALLATION"
    echo "======================================"

    # Step 1: Remove the Helm binary.
    echo "[1/3] Removing Helm binary..."
    sudo rm -f /usr/local/bin/helm

    # Step 2: Purge distro helm package if installed.
    echo "[2/3] Removing apt helm package if present..."
    if dpkg -s helm >/dev/null 2>&1; then
        sudo DEBIAN_FRONTEND=noninteractive apt-get purge -y helm
        sudo DEBIAN_FRONTEND=noninteractive apt-get autoremove -y --purge
    fi

    # Step 3: Verify that Helm has been removed.
    echo "[3/3] Verifying Helm removal..."
    if command -v helm >/dev/null 2>&1; then
        echo "ERROR: 'helm' is still present at $(command -v helm)." >&2
        exit 1
    fi
    echo "Verified 'helm' is removed."
    echo "Note: User Helm config/cache (~/.config/helm, ~/.cache/helm) was preserved."

    echo ""
    echo "======================================"
    echo " Helm uninstallation completed!"
    echo "======================================"
}


# ----------------------------------------------------------
# Optional Non-Interactive CLI Support
# ----------------------------------------------------------
if [[ $# -gt 0 ]]; then
    case "$1" in
        install)
            install_helm
            exit 0
            ;;
        uninstall)
            uninstall_helm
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
    echo "          HELM MANAGEMENT"
    echo "======================================"
    echo "1. Install Helm"
    echo "2. Uninstall Helm"
    echo "3. Exit"
    echo "======================================"

    # Read the user's choice.
    read -r -p "Enter your choice [1-3]: " choice

    # Execute the corresponding function based on user input.
    case "$choice" in

        # Option 1: Call the installation function.
        1)
            install_helm
            ;;

        # Option 2: Call the uninstallation function.
        2)
            uninstall_helm
            ;;

        # Option 3: Exit the script successfully.
        3)
            echo "Exiting Helm Management Script..."
            exit 0
            ;;

        # Handle invalid menu selections.
        *)
            echo "Invalid choice! Please select 1, 2 or 3."
            ;;

    esac

done
