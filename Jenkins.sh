#!/usr/bin/env bash
set -Eeuo pipefail

# Install Jenkins LTS on Ubuntu 24.04 (also suitable for supported Ubuntu releases).
# Run with: chmod +x install-jenkins.sh && ./install-jenkins.sh
# The script will request sudo privileges if it is not already running as root.

if [[ "${EUID}" -ne 0 ]]; then
    exec sudo -E bash "$0" "$@"
fi

LOG_FILE="/var/log/jenkins-install.log"
mkdir -p "$(dirname "$LOG_FILE")"
touch "$LOG_FILE"
exec >>"$LOG_FILE" 2>&1

on_error() {
    local exit_code=$?
    echo
    echo "ERROR: Installation failed at line ${BASH_LINENO[0]} (exit code: ${exit_code})."
    echo "Review the log: ${LOG_FILE}"
    exit "$exit_code"
}
trap on_error ERR

export DEBIAN_FRONTEND=noninteractive

echo "===== Jenkins installation started: $(date -Is) ====="

# Confirm this is an Ubuntu system.
if [[ ! -r /etc/os-release ]]; then
    echo "Cannot identify the operating system."
    exit 1
fi
# shellcheck disable=SC1091
source /etc/os-release
if [[ "${ID:-}" != "ubuntu" ]]; then
    echo "This script is intended for Ubuntu. Detected: ${PRETTY_NAME:-unknown}"
    exit 1
fi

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
for attempt in {1..30}; do
    if systemctl is-active --quiet jenkins; then
        break
    fi
    sleep 2
done

echo "===== Jenkins service status ====="
systemctl --no-pager --full status jenkins

if ! systemctl is-active --quiet jenkins; then
    echo "Jenkins did not become active. Check: journalctl -u jenkins"
    exit 1
fi

echo "===== Jenkins installation completed: $(date -Is) ====="
echo "Jenkins is running. Default web port: 8080"
echo "Initial admin password:"
if [[ -r /var/lib/jenkins/secrets/initialAdminPassword ]]; then
    cat /var/lib/jenkins/secrets/initialAdminPassword
else
    echo "Password file is not available yet; check again after Jenkins finishes starting."
fi
echo "Installation log: ${LOG_FILE}"
