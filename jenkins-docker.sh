#!/usr/bin/env bash
set -Eeuo pipefail

# Configure or unconfigure Docker access for the Jenkins service user.
# Usage: ./jenkins-docker.sh [install|uninstall]

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=lib/common.sh
source "${SCRIPT_DIR}/lib/common.sh"

print_usage() {
    cat <<EOF
Usage: $(basename "$0") [install|uninstall]

Configure ('install') or remove ('uninstall') Docker access for the 'jenkins' user
by managing 'docker' group membership and restarting the Jenkins service.
Defaults to 'install' if no action is provided.
EOF
}

restart_jenkins_if_present() {
    if systemctl list-unit-files jenkins.service >/dev/null 2>&1 && systemctl list-unit-files jenkins.service | grep -q '^jenkins\.service'; then
        if systemctl is-enabled --quiet jenkins 2>/dev/null || systemctl is-active --quiet jenkins 2>/dev/null; then
            echo "Restarting Jenkins service..."
            systemctl restart jenkins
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

install_jenkins_docker() {
    if ! id -u jenkins >/dev/null 2>&1; then
        echo "ERROR: User 'jenkins' does not exist. Install Jenkins first (./Jenkins.sh)." >&2
        exit 1
    fi
    if ! command -v docker >/dev/null 2>&1 || ! getent group docker >/dev/null 2>&1; then
        echo "ERROR: Docker or 'docker' group not found. Install Docker first (./docker.sh install)." >&2
        exit 1
    fi

    usermod -aG docker jenkins
    systemctl enable --now docker

    if [[ -S /var/run/docker.sock ]]; then
        chgrp docker /var/run/docker.sock
        chmod g+rw /var/run/docker.sock
    fi

    restart_jenkins_if_present

    if ! id -nG jenkins | tr ' ' '\n' | grep -qx docker; then
        echo "ERROR: Failed to add 'jenkins' user to 'docker' group." >&2
        exit 1
    fi

    echo "Verifying Docker access as 'jenkins' user..."
    su -s /bin/bash jenkins -c "docker info >/dev/null"
    echo "Verified: 'jenkins' user can access the Docker daemon."
}

uninstall_jenkins_docker() {
    if id -u jenkins >/dev/null 2>&1 && getent group docker >/dev/null 2>&1; then
        if id -nG jenkins | tr ' ' '\n' | grep -qx docker; then
            gpasswd -d jenkins docker
            echo "Removed 'jenkins' user from 'docker' group."
        else
            echo "'jenkins' user is not a member of 'docker' group."
        fi
    else
        echo "Nothing to remove ('jenkins' user or 'docker' group does not exist)."
    fi

    restart_jenkins_if_present

    if id -u jenkins >/dev/null 2>&1 && id -nG jenkins | tr ' ' '\n' | grep -qx docker; then
        echo "ERROR: 'jenkins' user is still in 'docker' group." >&2
        exit 1
    fi
    echo "Verified: Docker access for 'jenkins' is removed."
}

init_script "jenkins-docker" "$@"
case "$ACTION" in
    install)   install_jenkins_docker ;;
    uninstall) uninstall_jenkins_docker ;;
esac
finish_script "jenkins-docker"
