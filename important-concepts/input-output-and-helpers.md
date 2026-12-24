# Input, Output & Shell Builtin Helpers

Common builtins and small utilities used across the scripts for user interaction, output formatting, and environment inspection.

### **Examples from your scripts**

Interactive input (`Ansible.sh` and all scripts):

```bash
read -r -p "Enter your choice [1-3]: " choice
```

Formatted output (`manage-tools.sh`):

```bash
printf '%s\n' "${INSTALL_ORDER[@]}"
```

Checking whether a command exists (`aws-cli.sh`, `docker.sh`, etc.):

```bash
if ! command -v aws >/dev/null 2>&1; then
    echo "ERROR: 'aws' was not found on PATH after installation." >&2
    exit 1
fi
echo "Verified 'aws' at $(command -v aws):"
```

Overriding env vars for a single command (`uvx.sh`):

```bash
sudo env UV_INSTALL_DIR="/usr/local/bin" UV_NO_MODIFY_PATH=1 sh "${TMP_DIR}/install-uv.sh"
```

User & group lookups (`Jenkins.sh`, `docker.sh`, `jenkins-docker.sh`):

```bash
if ! id -u jenkins >/dev/null 2>&1; then
    echo "ERROR: User 'jenkins' does not exist." >&2
    exit 1
fi
if ! getent group docker >/dev/null 2>&1; then
    echo "ERROR: 'docker' group not found." >&2
    exit 1
fi
```

### **Important commands & flags**

| Command / Flag | Purpose | Used in |
| -------------- | ------- | ------- |
| `read -r -p` / `read -p` | Reads one line into `var`. `-r` disables backslash escaping; `-p` shows prompt | `read -r -p` in all except `Ansible.sh` (`read -p` in `Ansible.sh`) |
| `echo` | Prints text followed by a newline | All 15 scripts |
| `printf '%s\n' ...` | Predictable, POSIX-safe formatted output (won't interpret `-n` or backslashes) | `manage-tools.sh` |
| `command -v cmd` | POSIX-standard check for whether `cmd` exists on `PATH` (preferred over `which`) | `agy.sh`, `aws-cli.sh`, `docker-compose.sh`, `docker.sh`, `eksctl.sh`, `helm.sh`, `jenkins-docker.sh`, `kind.sh`, `kubectl.sh`, `npm.sh`, `terraform.sh`, `uvx.sh` |
| `dirname path` | Strips filename, returning the parent directory | `manage-tools.sh` |
| `basename "$0"` | Strips directory path, returning just the script filename | All except `Ansible.sh` (14 scripts) |
| `lsb_release -cs` | Prints the short distribution codename (e.g., `noble`) as a fallback when `/etc/os-release` lacks it | `terraform.sh` |
| `pwd` | Prints the current working directory | `manage-tools.sh` |
| `id -u user` / `id -nG user` | Checks user existence / lists group names for `user` | `Jenkins.sh`, `docker.sh`, `jenkins-docker.sh`, `manage-tools.sh` |
| `getent group name` | Looks up group info from NSS (local `/etc/group`, LDAP, etc.) | `Jenkins.sh`, `docker.sh`, `jenkins-docker.sh` |
| `env KEY=VAL cmd` | Runs `cmd` with specified environment variables (useful with `sudo`) | `uvx.sh` |
| `sleep 2` | Pauses execution for 2 seconds | `Jenkins.sh`, `jenkins-docker.sh` |
| `true` | Does nothing and returns exit code `0` | All 15 scripts |

### **Note**

- In `Ansible.sh`, `read -p` is used without `-r`. Prefer `read -r -p` so backslashes in input are treated literally.
