#!/bin/bash

# ==========================================================
# Script Name : terraform.sh
# Description : Install or Uninstall Terraform on Ubuntu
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


# ----------------------------------------------------------
# Function 1: Install Terraform
# ----------------------------------------------------------
install_terraform() {

    echo ""
    echo "======================================"
    echo "      TERRAFORM INSTALLATION"
    echo "======================================"

    # Step 1: Verify the host OS is Ubuntu and install prerequisites.
    echo "[1/4] Checking OS and installing prerequisites..."
    require_ubuntu
    ensure_apt_packages wget gnupg ca-certificates

    # Step 2: Add the official HashiCorp GPG key and APT repository.
    echo "[2/4] Configuring official HashiCorp APT repository..."
    sudo install -d -m 0755 /usr/share/keyrings
    wget -qO- https://apt.releases.hashicorp.com/gpg \
        | sudo gpg --yes --dearmor -o /usr/share/keyrings/hashicorp-archive-keyring.gpg
    sudo chmod 0644 /usr/share/keyrings/hashicorp-archive-keyring.gpg

    local codename="${UBUNTU_CODENAME:-${VERSION_CODENAME:-}}"
    if [[ -z "$codename" ]] && command -v lsb_release >/dev/null 2>&1; then
        codename="$(lsb_release -cs)"
    fi
    if [[ -z "$codename" ]]; then
        echo "ERROR: Could not determine Ubuntu codename from /etc/os-release." >&2
        exit 1
    fi

    sudo tee /etc/apt/sources.list.d/hashicorp.list >/dev/null <<EOF
deb [arch=$(dpkg --print-architecture) signed-by=/usr/share/keyrings/hashicorp-archive-keyring.gpg] https://apt.releases.hashicorp.com ${codename} main
EOF

    # Step 3: Refresh package index and install Terraform.
    echo "[3/4] Installing Terraform..."
    sudo apt-get update
    sudo DEBIAN_FRONTEND=noninteractive apt-get install -y terraform

    # Step 4: Verify that Terraform is installed successfully.
    echo "[4/4] Verifying Terraform installation..."
    if ! command -v terraform >/dev/null 2>&1; then
        echo "ERROR: 'terraform' was not found on PATH after installation." >&2
        exit 1
    fi
    echo "Verified 'terraform' at $(command -v terraform):"
    terraform version

    echo ""
    echo "======================================"
    echo " Terraform installation completed!"
    echo "======================================"
}


# ----------------------------------------------------------
# Function 2: Uninstall Terraform
# ----------------------------------------------------------
uninstall_terraform() {

    echo ""
    echo "======================================"
    echo "     TERRAFORM UNINSTALLATION"
    echo "======================================"

    # Step 1: Purge the Terraform package and unused dependencies.
    echo "[1/4] Removing Terraform package and unused dependencies..."
    if dpkg -s terraform >/dev/null 2>&1; then
        sudo DEBIAN_FRONTEND=noninteractive apt-get purge -y terraform
        sudo DEBIAN_FRONTEND=noninteractive apt-get autoremove -y --purge
    fi

    # Step 2: Remove HashiCorp APT repository and keyring.
    echo "[2/4] Removing HashiCorp APT repository and keyring..."
    sudo rm -f /etc/apt/sources.list.d/hashicorp.list /usr/share/keyrings/hashicorp-archive-keyring.gpg

    # Step 3: Refresh APT package index.
    echo "[3/4] Updating package repositories..."
    sudo apt-get update

    # Step 4: Verify that Terraform has been removed.
    echo "[4/4] Verifying Terraform removal..."
    if command -v terraform >/dev/null 2>&1; then
        echo "ERROR: 'terraform' is still present at $(command -v terraform)." >&2
        exit 1
    fi
    echo "Verified 'terraform' is removed."
    echo "Note: User Terraform config/plugins (~/.terraform.d, ~/.terraformrc) were preserved."

    echo ""
    echo "======================================"
    echo " Terraform uninstallation completed!"
    echo "======================================"
}


# ----------------------------------------------------------
# Optional Non-Interactive CLI Support
# ----------------------------------------------------------
if [[ $# -gt 0 ]]; then
    case "$1" in
        install)
            install_terraform
            exit 0
            ;;
        uninstall)
            uninstall_terraform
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
    echo "       TERRAFORM MANAGEMENT"
    echo "======================================"
    echo "1. Install Terraform"
    echo "2. Uninstall Terraform"
    echo "3. Exit"
    echo "======================================"

    # Read the user's choice.
    read -r -p "Enter your choice [1-3]: " choice

    # Execute the corresponding function based on user input.
    case "$choice" in

        # Option 1: Call the installation function.
        1)
            install_terraform
            ;;

        # Option 2: Call the uninstallation function.
        2)
            uninstall_terraform
            ;;

        # Option 3: Exit the script successfully.
        3)
            echo "Exiting Terraform Management Script..."
            exit 0
            ;;

        # Handle invalid menu selections.
        *)
            echo "Invalid choice! Please select 1, 2 or 3."
            ;;

    esac

done
