#!/usr/bin/env bash
set -Eeuo pipefail

# Master script to install or uninstall all (or selected) tools on Ubuntu.
# Usage: ./manage-tools.sh [install|uninstall] [tool ...]

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

INSTALL_ORDER=(
    aws-cli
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
    aws-cli
    uvx
    npm
)

print_usage() {
    cat <<EOF
Usage: $(basename "$0") [install|uninstall] [tool ...]
       $(basename "$0") [--list | --help]

Install or uninstall DevOps/CLI tools in dependency order.
Defaults to 'install' across all tools if no arguments are given.

Available tools:
  aws-cli         AWS CLI v2
  docker          Docker Engine + CLI + Buildx
  docker-compose  Docker Compose v2 plugin
  jenkins         Jenkins LTS + OpenJDK 21
  jenkins-docker  Add/remove 'jenkins' user in 'docker' group
  eksctl          Amazon EKS CLI
  helm            Helm v3
  kubectl         Kubernetes CLI
  kind            Kubernetes in Docker
  uvx             uv and uvx (Astral)
  npm             Node.js LTS + npm (NodeSource)
  agy             Antigravity CLI (user-level ~/.local/bin)

Examples:
  ./$(basename "$0") install
  ./$(basename "$0") uninstall
  ./$(basename "$0") install docker docker-compose jenkins jenkins-docker kind kubectl
  ./$(basename "$0") uninstall eksctl helm
EOF
}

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

if [[ "${EUID}" -ne 0 ]]; then
    exec sudo -E bash "$0" "$ACTION" "${SELECTED_TOOLS[@]}"
fi

RUN_ALL=0
if [[ "${#SELECTED_TOOLS[@]}" -eq 0 ]]; then
    RUN_ALL=1
    if [[ "$ACTION" == "install" ]]; then
        SELECTED_TOOLS=("${INSTALL_ORDER[@]}")
    else
        SELECTED_TOOLS=("${UNINSTALL_ORDER[@]}")
    fi
fi

SKIPPED=()
SUCCEEDED=()

echo "===== Running '${ACTION}' for ${#SELECTED_TOOLS[@]} tool(s) ====="
for tool in "${SELECTED_TOOLS[@]}"; do
    script_path="$(resolve_script_path "$tool")"
    if [[ ! -f "$script_path" ]]; then
        echo "ERROR: Missing script: ${script_path}" >&2
        exit 1
    fi

    # Guard in case a subset is run or Jenkins install was skipped.
    if [[ "$RUN_ALL" -eq 1 && "$ACTION" == "install" && "$tool" == "jenkins-docker" ]]; then
        if ! id -u jenkins >/dev/null 2>&1; then
            echo "[WARN] Skipping 'jenkins-docker': user 'jenkins' not found (run Jenkins.sh first, then ./jenkins-docker.sh install)."
            SKIPPED+=("$tool")
            continue
        fi
    fi

    echo
    echo ">>> [${tool}] ${ACTION}"
    if [[ "$tool" == "agy" && -n "${SUDO_USER:-}" && "${SUDO_USER}" != "root" ]]; then
        sudo -u "${SUDO_USER}" -H bash "$script_path" "$ACTION"
    else
        bash "$script_path" "$ACTION"
    fi
    SUCCEEDED+=("$tool")
done

echo
echo "===== Summary (${ACTION}) ====="
echo "Succeeded (${#SUCCEEDED[@]}): ${SUCCEEDED[*]:-none}"
if [[ "${#SKIPPED[@]}" -gt 0 ]]; then
    echo "Skipped (${#SKIPPED[@]}): ${SKIPPED[*]}"
fi
