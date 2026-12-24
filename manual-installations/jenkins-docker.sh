#!/bin/bash

# ==========================================================
# Script Name : jenkins-docker.sh
# Description : Grant or Revoke Docker Access for Jenkins
# Environment : Ubuntu 24.04 (WSL2)
# ==========================================================

# Exit on error, undefined variable, or failed pipeline.
set -euo pipefail


# ----------------------------------------------------------
# Helper Functions
# ----------------------------------------------------------
service_exists() {
    local unit="$1"
    local output
    output="$(systemctl list-unit-files "$unit" 2>/dev/null || true)"
    grep -q "^${unit}" <<< "$output"
}

user_in_docker_group() {
    local groups_list
    groups_list="$(id -nG jenkins 2>/dev/null || true)"
    tr ' ' '\n' <<< "$groups_list" | grep -qx docker
}

restart_jenkins_if_present() {
    if service_exists jenkins.service; then
        if systemctl is-enabled --quiet jenkins 2>/dev/null || systemctl is-active --quiet jenkins 2>/dev/null; then
            echo "Restarting Jenkins service..."
            sudo systemctl restart jenkins
            local attempt
            for attempt in {1..30}; do
                if systemctl is-active --quiet jenkins; then
                    break
                fi
                sleep 2
            done
            if ! systemctl is-active --quiet jenkins; then
                echo "ERROR: Jenkins did not become active after restart. Check: journalctl -u jenkins" >&2
                exit 1
            fi
        fi
    fi
}


# ----------------------------------------------------------
# Function 1: Configure Jenkins Docker Access
# ----------------------------------------------------------
install_jenkins_docker() {

    echo ""
    echo "======================================"
    echo "   JENKINS DOCKER ACCESS SETUP"
    echo "======================================"

    # Step 1: Verify Jenkins user, Docker CLI, and docker group exist.
    echo "[1/5] Checking Jenkins and Docker prerequisites..."
    if ! id -u jenkins >/dev/null 2>&1; then
        echo "ERROR: User 'jenkins' does not exist. Install Jenkins first (./Jenkins.sh)." >&2
        exit 1
    fi
    if ! command -v docker >/dev/null 2>&1 || ! getent group docker >/dev/null 2>&1; then
        echo "ERROR: Docker or 'docker' group not found. Install Docker first (./docker.sh)." >&2
        exit 1
    fi

    # Step 2: Add jenkins user to the docker group.
    echo "[2/5] Adding 'jenkins' user to 'docker' group..."
    sudo usermod -aG docker jenkins

    # Step 3: Ensure Docker daemon is running and socket permissions are valid.
    echo "[3/5] Ensuring Docker service and socket permissions..."
    sudo systemctl enable --now docker
    if [[ -S /var/run/docker.sock ]]; then
        sudo chgrp docker /var/run/docker.sock
        sudo chmod g+rw /var/run/docker.sock
    fi

    # Step 4: Restart Jenkins so it picks up the new group membership.
    echo "[4/5] Restarting Jenkins service if running..."
    restart_jenkins_if_present

    # Step 5: Verify jenkins user can communicate with Docker daemon.
    echo "[5/5] Verifying Docker access for 'jenkins' user..."
    if ! user_in_docker_group; then
        echo "ERROR: Failed to add 'jenkins' user to 'docker' group." >&2
        exit 1
    fi
    sudo su -s /bin/bash jenkins -c "docker info >/dev/null"
    echo "Verified: 'jenkins' user can access the Docker daemon."

    echo ""
    echo "======================================"
    echo " Jenkins Docker setup completed!"
    echo "======================================"
}


# ----------------------------------------------------------
# Function 2: Remove Jenkins Docker Access
# ----------------------------------------------------------
uninstall_jenkins_docker() {

    echo ""
    echo "======================================"
    echo "  JENKINS DOCKER ACCESS REMOVAL"
    echo "======================================"

    # Step 1: Remove jenkins user from the docker group if present.
    echo "[1/3] Removing 'jenkins' user from 'docker' group..."
    if id -u jenkins >/dev/null 2>&1 && getent group docker >/dev/null 2>&1; then
        if user_in_docker_group; then
            sudo gpasswd -d jenkins docker
            echo "Removed 'jenkins' user from 'docker' group."
        else
            echo "'jenkins' user is not a member of 'docker' group."
        fi
    else
        echo "Nothing to remove ('jenkins' user or 'docker' group does not exist)."
    fi

    # Step 2: Restart Jenkins to drop the docker group from its active process.
    echo "[2/3] Restarting Jenkins service if running..."
    restart_jenkins_if_present

    # Step 3: Verify jenkins user is no longer in the docker group.
    echo "[3/3] Verifying Docker access removal..."
    if id -u jenkins >/dev/null 2>&1 && user_in_docker_group; then
        echo "ERROR: 'jenkins' user is still in 'docker' group." >&2
        exit 1
    fi
    echo "Verified: Docker access for 'jenkins' is removed."

    echo ""
    echo "======================================"
    echo " Jenkins Docker removal completed!"
    echo "======================================"
}


# ----------------------------------------------------------
# Optional Non-Interactive CLI Support
# ----------------------------------------------------------
if [[ $# -gt 0 ]]; then
    case "$1" in
        install)
            install_jenkins_docker
            exit 0
            ;;
        uninstall)
            uninstall_jenkins_docker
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
    echo "    JENKINS DOCKER MANAGEMENT"
    echo "======================================"
    echo "1. Enable Docker Access for Jenkins"
    echo "2. Remove Docker Access for Jenkins"
    echo "3. Exit"
    echo "======================================"

    # Read the user's choice.
    read -r -p "Enter your choice [1-3]: " choice

    # Execute the corresponding function based on user input.
    case "$choice" in

        # Option 1: Call the setup function.
        1)
            install_jenkins_docker
            ;;

        # Option 2: Call the removal function.
        2)
            uninstall_jenkins_docker
            ;;

        # Option 3: Exit the script successfully.
        3)
            echo "Exiting Jenkins Docker Management Script..."
            exit 0
            ;;

        # Handle invalid menu selections.
        *)
            echo "Invalid choice! Please select 1, 2 or 3."
            ;;

    esac

done
