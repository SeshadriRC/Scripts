#!/usr/bin/env bash
# Shared helper functions for Ubuntu tool install/uninstall scripts.

if [[ -n "${_COMMON_SH_LOADED:-}" ]]; then
    return 0
fi
_COMMON_SH_LOADED=1

parse_action() {
    ACTION="install"
    while [[ $# -gt 0 ]]; do
        case "$1" in
            install|uninstall)
                ACTION="$1"
                shift
                ;;
            -h|--help)
                if declare -F print_usage >/dev/null 2>&1; then
                    print_usage
                else
                    echo "Usage: $(basename "$0") [install|uninstall]"
                fi
                exit 0
                ;;
            *)
                echo "ERROR: Unknown argument '$1'. Use 'install' or 'uninstall' (or --help)." >&2
                exit 2
                ;;
        esac
    done
}

init_logging() {
    local tool_name="$1"
    local log_file="$2"

    LOG_FILE="$log_file"
    mkdir -p "$(dirname "$LOG_FILE")"
    touch "$LOG_FILE"
    exec > >(tee -a "$LOG_FILE") 2>&1

    on_error() {
        local exit_code=$?
        echo
        echo "ERROR: ${tool_name} ${ACTION} failed at line ${BASH_LINENO[0]} (exit code: ${exit_code})."
        echo "Review the log: ${LOG_FILE}"
        exit "$exit_code"
    }
    trap on_error ERR

    echo "===== ${tool_name} ${ACTION} started: $(date -Is) ====="
}

init_script() {
    local tool_name="$1"
    shift

    parse_action "$@"

    if [[ "${EUID}" -ne 0 ]]; then
        exec sudo -E bash "$0" "$ACTION"
    fi

    export DEBIAN_FRONTEND=noninteractive
    init_logging "$tool_name" "/var/log/${tool_name}-${ACTION}.log"
}

finish_script() {
    local tool_name="$1"
    echo "===== ${tool_name} ${ACTION} completed: $(date -Is) ====="
    echo "Log file: ${LOG_FILE}"
}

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

# Sets ARCH_GO (amd64|arm64) and ARCH_UNAME (x86_64|aarch64).
detect_arch() {
    local machine
    machine="$(uname -m)"
    case "$machine" in
        x86_64|amd64)
            ARCH_GO="amd64"
            ARCH_UNAME="x86_64"
            ;;
        aarch64|arm64)
            ARCH_GO="arm64"
            ARCH_UNAME="aarch64"
            ;;
        *)
            echo "ERROR: Unsupported architecture: ${machine}" >&2
            exit 1
            ;;
    esac
    export ARCH_GO ARCH_UNAME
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
        apt-get update
        apt-get install -y "${missing[@]}"
    fi
}

make_temp_dir() {
    TMP_DIR="$(mktemp -d)"
    trap 'rm -rf "${TMP_DIR:-}"' EXIT
}

setup_docker_apt_repo() {
    require_ubuntu
    ensure_apt_packages ca-certificates curl gnupg

    install -m 0755 -d /etc/apt/keyrings
    curl -fsSL https://download.docker.com/linux/ubuntu/gpg -o /etc/apt/keyrings/docker.asc
    chmod a+r /etc/apt/keyrings/docker.asc

    local codename="${UBUNTU_CODENAME:-${VERSION_CODENAME:-}}"
    if [[ -z "$codename" ]]; then
        echo "ERROR: Could not determine Ubuntu codename from /etc/os-release." >&2
        exit 1
    fi

    rm -f /etc/apt/sources.list.d/docker.sources
    cat >/etc/apt/sources.list.d/docker.list <<EOF
deb [arch=$(dpkg --print-architecture) signed-by=/etc/apt/keyrings/docker.asc] https://download.docker.com/linux/ubuntu ${codename} stable
EOF
    apt-get update
}

remove_docker_apt_repo_if_unused() {
    local pkg
    for pkg in docker-ce docker-ce-cli containerd.io docker-buildx-plugin docker-compose-plugin; do
        if dpkg -s "$pkg" >/dev/null 2>&1; then
            return 0
        fi
    done

    rm -f /etc/apt/sources.list.d/docker.list /etc/apt/sources.list.d/docker.sources
    rm -f /etc/apt/keyrings/docker.asc /etc/apt/keyrings/docker.gpg
    apt-get update
}

purge_apt_packages_if_installed() {
    local installed=()
    local pkg
    for pkg in "$@"; do
        if dpkg -s "$pkg" >/dev/null 2>&1; then
            installed+=("$pkg")
        fi
    done
    if [[ "${#installed[@]}" -gt 0 ]]; then
        apt-get purge -y "${installed[@]}"
        apt-get autoremove -y --purge
    fi
}

verify_command_present() {
    local cmd="$1"
    shift
    if ! command -v "$cmd" >/dev/null 2>&1; then
        echo "ERROR: '${cmd}' was not found on PATH after installation." >&2
        exit 1
    fi
    echo "Verified '${cmd}' at $(command -v "$cmd"):"
    if [[ $# -gt 0 ]]; then
        "$cmd" "$@"
    fi
}

verify_command_absent() {
    local cmd="$1"
    if command -v "$cmd" >/dev/null 2>&1; then
        echo "ERROR: '${cmd}' is still present at $(command -v "$cmd")." >&2
        exit 1
    fi
    echo "Verified '${cmd}' is removed."
}
