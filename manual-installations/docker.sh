#!/bin/bash

# ==========================================================
# Script Name : docker.sh
# Description : Install or Uninstall Docker Engine on Ubuntu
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

service_exists() {
    local unit="$1"
    local output
    output="$(systemctl list-unit-files "$unit" 2>/dev/null || true)"
    grep -q "^${unit}" <<< "$output"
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
# Function 1: Install Docker
# ----------------------------------------------------------
install_docker() {

    echo ""
    echo "======================================"
    echo "        DOCKER INSTALLATION"
    echo "======================================"

    # Step 1: Verify OS and remove conflicting distro packages if present.
    echo "[1/5] Checking OS and removing conflicting packages..."
    require_ubuntu
    local conflicts=(
        docker.io docker-doc docker-compose docker-compose-v2
        docker-buildx podman-docker containerd runc
    )
    local to_remove=()
    local pkg
    for pkg in "${conflicts[@]}"; do
        if dpkg -s "$pkg" >/dev/null 2>&1; then
            to_remove+=("$pkg")
        fi
    done
    if [[ "${#to_remove[@]}" -gt 0 ]]; then
        sudo DEBIAN_FRONTEND=noninteractive apt-get remove -y "${to_remove[@]}"
    fi

    # Step 2: Configure the official Docker APT repository.
    echo "[2/5] Configuring official Docker APT repository..."
    setup_docker_apt_repo

    # Step 3: Install Docker Engine, CLI, containerd, and Buildx plugin.
    echo "[3/5] Installing Docker Engine..."
    sudo DEBIAN_FRONTEND=noninteractive apt-get install -y \
        docker-ce docker-ce-cli containerd.io docker-buildx-plugin

    # Step 4: Enable Docker service and add current user to docker group.
    echo "[4/5] Enabling Docker service and configuring group access..."
    sudo systemctl enable --now docker
    local target_user="${SUDO_USER:-${USER:-}}"
    if [[ -n "$target_user" && "$target_user" != "root" ]] && id "$target_user" >/dev/null 2>&1; then
        sudo usermod -aG docker "$target_user"
        echo "Added user '${target_user}' to 'docker' group (log out and back in or run 'newgrp docker' to apply)."
    fi

    # Step 5: Verify Docker installation and service status.
    echo "[5/5] Verifying Docker installation..."
    if ! command -v docker >/dev/null 2>&1; then
        echo "ERROR: 'docker' was not found on PATH after installation." >&2
        exit 1
    fi
    echo "Verified 'docker' at $(command -v docker):"
    docker --version
    systemctl --no-pager is-active docker

    echo ""
    echo "======================================"
    echo " Docker installation completed!"
    echo "======================================"
}


# ----------------------------------------------------------
# Function 2: Uninstall Docker
# ----------------------------------------------------------
uninstall_docker() {

    echo ""
    echo "======================================"
    echo "       DOCKER UNINSTALLATION"
    echo "======================================"

    # Step 1: Stop and disable Docker and containerd services.
    echo "[1/6] Stopping and disabling Docker services..."
    local unit
    for unit in docker.service docker.socket containerd.service; do
        if service_exists "$unit"; then
            sudo systemctl stop "$unit" || true
            sudo systemctl disable "$unit" || true
        fi
    done

    # Step 2: Purge Docker packages and unused dependencies.
    echo "[2/6] Removing Docker packages..."
    local pkgs=(
        docker-ce docker-ce-cli containerd.io
        docker-buildx-plugin docker-ce-rootless-extras
    )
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

    # Step 3: Remove Docker data and configuration directories.
    echo "[3/6] Removing Docker data and config directories..."
    sudo rm -rf /var/lib/docker /var/lib/containerd /etc/docker

    # Step 4: Remove the docker group if it exists.
    echo "[4/6] Removing docker group..."
    if getent group docker >/dev/null 2>&1; then
        sudo groupdel docker || true
    fi

    # Step 5: Remove Docker APT repository if no other Docker packages remain.
    echo "[5/6] Removing Docker APT repository if unused..."
    remove_docker_apt_repo_if_unused

    # Step 6: Verify that Docker has been removed.
    echo "[6/6] Verifying Docker removal..."
    if command -v docker >/dev/null 2>&1; then
        echo "ERROR: 'docker' is still present at $(command -v docker)." >&2
        exit 1
    fi
    echo "Verified 'docker' is removed."

    echo ""
    echo "======================================"
    echo " Docker uninstallation completed!"
    echo "======================================"
}


# ----------------------------------------------------------
# Optional Non-Interactive CLI Support
# ----------------------------------------------------------
if [[ $# -gt 0 ]]; then
    case "$1" in
        install)
            install_docker
            exit 0
            ;;
        uninstall)
            uninstall_docker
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
    echo "         DOCKER MANAGEMENT"
    echo "======================================"
    echo "1. Install Docker"
    echo "2. Uninstall Docker"
    echo "3. Exit"
    echo "======================================"

    # Read the user's choice.
    read -r -p "Enter your choice [1-3]: " choice

    # Execute the corresponding function based on user input.
    case "$choice" in

        # Option 1: Call the installation function.
        1)
            install_docker
            ;;

        # Option 2: Call the uninstallation function.
        2)
            uninstall_docker
            ;;

        # Option 3: Exit the script successfully.
        3)
            echo "Exiting Docker Management Script..."
            exit 0
            ;;

        # Handle invalid menu selections.
        *)
            echo "Invalid choice! Please select 1, 2 or 3."
            ;;

    esac

done
