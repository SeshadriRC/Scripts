#!/bin/bash

# ==========================================================
# Script Name : docker-compose.sh
# Description : Install or Uninstall Docker Compose v2 Plugin
# Environment : Ubuntu 24.04 (WSL2)
# ==========================================================

# Exit on error, undefined variable, or failed pipeline.
set -euo pipefail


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

setup_docker_apt_repo() {
    ensure_apt_packages ca-certificates curl gnupg

    sudo install -m 0755 -d /etc/apt/keyrings
    sudo curl -fsSL https://download.docker.com/linux/ubuntu/gpg -o /etc/apt/keyrings/docker.asc
    sudo chmod a+r /etc/apt/keyrings/docker.asc

    local codename="${UBUNTU_CODENAME:-${VERSION_CODENAME:-}}"
    if [[ -z "$codename" ]]; then
        echo "ERROR: Could not determine Ubuntu codename from /etc/os-release." >&2
        exit 1
    fi

    sudo rm -f /etc/apt/sources.list.d/docker.sources
    sudo tee /etc/apt/sources.list.d/docker.list >/dev/null <<EOF
deb [arch=$(dpkg --print-architecture) signed-by=/etc/apt/keyrings/docker.asc] https://download.docker.com/linux/ubuntu ${codename} stable
EOF
    sudo apt-get update
}

remove_docker_apt_repo_if_unused() {
    local pkg
    for pkg in docker-ce docker-ce-cli containerd.io docker-buildx-plugin docker-compose-plugin; do
        if dpkg -s "$pkg" >/dev/null 2>&1; then
            return 0
        fi
    done

    sudo rm -f /etc/apt/sources.list.d/docker.list /etc/apt/sources.list.d/docker.sources
    sudo rm -f /etc/apt/keyrings/docker.asc /etc/apt/keyrings/docker.gpg
    sudo apt-get update
}


# ----------------------------------------------------------
# Function 1: Install Docker Compose
# ----------------------------------------------------------
install_docker_compose() {

    echo ""
    echo "======================================"
    echo "    DOCKER COMPOSE INSTALLATION"
    echo "======================================"

    # Step 1: Verify the host OS is Ubuntu.
    echo "[1/4] Checking operating system..."
    require_ubuntu

    # Step 2: Configure the official Docker APT repository.
    echo "[2/4] Configuring official Docker APT repository..."
    setup_docker_apt_repo

    # Step 3: Install the Docker Compose v2 CLI plugin.
    echo "[3/4] Installing docker-compose-plugin..."
    sudo DEBIAN_FRONTEND=noninteractive apt-get install -y docker-compose-plugin

    # Step 4: Verify that Docker Compose v2 is available.
    echo "[4/4] Verifying Docker Compose installation..."
    if command -v docker >/dev/null 2>&1; then
        echo "Verified 'docker compose':"
        docker compose version
    elif [[ -x /usr/libexec/docker/cli-plugins/docker-compose ]]; then
        echo "Verified Docker Compose plugin binary:"
        /usr/libexec/docker/cli-plugins/docker-compose version
    else
        echo "ERROR: Docker Compose plugin binary not found after installation." >&2
        exit 1
    fi

    echo ""
    echo "======================================"
    echo " Docker Compose installation completed!"
    echo "======================================"
}


# ----------------------------------------------------------
# Function 2: Uninstall Docker Compose
# ----------------------------------------------------------
uninstall_docker_compose() {

    echo ""
    echo "======================================"
    echo "   DOCKER COMPOSE UNINSTALLATION"
    echo "======================================"

    # Step 1: Purge Docker Compose packages if installed.
    echo "[1/4] Removing Docker Compose packages..."
    local pkgs=(docker-compose-plugin docker-compose docker-compose-v2)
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

    # Step 2: Remove any standalone Compose binaries.
    echo "[2/4] Removing Docker Compose binaries..."
    sudo rm -f /usr/local/bin/docker-compose /usr/libexec/docker/cli-plugins/docker-compose

    # Step 3: Remove Docker APT repository if no other Docker packages remain.
    echo "[3/4] Removing Docker APT repository if unused..."
    remove_docker_apt_repo_if_unused

    # Step 4: Verify that Docker Compose plugin has been removed.
    echo "[4/4] Verifying Docker Compose removal..."
    if dpkg -s docker-compose-plugin >/dev/null 2>&1; then
        echo "ERROR: docker-compose-plugin is still installed." >&2
        exit 1
    fi
    echo "Verified Docker Compose plugin is removed."

    echo ""
    echo "======================================"
    echo " Docker Compose uninstallation completed!"
    echo "======================================"
}


# ----------------------------------------------------------
# Optional Non-Interactive CLI Support
# ----------------------------------------------------------
if [[ $# -gt 0 ]]; then
    case "$1" in
        install)
            install_docker_compose
            exit 0
            ;;
        uninstall)
            uninstall_docker_compose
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
    echo "     DOCKER COMPOSE MANAGEMENT"
    echo "======================================"
    echo "1. Install Docker Compose"
    echo "2. Uninstall Docker Compose"
    echo "3. Exit"
    echo "======================================"

    # Read the user's choice.
    read -r -p "Enter your choice [1-3]: " choice

    # Execute the corresponding function based on user input.
    case "$choice" in

        # Option 1: Call the installation function.
        1)
            install_docker_compose
            ;;

        # Option 2: Call the uninstallation function.
        2)
            uninstall_docker_compose
            ;;

        # Option 3: Exit the script successfully.
        3)
            echo "Exiting Docker Compose Management Script..."
            exit 0
            ;;

        # Handle invalid menu selections.
        *)
            echo "Invalid choice! Please select 1, 2 or 3."
            ;;

    esac

done
