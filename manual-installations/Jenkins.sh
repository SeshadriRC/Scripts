#!/bin/bash

# ==========================================================
# Script Name : Jenkins.sh
# Description : Install or Uninstall Jenkins LTS on Ubuntu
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

service_exists() {
    local unit="$1"
    local output
    output="$(systemctl list-unit-files "$unit" 2>/dev/null || true)"
    grep -q "^${unit}" <<< "$output"
}


# ----------------------------------------------------------
# Function 1: Install Jenkins
# ----------------------------------------------------------
install_jenkins() {

    echo ""
    echo "======================================"
    echo "        JENKINS INSTALLATION"
    echo "======================================"

    # Step 1: Verify the host OS is Ubuntu.
    echo "[1/7] Checking operating system..."
    require_ubuntu

    # Step 2: Update package index and install Java 21 + prerequisites.
    echo "[2/7] Updating repositories and installing Java 21 prerequisites..."
    sudo apt-get update
    sudo DEBIAN_FRONTEND=noninteractive apt-get install -y \
        fontconfig openjdk-21-jre curl wget ca-certificates
    java -version

    # Step 3: Add the official Jenkins LTS Debian repository and signing key.
    echo "[3/7] Configuring official Jenkins APT repository..."
    sudo install -d -m 0755 /etc/apt/keyrings
    sudo wget -qO /etc/apt/keyrings/jenkins-keyring.asc \
        https://pkg.jenkins.io/debian-stable/jenkins.io-2026.key
    sudo chmod 0644 /etc/apt/keyrings/jenkins-keyring.asc
    sudo tee /etc/apt/sources.list.d/jenkins.list >/dev/null <<'EOF'
deb [signed-by=/etc/apt/keyrings/jenkins-keyring.asc] https://pkg.jenkins.io/debian-stable binary/
EOF

    # Step 4: Refresh repositories and install Jenkins.
    echo "[4/7] Installing Jenkins..."
    sudo apt-get update
    sudo DEBIAN_FRONTEND=noninteractive apt-get install -y jenkins

    # Step 5: Enable and restart the Jenkins service.
    echo "[5/7] Enabling and starting Jenkins service..."
    sudo systemctl enable jenkins
    sudo systemctl restart jenkins

    # Step 6: Wait for Jenkins service to become active.
    echo "[6/7] Waiting for Jenkins service to become active..."
    local attempt
    for attempt in {1..30}; do
        if systemctl is-active --quiet jenkins; then
            break
        fi
        sleep 2
    done

    # Step 7: Verify service status and display initial admin password.
    echo "[7/7] Verifying Jenkins installation..."
    sudo systemctl --no-pager --full status jenkins
    if ! systemctl is-active --quiet jenkins; then
        echo "ERROR: Jenkins did not become active. Check: journalctl -u jenkins" >&2
        exit 1
    fi

    echo "Jenkins is running. Default web port: 8080"
    echo "Initial admin password:"
    if sudo test -r /var/lib/jenkins/secrets/initialAdminPassword; then
        sudo cat /var/lib/jenkins/secrets/initialAdminPassword
    else
        echo "Password file is not available yet; check again after Jenkins finishes starting."
    fi

    echo ""
    echo "======================================"
    echo " Jenkins installation completed!"
    echo "======================================"
}


# ----------------------------------------------------------
# Function 2: Uninstall Jenkins
# ----------------------------------------------------------
uninstall_jenkins() {

    echo ""
    echo "======================================"
    echo "       JENKINS UNINSTALLATION"
    echo "======================================"

    # Step 1: Stop and disable the Jenkins service if present.
    echo "[1/6] Stopping and disabling Jenkins service..."
    if service_exists jenkins.service; then
        sudo systemctl stop jenkins || true
        sudo systemctl disable jenkins || true
    fi

    # Step 2: Purge the Jenkins package and unused dependencies.
    echo "[2/6] Removing Jenkins package and unused dependencies..."
    if dpkg -s jenkins >/dev/null 2>&1; then
        sudo DEBIAN_FRONTEND=noninteractive apt-get purge -y jenkins
        sudo DEBIAN_FRONTEND=noninteractive apt-get autoremove -y --purge
    fi

    # Step 3: Remove Jenkins APT repository and signing key.
    echo "[3/6] Removing Jenkins APT repository and keyring..."
    sudo rm -f /etc/apt/sources.list.d/jenkins.list /etc/apt/keyrings/jenkins-keyring.asc

    # Step 4: Remove Jenkins data, cache, log, and default config directories.
    echo "[4/6] Removing Jenkins directories..."
    sudo rm -rf /var/lib/jenkins /var/cache/jenkins /var/log/jenkins /etc/default/jenkins

    # Step 5: Remove the jenkins system user and group if present.
    echo "[5/6] Removing jenkins user and group..."
    if id -u jenkins >/dev/null 2>&1; then
        sudo userdel -r jenkins 2>/dev/null || sudo userdel jenkins || true
    fi
    if getent group jenkins >/dev/null 2>&1; then
        sudo groupdel jenkins || true
    fi

    # Step 6: Refresh package index and verify removal.
    echo "[6/6] Updating repositories and verifying removal..."
    sudo apt-get update
    if dpkg -s jenkins >/dev/null 2>&1; then
        echo "ERROR: jenkins package is still installed." >&2
        exit 1
    fi
    echo "Verified Jenkins is removed."
    echo "Note: OpenJDK 21 (openjdk-21-jre) was preserved in case other tools depend on it."

    echo ""
    echo "======================================"
    echo " Jenkins uninstallation completed!"
    echo "======================================"
}


# ----------------------------------------------------------
# Optional Non-Interactive CLI Support
# ----------------------------------------------------------
if [[ $# -gt 0 ]]; then
    case "$1" in
        install)
            install_jenkins
            exit 0
            ;;
        uninstall)
            uninstall_jenkins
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
    echo "         JENKINS MANAGEMENT"
    echo "======================================"
    echo "1. Install Jenkins"
    echo "2. Uninstall Jenkins"
    echo "3. Exit"
    echo "======================================"

    # Read the user's choice.
    read -r -p "Enter your choice [1-3]: " choice

    # Execute the corresponding function based on user input.
    case "$choice" in

        # Option 1: Call the installation function.
        1)
            install_jenkins
            ;;

        # Option 2: Call the uninstallation function.
        2)
            uninstall_jenkins
            ;;

        # Option 3: Exit the script successfully.
        3)
            echo "Exiting Jenkins Management Script..."
            exit 0
            ;;

        # Handle invalid menu selections.
        *)
            echo "Invalid choice! Please select 1, 2 or 3."
            ;;

    esac

done
