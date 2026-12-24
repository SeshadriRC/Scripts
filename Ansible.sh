
#!/bin/bash

# ==========================================================
# Script Name : ansible.sh
# Description : Install or Uninstall Ansible on Ubuntu
# Environment : Ubuntu 24.04 (WSL2)
# ==========================================================

# Exit immediately if any command fails.
set -e


# ----------------------------------------------------------
# Function 1: Install Ansible
# ----------------------------------------------------------
install_ansible() {

    echo ""
    echo "======================================"
    echo "       ANSIBLE INSTALLATION"
    echo "======================================"

    # Step 1: Update the local APT package index.
    # This fetches the latest available package information.
    echo "[1/4] Updating package repositories..."
    sudo apt update

    # Step 2: Install prerequisite packages.
    # software-properties-common provides repository management tools.
    echo "[2/4] Installing prerequisites..."
    sudo apt install -y software-properties-common

    # Step 3: Install Ansible using the Ubuntu package manager.
    # The -y option automatically confirms installation.
    echo "[3/4] Installing Ansible..."
    sudo apt install -y ansible

    # Step 4: Verify that Ansible is installed successfully.
    # Displays Ansible version and Python interpreter information.
    echo "[4/4] Verifying Ansible installation..."
    ansible --version

    echo ""
    echo "======================================"
    echo " Ansible installation completed!"
    echo "======================================"
}


# ----------------------------------------------------------
# Function 2: Uninstall Ansible
# ----------------------------------------------------------
uninstall_ansible() {

    echo ""
    echo "======================================"
    echo "       ANSIBLE UNINSTALLATION"
    echo "======================================"

    # Step 1: Remove the Ansible package.
    # The -y option automatically confirms removal.
    echo "[1/3] Removing Ansible..."
    sudo apt remove -y ansible

    # Step 2: Remove unused dependencies.
    # Removes packages that were installed as dependencies
    # and are no longer required by other installed packages.
    echo "[2/3] Removing unused dependencies..."
    sudo apt autoremove -y

    # Step 3: Clean downloaded package files from APT cache.
    echo "[3/3] Cleaning package cache..."
    sudo apt clean

    echo ""
    echo "======================================"
    echo " Ansible uninstallation completed!"
    echo "======================================"
}


# ----------------------------------------------------------
# Main Menu
# ----------------------------------------------------------

# Keep displaying the menu until the user chooses Exit.
while true
do

    # Display available operations.
    echo ""
    echo "======================================"
    echo "         ANSIBLE MANAGEMENT"
    echo "======================================"
    echo "1. Install Ansible"
    echo "2. Uninstall Ansible"
    echo "3. Exit"
    echo "======================================"

    # Read the user's choice.
    read -p "Enter your choice [1-3]: " choice

    # Execute the corresponding function based on user input.
    case $choice in

        # Option 1: Call the installation function.
        1)
            install_ansible
            ;;

        # Option 2: Call the uninstallation function.
        2)
            uninstall_ansible
            ;;

        # Option 3: Exit the script successfully.
        3)
            echo "Exiting Ansible Management Script..."
            exit 0
            ;;

        # Handle invalid menu selections.
        *)
            echo "Invalid choice! Please select 1, 2 or 3."
            ;;

    esac

done
