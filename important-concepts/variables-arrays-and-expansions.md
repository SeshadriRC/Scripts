# Variables, Arrays & Expansions

Bash expansions let you inspect arguments, supply safe defaults, store lists, capture command output, and perform arithmetic.

### **Examples from your scripts**

Positional parameters & default expansions (`Jenkins.sh`, `docker.sh`, `manage-tools.sh`):

```bash
if [[ $# -gt 0 ]]; then
    case "$1" in
        install) install_jenkins; exit 0 ;;
    esac
fi

local codename="${UBUNTU_CODENAME:-${VERSION_CODENAME:-}}"
local target_user="${SUDO_USER:-${USER:-}}"
```

Script directory resolution (`manage-tools.sh`):

```bash
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
```

Indexed arrays (`docker.sh`, `manage-tools.sh`):

```bash
local conflicts=(
    docker.io docker-doc docker-compose docker-compose-v2
    docker-buildx podman-docker containerd runc
)
local to_remove=()
for pkg in "${conflicts[@]}"; do
    if dpkg -s "$pkg" >/dev/null 2>&1; then
        to_remove+=("$pkg")
    fi
done
if [[ "${#to_remove[@]}" -gt 0 ]]; then
    sudo DEBIAN_FRONTEND=noninteractive apt-get remove -y "${to_remove[@]}"
fi
```

Arithmetic expansion (`manage-tools.sh`):

```bash
index=$((index + 1))
```

### **Important syntax reference**

| Syntax | Purpose | Used in |
| ------ | ------- | ------- |
| `$1` | First positional argument | All except `Ansible.sh` (14 scripts) |
| `$#` | Number of arguments passed to the script or function | All except `Ansible.sh` (14 scripts) |
| `"$@"` | All arguments, each preserved as a **separate quoted word** (preferred over `$*`) | `aws-cli.sh`, `docker-compose.sh`, `docker.sh`, `eksctl.sh`, `helm.sh`, `kind.sh`, `kubectl.sh`, `manage-tools.sh`, `npm.sh`, `terraform.sh`, `uvx.sh` |
| `${arr[*]}` | All array elements joined into a single string (display: `${succeeded[*]:-none}`) | `manage-tools.sh` |
| `${VAR:-default}` | Uses `default` if `VAR` is unset or empty (essential under `set -u`) | All except `Ansible.sh`, `jenkins-docker.sh` (13 scripts) |
| `${BASH_SOURCE[0]}` | Path to the current script file (more reliable than `$0` when sourced) | `manage-tools.sh` |
| `arr=(a b c)` | Defines an indexed array | `aws-cli.sh`, `docker-compose.sh`, `docker.sh`, `eksctl.sh`, `helm.sh`, `kind.sh`, `kubectl.sh`, `manage-tools.sh`, `npm.sh`, `terraform.sh`, `uvx.sh` |
| `arr+=("x")` | Appends an element to an array | Same 11 scripts as `arr=(...)` |
| `"${arr[@]}"` | Expands all array elements safely preserving spaces | Same 11 scripts as `arr=(...)` |
| `${#arr[@]}` | Number of elements in the array | Same 11 scripts as `arr=(...)` |
| `$(cmd)` | **Command substitution** — runs `cmd` in a subshell and substitutes its stdout | All except `Ansible.sh` (14 scripts) |
| `$((expr))` | **Arithmetic expansion** — evaluates integer math (`index + 1`) | `manage-tools.sh` |

### **Remember**

- Always quote `"${arr[@]}"`, `"$@"`, and `"$var"` to prevent word splitting and accidental globbing (`*`).
- On older Bash/WSL configs with `set -u`, check `"${#arr[@]}" -gt 0` before expanding an empty array.
