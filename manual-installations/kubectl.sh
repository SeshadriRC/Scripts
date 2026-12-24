#!/bin/bash

# ==========================================================
# Script Name : kubectl.sh
# Description : Install or Uninstall kubectl on Ubuntu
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
# Function 1: Install kubectl
# ----------------------------------------------------------
install_kubectl() {

    echo ""
    echo "======================================"
    echo "       KUBECTL INSTALLATION"
    echo "======================================"

    # Step 1: Verify the OS and detect CPU architecture.
    echo "[1/5] Checking operating system and architecture..."
    require_ubuntu
    detect_arch

    # Step 2: Install required download tools.
    echo "[2/5] Installing prerequisites..."
    ensure_apt_packages curl ca-certificates

    # Step 3: Fetch latest stable version and download kubectl + checksum.
    echo "[3/5] Downloading latest stable kubectl (${ARCH_GO})..."
    TMP_DIR="$(mktemp -d)"
    local version
    version="$(curl -fsSL https://dl.k8s.io/release/stable.txt)"
    local base_url="https://dl.k8s.io/release/${version}/bin/linux/${ARCH_GO}"
    curl -fsSL "${base_url}/kubectl" -o "${TMP_DIR}/kubectl"
    curl -fsSL "${base_url}/kubectl.sha256" -o "${TMP_DIR}/kubectl.sha256"

    # Step 4: Verify SHA-256 checksum.
    echo "[4/5] Verifying kubectl ${version} checksum..."
    (
        cd "$TMP_DIR"
        echo "$(cat kubectl.sha256)  kubectl" | sha256sum --check
    )

    # Step 5: Install kubectl binary and verify client version.
    echo "[5/5] Installing and verifying kubectl..."
    sudo install -o root -g root -m 0755 "${TMP_DIR}/kubectl" /usr/local/bin/kubectl
    cleanup
    if ! command -v kubectl >/dev/null 2>&1; then
        echo "ERROR: 'kubectl' was not found on PATH after installation." >&2
        exit 1
    fi
    echo "Verified 'kubectl' at $(command -v kubectl):"
    kubectl version --client

    echo ""
    echo "======================================"
    echo " kubectl installation completed!"
    echo "======================================"
}


# ----------------------------------------------------------
# Function 2: Uninstall kubectl
# ----------------------------------------------------------
uninstall_kubectl() {

    echo ""
    echo "======================================"
    echo "      KUBECTL UNINSTALLATION"
    echo "======================================"

    # Step 1: Remove the kubectl binary.
    echo "[1/3] Removing kubectl binary..."
    sudo rm -f /usr/local/bin/kubectl

    # Step 2: Purge distro kubectl package if installed.
    echo "[2/3] Removing apt kubectl package if present..."
    if dpkg -s kubectl >/dev/null 2>&1; then
        sudo DEBIAN_FRONTEND=noninteractive apt-get purge -y kubectl
        sudo DEBIAN_FRONTEND=noninteractive apt-get autoremove -y --purge
    fi

    # Step 3: Verify that kubectl has been removed.
    echo "[3/3] Verifying kubectl removal..."
    if command -v kubectl >/dev/null 2>&1; then
        echo "ERROR: 'kubectl' is still present at $(command -v kubectl)." >&2
        exit 1
    fi
    echo "Verified 'kubectl' is removed."
    echo "Note: User kubeconfig (~/.kube) was preserved."

    echo ""
    echo "======================================"
    echo " kubectl uninstallation completed!"
    echo "======================================"
}


# ----------------------------------------------------------
# Optional Non-Interactive CLI Support
# ----------------------------------------------------------
if [[ $# -gt 0 ]]; then
    case "$1" in
        install)
            install_kubectl
            exit 0
            ;;
        uninstall)
            uninstall_kubectl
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
    echo "        KUBECTL MANAGEMENT"
    echo "======================================"
    echo "1. Install kubectl"
    echo "2. Uninstall kubectl"
    echo "3. Exit"
    echo "======================================"

    # Read the user's choice.
    read -r -p "Enter your choice [1-3]: " choice

    # Execute the corresponding function based on user input.
    case "$choice" in

        # Option 1: Call the installation function.
        1)
            install_kubectl
            ;;

        # Option 2: Call the uninstallation function.
        2)
            uninstall_kubectl
            ;;

        # Option 3: Exit the script successfully.
        3)
            echo "Exiting kubectl Management Script..."
            exit 0
            ;;

        # Handle invalid menu selections.
        *)
            echo "Invalid choice! Please select 1, 2 or 3."
            ;;

    esac

done
