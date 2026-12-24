# Linux Admin, Package & Service Commands

System administration commands used across the scripts to manage packages, services, binaries, permissions, and users/groups on Ubuntu.

### **Examples from your scripts**

Installing binaries with explicit owner and permissions (`eksctl.sh`, `kind.sh`, `kubectl.sh`):

```bash
sudo install -o root -g root -m 0755 "${TMP_DIR}/kubectl" /usr/local/bin/kubectl
```

Atomic replacement preserving original permissions (`agy.sh`):

```bash
chmod --reference="$bashrc" "${TMP_DIR}/bashrc.clean"
mv "${TMP_DIR}/bashrc.clean" "$bashrc"
```

Service management (`Jenkins.sh`, `docker.sh`, `jenkins-docker.sh`):

```bash
sudo systemctl enable --now docker
systemctl is-active --quiet jenkins
```

Package checks & cleanup (`docker.sh`, `Jenkins.sh`, `npm.sh`):

```bash
if dpkg -s jenkins >/dev/null 2>&1; then
    sudo DEBIAN_FRONTEND=noninteractive apt-get purge -y jenkins
    sudo DEBIAN_FRONTEND=noninteractive apt-get autoremove -y --purge
fi
```

User and group management (`docker.sh`, `jenkins-docker.sh`, `Jenkins.sh`):

```bash
sudo usermod -aG docker jenkins
sudo gpasswd -d jenkins docker
sudo su -s /bin/bash jenkins -c "docker info >/dev/null"
```

### **Command reference**

| Command | Purpose | Used in |
| ------- | ------- | ------- |
| `sudo` | Runs a single command with elevated (`root`) privileges | All except `agy.sh` (14 scripts) |
| `su -s /bin/bash user -c "cmd"` | Executes `cmd` as `user` with an explicit shell (needed for service accounts with `/usr/sbin/nologin`) | `jenkins-docker.sh` |
| `apt` (`update`, `install`, `remove`, `clean`) | Ubuntu interactive package manager CLI | `Ansible.sh` |
| `apt-get` (`update`, `install -y`) | Script-friendly package manager CLI with stable output | `Jenkins.sh`, `aws-cli.sh`, `docker-compose.sh`, `docker.sh`, `eksctl.sh`, `helm.sh`, `kind.sh`, `kubectl.sh`, `npm.sh`, `terraform.sh`, `uvx.sh` |
| `apt-get purge -y` / `autoremove -y --purge` | Removes package, system config files, and orphaned dependencies | `Jenkins.sh`, `aws-cli.sh`, `docker-compose.sh`, `docker.sh`, `helm.sh`, `kubectl.sh`, `npm.sh`, `terraform.sh` |
| `dpkg -s pkg` | Checks exact installation status of a `.deb` package | `Jenkins.sh`, `aws-cli.sh`, `docker-compose.sh`, `docker.sh`, `eksctl.sh`, `helm.sh`, `kind.sh`, `kubectl.sh`, `npm.sh`, `terraform.sh`, `uvx.sh` |
| `dpkg --print-architecture` | Prints Debian architecture (`amd64` / `arm64`) for APT repo entries | `docker-compose.sh`, `docker.sh`, `terraform.sh` |
| `systemctl enable --now svc` | Enables `svc` at boot **and** starts it immediately (`enable`/`restart` in `Jenkins.sh`) | `Jenkins.sh`, `docker.sh`, `jenkins-docker.sh` |
| `systemctl is-active --quiet svc` | Returns exit code `0` if `svc` is running (no output) | `Jenkins.sh`, `jenkins-docker.sh` |
| `systemctl list-unit-files svc` | Checks whether a systemd unit exists | `Jenkins.sh`, `docker.sh`, `jenkins-docker.sh` |
| `install -o -g -m src dst` | Copies file (or creates dir with `-d`) setting owner, group, and mode atomically | `Jenkins.sh`, `docker-compose.sh`, `docker.sh`, `eksctl.sh`, `kind.sh`, `kubectl.sh`, `terraform.sh` |
| `chmod` | Changes file permissions | `Jenkins.sh`, `agy.sh`, `docker-compose.sh`, `docker.sh`, `helm.sh`, `jenkins-docker.sh`, `terraform.sh`, `uvx.sh` |
| `chgrp` | Changes group ownership | `jenkins-docker.sh` |
| `usermod -aG group user` | **Appends** `user` to supplementary `group` (never omit `-a` — without it, existing groups are wiped!) | `docker.sh`, `jenkins-docker.sh` |
| `gpasswd -d user group` | Removes `user` from `group` | `jenkins-docker.sh` |
| `userdel -r` | Deletes a user (with home dir) | `Jenkins.sh` |
| `groupdel` | Deletes a group | `Jenkins.sh`, `docker.sh` |
| `rm -f` | Removes files without prompting | `Jenkins.sh`, `agy.sh`, `aws-cli.sh`, `docker-compose.sh`, `docker.sh`, `eksctl.sh`, `helm.sh`, `kind.sh`, `kubectl.sh`, `npm.sh`, `terraform.sh`, `uvx.sh` |
| `rm -rf` | Removes directories recursively without prompting | `Jenkins.sh`, `agy.sh`, `aws-cli.sh`, `docker.sh`, `eksctl.sh`, `helm.sh`, `kind.sh`, `kubectl.sh`, `npm.sh`, `uvx.sh` |
| `mv` / `touch` | Moves/renames files atomically on the same filesystem / creates an empty file if missing | `agy.sh` |

### **Safety reminders**

- Always use `usermod -aG` (with `-a`). Running `usermod -G docker user` removes `user` from `sudo` and all other groups.
- Remember that adding a user to a group only takes effect on **new logins/process starts** — that is why `jenkins-docker.sh` restarts Jenkins.
