#!/usr/bin/env bash
set -Eeuo pipefail

# Install or uninstall Jenkins LTS on Ubuntu (e.g., 24.04 / 26.04).
# Usage: ./Jenkins.sh [install|uninstall]

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=lib/common.sh
source "${SCRIPT_DIR}/lib/common.sh"

print_usage() {
    cat <<EOF
Usage: $(basename "$0") [install|uninstall]

Install or uninstall Jenkins LTS and its APT repository on Ubuntu.
Defaults to 'install' if no action is provided.
EOF
}

install_jenkins() {
    require_ubuntu

    # Refresh package metadata and install Java 21 plus required utilities.
    apt-get update
    apt-get install -y fontconfig openjdk-21-jre curl wget ca-certificates

    echo "===== Java version ====="
    java -version

    # Configure the official Jenkins LTS Debian repository.
    install -d -m 0755 /etc/apt/keyrings
    wget -qO /etc/apt/keyrings/jenkins-keyring.asc \
        https://pkg.jenkins.io/debian-stable/jenkins.io-2026.key
    chmod 0644 /etc/apt/keyrings/jenkins-keyring.asc

    cat >/etc/apt/sources.list.d/jenkins.list <<'EOF'
deb [signed-by=/etc/apt/keyrings/jenkins-keyring.asc] https://pkg.jenkins.io/debian-stable binary/
EOF

    # Install Jenkins.
    apt-get update
    apt-get install -y jenkins

    # Enable and start Jenkins.
    systemctl enable jenkins
    systemctl restart jenkins

    # Wait briefly for the service to become active.
    local attempt
    for attempt in {1..30}; do
        if systemctl is-active --quiet jenkins; then
            break
        fi
        sleep 2
    done

    echo "===== Jenkins service status ====="
    systemctl --no-pager --full status jenkins

    if ! systemctl is-active --quiet jenkins; then
        echo "ERROR: Jenkins did not become active. Check: journalctl -u jenkins" >&2
        exit 1
    fi

    echo "Jenkins is running. Default web port: 8080"
    echo "Initial admin password:"
    if [[ -r /var/lib/jenkins/secrets/initialAdminPassword ]]; then
        cat /var/lib/jenkins/secrets/initialAdminPassword
    else
        echo "Password file is not available yet; check again after Jenkins finishes starting."
    fi
}

uninstall_jenkins() {
    if systemctl list-unit-files jenkins.service >/dev/null 2>&1 && systemctl list-unit-files jenkins.service | grep -q '^jenkins\.service'; then
        systemctl stop jenkins || true
        systemctl disable jenkins || true
    fi

    purge_apt_packages_if_installed jenkins

    rm -f /etc/apt/sources.list.d/jenkins.list /etc/apt/keyrings/jenkins-keyring.asc
    rm -rf /var/lib/jenkins /var/cache/jenkins /var/log/jenkins /etc/default/jenkins

    if id -u jenkins >/dev/null 2>&1; then
        userdel -r jenkins 2>/dev/null || userdel jenkins || true
    fi
    if getent group jenkins >/dev/null 2>&1; then
        groupdel jenkins || true
    fi

    apt-get update

    if dpkg -s jenkins >/dev/null 2>&1; then
        echo "ERROR: jenkins package is still installed." >&2
        exit 1
    fi
    echo "Verified Jenkins is removed."
    echo "Note: OpenJDK 21 (openjdk-21-jre) was preserved in case other tools depend on it."
}

init_script "jenkins" "$@"
case "$ACTION" in
    install)   install_jenkins ;;
    uninstall) uninstall_jenkins ;;
esac
finish_script "jenkins"
