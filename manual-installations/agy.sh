#!/bin/bash

# ==========================================================
# Script Name : agy.sh
# Description : Install or Uninstall Antigravity CLI (user)
# Environment : Ubuntu 24.04 (WSL2) - no sudo required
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
# Function 1: Install Antigravity CLI
# ----------------------------------------------------------
install_agy() {

    echo ""
    echo "======================================"
    echo "   ANTIGRAVITY CLI INSTALLATION"
    echo "======================================"

    local bashrc="${HOME}/.bashrc"
    TMP_DIR="$(mktemp -d)"

    # Step 1: Download the official Antigravity CLI installer.
    echo "[1/4] Downloading Antigravity CLI installer..."
    curl -fsSL https://antigravity.google/cli/install.sh -o "${TMP_DIR}/install-agy.sh"

    # Step 2: Run the installer for the current user.
    echo "[2/4] Installing Antigravity CLI..."
    bash "${TMP_DIR}/install-agy.sh"
    cleanup

    # Step 3: Ensure PATH and alias entries exist in ~/.bashrc.
    echo "[3/4] Configuring PATH and alias in ${bashrc}..."
    touch "$bashrc"
    if ! grep -qF 'export PATH="$HOME/.local/bin:$PATH"' "$bashrc"; then
        {
            echo ''
            echo '# Antigravity CLI PATH'
            echo 'export PATH="$HOME/.local/bin:$PATH"'
        } >>"$bashrc"
    fi
    if ! grep -qF "alias agyd=" "$bashrc"; then
        echo "alias agyd='agy --dangerously-skip-permissions'" >>"$bashrc"
    fi

    # Step 4: Verify that agy is installed and executable.
    echo "[4/4] Verifying Antigravity CLI installation..."
    export PATH="${HOME}/.local/bin:${PATH}"
    if ! command -v agy >/dev/null 2>&1; then
        echo "ERROR: 'agy' was not found on PATH after installation." >&2
        exit 1
    fi
    echo "Verified 'agy' at $(command -v agy):"
    agy --version
    echo "Alias configured in ${bashrc}: agyd='agy --dangerously-skip-permissions'"
    echo "Run 'source ~/.bashrc' in your shell to activate PATH/alias changes."

    echo ""
    echo "======================================"
    echo " Antigravity CLI installation completed!"
    echo "======================================"
}


# ----------------------------------------------------------
# Function 2: Uninstall Antigravity CLI
# ----------------------------------------------------------
uninstall_agy() {

    echo ""
    echo "======================================"
    echo "  ANTIGRAVITY CLI UNINSTALLATION"
    echo "======================================"

    local bashrc="${HOME}/.bashrc"

    # Step 1: Remove the agy binary and any old backup binaries.
    echo "[1/3] Removing Antigravity CLI binary..."
    rm -f "${HOME}/.local/bin/agy" "${HOME}/.local/bin/agy."*.old

    # Step 2: Remove Antigravity CLI entries from ~/.bashrc.
    echo "[2/3] Cleaning Antigravity CLI entries from ${bashrc}..."
    if [[ -f "$bashrc" ]]; then
        TMP_DIR="$(mktemp -d)"
        awk '
            $0 == "# Antigravity CLI PATH" { skip_next_path = 1; next }
            skip_next_path && $0 == "export PATH=\"$HOME/.local/bin:$PATH\"" { skip_next_path = 0; next }
            { skip_next_path = 0 }
            $0 ~ /^alias agyd=/ { next }
            { print }
        ' "$bashrc" > "${TMP_DIR}/bashrc.clean"
        chmod --reference="$bashrc" "${TMP_DIR}/bashrc.clean"
        mv "${TMP_DIR}/bashrc.clean" "$bashrc"
        cleanup
        echo "Cleaned Antigravity CLI entries from ${bashrc}."
    fi

    # Step 3: Verify that agy has been removed.
    echo "[3/3] Verifying Antigravity CLI removal..."
    if [[ -e "${HOME}/.local/bin/agy" ]]; then
        echo "ERROR: ${HOME}/.local/bin/agy still exists." >&2
        exit 1
    fi
    if command -v agy >/dev/null 2>&1; then
        echo "ERROR: 'agy' is still present at $(command -v agy)." >&2
        exit 1
    fi
    echo "Verified 'agy' is removed."
    echo "Note: Antigravity user data in ~/.gemini/antigravity-cli (if any) was preserved."

    echo ""
    echo "======================================"
    echo " Antigravity CLI uninstallation completed!"
    echo "======================================"
}


# ----------------------------------------------------------
# Optional Non-Interactive CLI Support
# ----------------------------------------------------------
if [[ $# -gt 0 ]]; then
    case "$1" in
        install)
            install_agy
            exit 0
            ;;
        uninstall)
            uninstall_agy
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
    echo "     ANTIGRAVITY CLI MANAGEMENT"
    echo "======================================"
    echo "1. Install Antigravity CLI"
    echo "2. Uninstall Antigravity CLI"
    echo "3. Exit"
    echo "======================================"

    # Read the user's choice.
    read -r -p "Enter your choice [1-3]: " choice

    # Execute the corresponding function based on user input.
    case "$choice" in

        # Option 1: Call the installation function.
        1)
            install_agy
            ;;

        # Option 2: Call the uninstallation function.
        2)
            uninstall_agy
            ;;

        # Option 3: Exit the script successfully.
        3)
            echo "Exiting Antigravity CLI Management Script..."
            exit 0
            ;;

        # Handle invalid menu selections.
        *)
            echo "Invalid choice! Please select 1, 2 or 3."
            ;;

    esac

done
