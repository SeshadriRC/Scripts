# Functions, Scope & Flow Control

Functions organize automation scripts into reusable, readable units. Scope and exit keywords keep side effects predictable.

### **Syntax**

```bash
my_function() {
    local name="$1"
    # Commands
    return 0
}
```

### **Examples from your scripts**

`local` variables and `return` (`manage-tools.sh`):

```bash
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
```

Early `return 0` guard (`docker.sh`, `docker-compose.sh`):

```bash
remove_docker_apt_repo_if_unused() {
    local pkg
    for pkg in docker-ce docker-ce-cli containerd.io docker-buildx-plugin docker-compose-plugin; do
        if dpkg -s "$pkg" >/dev/null 2>&1; then
            return 0
        fi
    done
    # Only runs if none of the packages above are installed
    sudo rm -f /etc/apt/sources.list.d/docker.list /etc/apt/sources.list.d/docker.sources
}
```

`shift` for CLI argument parsing (`manage-tools.sh`):

```bash
while [[ $# -gt 0 ]]; do
    case "$1" in
        install|uninstall)
            ACTION="$1"
            shift
            ;;
    esac
done
```

`source` to load key/value OS metadata (`Jenkins.sh`, `docker.sh`, etc.):

```bash
# shellcheck disable=SC1091
source /etc/os-release
```

`export` to pass an updated variable to child processes (`agy.sh`):

```bash
export PATH="${HOME}/.local/bin:${PATH}"
```

### **Important keywords**

| Keyword | Purpose | Used in |
| ------- | ------- | ------- |
| `func() { ... }` | Defines a function (must be defined before it is called) | All 15 scripts |
| `local` | Restricts a variable to the current function scope (prevents clobbering globals) | All except `Ansible.sh` (14 scripts) |
| `return [code]` | Exits the **current function** with status `code` (`0` = success, `1`–`255` = failure) | `docker-compose.sh`, `docker.sh`, `manage-tools.sh` |
| `exit [code]` | Exits the **entire script** immediately (`0` = success, `1` = runtime error, `2` = bad CLI usage) | All 15 scripts |
| `shift` | Drops `$1` and shifts remaining positional arguments left (`$2` → `$1`, `$3` → `$2`, decrements `$#`) | `manage-tools.sh` |
| `source file` | Executes `file` in the **current shell** (so variables defined inside it persist) | `Jenkins.sh`, `aws-cli.sh`, `docker-compose.sh`, `docker.sh`, `eksctl.sh`, `helm.sh`, `kind.sh`, `kubectl.sh`, `npm.sh`, `terraform.sh`, `uvx.sh` (mentioned in `echo` text in `agy.sh`) |
| `export VAR` | Marks a variable as an environment variable inherited by child processes | `agy.sh` |

### **`return` vs `exit`**

- Use **`return`** in helper functions like `is_valid_tool` or `remove_docker_apt_repo_if_unused` so the caller decides what to do next.
- Use **`exit`** on fatal errors or when finishing a CLI command (`exit 0`, `exit 1`, `exit 2`).
