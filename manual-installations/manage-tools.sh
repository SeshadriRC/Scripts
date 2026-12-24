#!/bin/bash

# ==========================================================
# Script Name : manage-tools.sh
# Description : Install or Uninstall All/Selected Tools
# Environment : Ubuntu 24.04 (WSL2)
# ==========================================================

# Exit on error, undefined variable, or failed pipeline.
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

INSTALL_ORDER=(
    aws-cli
    terraform
    docker
    docker-compose
    jenkins
    jenkins-docker
    eksctl
    helm
    kubectl
    kind
    uvx
    npm
    agy
)

UNINSTALL_ORDER=(
    agy
    jenkins-docker
    jenkins
    kind
    kubectl
    helm
    eksctl
    docker-compose
    docker
    terraform
    aws-cli
    uvx
    npm
)


# ----------------------------------------------------------
# Helper Functions
# ----------------------------------------------------------
is_valid_tool() {
    local target="$1"
    local item
    for item in "${INSTALL_ORDER[@]}"; do
        if [[ "$item" == "$target" ]]; then
            return 0
        fi
    done
    return 1
}

resolve_script_path() {
    local tool="$1"
    case "$tool" in
        jenkins) echo "${SCRIPT_DIR}/Jenkins.sh" ;;
        *)       echo "${SCRIPT_DIR}/${tool}.sh" ;;
    esac
}

print_usage() {
    cat <<EOF
Usage: $(basename "$0") [install|uninstall] [tool ...]
       $(basename "$0") [--list | --help]

Install or uninstall DevOps/CLI tools in dependency order.
Run with no arguments to open the interactive menu.
EOF
}

run_tools() {
    local action="$1"
    shift
    local selected_tools=("$@")
    local run_all=0

    if [[ "${#selected_tools[@]}" -eq 0 ]]; then
        run_all=1
        if [[ "$action" == "install" ]]; then
            selected_tools=("${INSTALL_ORDER[@]}")
        else
            selected_tools=("${UNINSTALL_ORDER[@]}")
        fi
    fi

    local total="${#selected_tools[@]}"
    local index=0
    local skipped=()
    local succeeded=()
    local tool script_path

    for tool in "${selected_tools[@]}"; do
        index=$((index + 1))
        script_path="$(resolve_script_path "$tool")"
        if [[ ! -f "$script_path" ]]; then
            echo "ERROR: Missing script: ${script_path}" >&2
            exit 1
        fi

        # Guard in case Jenkins install was skipped or not present.
        if [[ "$run_all" -eq 1 && "$action" == "install" && "$tool" == "jenkins-docker" ]]; then
            if ! id -u jenkins >/dev/null 2>&1; then
                echo "[${index}/${total}] Skipping 'jenkins-docker': user 'jenkins' not found."
                skipped+=("$tool")
                continue
            fi
        fi

        echo ""
        echo "[${index}/${total}] Running '${tool}' (${action})..."
        if [[ "$tool" == "agy" && "${EUID}" -eq 0 && -n "${SUDO_USER:-}" && "${SUDO_USER}" != "root" ]]; then
            sudo -u "${SUDO_USER}" -H bash "$script_path" "$action"
        else
            bash "$script_path" "$action"
        fi
        succeeded+=("$tool")
    done

    echo ""
    echo "--------------------------------------"
    echo " Summary (${action})"
    echo "--------------------------------------"
    echo "Succeeded (${#succeeded[@]}): ${succeeded[*]:-none}"
    if [[ "${#skipped[@]}" -gt 0 ]]; then
        echo "Skipped (${#skipped[@]}): ${skipped[*]}"
    fi
}


# ----------------------------------------------------------
# Function 1: Install Tools
# ----------------------------------------------------------
install_tools() {

    echo ""
    echo "======================================"
    echo "      ALL TOOLS INSTALLATION"
    echo "======================================"

    run_tools "install" "$@"

    echo ""
    echo "======================================"
    echo " Tools installation completed!"
    echo "======================================"
}


# ----------------------------------------------------------
# Function 2: Uninstall Tools
# ----------------------------------------------------------
uninstall_tools() {

    echo ""
    echo "======================================"
    echo "     ALL TOOLS UNINSTALLATION"
    echo "======================================"

    run_tools "uninstall" "$@"

    echo ""
    echo "======================================"
    echo " Tools uninstallation completed!"
    echo "======================================"
}


# ----------------------------------------------------------
# Function 3: List Available Tools
# ----------------------------------------------------------
list_tools() {

    echo ""
    echo "======================================"
    echo "         AVAILABLE TOOLS"
    echo "======================================"
    echo "  aws-cli         AWS CLI v2"
    echo "  terraform       HashiCorp Terraform (APT repo)"
    echo "  docker          Docker Engine + CLI + Buildx"
    echo "  docker-compose  Docker Compose v2 plugin"
    echo "  jenkins         Jenkins LTS + OpenJDK 21"
    echo "  jenkins-docker  Docker access for 'jenkins' user"
    echo "  eksctl          Amazon EKS CLI"
    echo "  helm            Helm v3"
    echo "  kubectl         Kubernetes CLI"
    echo "  kind            Kubernetes in Docker"
    echo "  uvx             uv and uvx (Astral)"
    echo "  npm             Node.js LTS + npm (NodeSource)"
    echo "  agy             Antigravity CLI (~/.local/bin)"
    echo "======================================"
    echo "Note: Ansible is managed separately via ./Ansible.sh."
}


# ----------------------------------------------------------
# Optional Non-Interactive CLI Support
# ----------------------------------------------------------
if [[ $# -gt 0 ]]; then
    ACTION="install"
    SELECTED_TOOLS=()

    while [[ $# -gt 0 ]]; do
        case "$1" in
            install|uninstall)
                ACTION="$1"
                shift
                ;;
            -l|--list)
                printf '%s\n' "${INSTALL_ORDER[@]}"
                exit 0
                ;;
            -h|--help)
                print_usage
                exit 0
                ;;
            -*)
                echo "ERROR: Unknown option '$1'. Run with --help for usage." >&2
                exit 2
                ;;
            *)
                if ! is_valid_tool "$1"; then
                    echo "ERROR: Unknown tool '$1'. Run with --list to see valid tool names." >&2
                    exit 2
                fi
                SELECTED_TOOLS+=("$1")
                shift
                ;;
        esac
    done

    case "$ACTION" in
        install)   install_tools "${SELECTED_TOOLS[@]}" ;;
        uninstall) uninstall_tools "${SELECTED_TOOLS[@]}" ;;
    esac
    exit 0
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
    echo "       TOOLS MANAGEMENT MENU"
    echo "======================================"
    echo "1. Install All Tools"
    echo "2. Uninstall All Tools"
    echo "3. List Available Tools"
    echo "4. Exit"
    echo "======================================"

    # Read the user's choice.
    read -r -p "Enter your choice [1-4]: " choice

    # Execute the corresponding function based on user input.
    case "$choice" in

        # Option 1: Install all tools in dependency order.
        1)
            install_tools
            ;;

        # Option 2: Uninstall all tools in reverse dependency order.
        2)
            uninstall_tools
            ;;

        # Option 3: Display available tools.
        3)
            list_tools
            ;;

        # Option 4: Exit the script successfully.
        4)
            echo "Exiting Tools Management Script..."
            exit 0
            ;;

        # Handle invalid menu selections.
        *)
            echo "Invalid choice! Please select 1, 2, 3 or 4."
            ;;

    esac

done
