# Conditionals (`if`, `[[ ... ]]`, `&&`, `||`)

Conditionals let your script branch based on command exit codes, file states, string comparisons, or numeric checks.

### **Syntax**

```bash
if [[ condition ]]; then
    # Commands when true
elif [[ other_condition ]]; then
    # Commands when other_condition is true
else
    # Fallback commands
fi
```

### **Examples from your scripts**

From `docker-compose.sh`:

```bash
if command -v docker >/dev/null 2>&1; then
    echo "Verified 'docker compose':"
    docker compose version
elif [[ -x /usr/libexec/docker/cli-plugins/docker-compose ]]; then
    echo "Verified Docker Compose plugin binary:"
    /usr/libexec/docker/cli-plugins/docker-compose version
else
    echo "ERROR: Docker Compose plugin binary not found after installation." >&2
    exit 1
fi
```

From `aws-cli.sh`:

```bash
if [[ ! -r /etc/os-release ]]; then
    echo "ERROR: Cannot identify the operating system (/etc/os-release missing)." >&2
    exit 1
fi
```

From `Jenkins.sh`:

```bash
sudo systemctl stop jenkins || true
sudo userdel -r jenkins 2>/dev/null || sudo userdel jenkins || true
```

From `agy.sh`:

```bash
if [[ -n "${TMP_DIR:-}" && -d "$TMP_DIR" ]]; then
    rm -rf "$TMP_DIR"
    TMP_DIR=""
fi
```

### **Important keywords & operators**

| Keyword / Operator | Purpose | Used in |
| ------------------ | ------- | ------- |
| `if` / `then` / `fi` | Conditional branch; runs body when exit status is `0` (`fi` closes `if`) | All except `Ansible.sh` (14 scripts) |
| `elif` | Adds another conditional branch if earlier branches were false | `docker-compose.sh` |
| `else` | Runs when all previous branches were false | `Jenkins.sh`, `docker-compose.sh`, `jenkins-docker.sh`, `manage-tools.sh` |
| `[[ ... ]]` | Bash extended test command (safer than `[ ... ]`: no word splitting on unquoted variables, supports `&&`/`\|\|` inside) | All except `Ansible.sh` (14 scripts) |
| `!` | Negates a condition (`if ! command -v aws ...`) | All except `Ansible.sh` (14 scripts) |
| `&&` | **AND** — runs right side only if left side succeeds (exit code `0`) | `agy.sh`, `aws-cli.sh`, `docker.sh`, `eksctl.sh`, `helm.sh`, `jenkins-docker.sh`, `kind.sh`, `kubectl.sh`, `manage-tools.sh`, `npm.sh`, `terraform.sh`, `uvx.sh` |
| `\|\|` | **OR** — runs right side only if left side fails (non-zero exit code) | `Jenkins.sh`, `docker.sh`, `jenkins-docker.sh` |

### **Test flags used in your scripts**

| Flag | Checks | Used in |
| ---- | ------ | ------- |
| `-r file` | File exists and is readable | `Jenkins.sh`, `aws-cli.sh`, `docker-compose.sh`, `docker.sh`, `eksctl.sh`, `helm.sh`, `kind.sh`, `kubectl.sh`, `npm.sh`, `terraform.sh`, `uvx.sh` |
| `-f file` | Path exists and is a regular file | `agy.sh`, `manage-tools.sh` |
| `-d dir` | Path exists and is a directory | `agy.sh`, `aws-cli.sh`, `eksctl.sh`, `helm.sh`, `kind.sh`, `kubectl.sh`, `npm.sh`, `uvx.sh` |
| `-e path` | Path exists (any type) | `agy.sh` |
| `-x file` | File exists and is executable | `docker-compose.sh` |
| `-S path` | Path exists and is a Unix socket (e.g., `/var/run/docker.sock`) | `jenkins-docker.sh` |
| `-n str` | String is non-empty | `agy.sh`, `aws-cli.sh`, `docker.sh`, `eksctl.sh`, `helm.sh`, `kind.sh`, `kubectl.sh`, `npm.sh`, `uvx.sh` |
| `-z str` | String is empty | `docker-compose.sh`, `docker.sh`, `terraform.sh` |
| `==` | String equality | `manage-tools.sh` |
| `!=` | String inequality | `Jenkins.sh`, `aws-cli.sh`, `docker-compose.sh`, `docker.sh`, `eksctl.sh`, `helm.sh`, `kind.sh`, `kubectl.sh`, `manage-tools.sh`, `npm.sh`, `terraform.sh`, `uvx.sh` |
| `-gt` | Integer greater-than | All except `Ansible.sh` (14 scripts) |
| `-eq` | Integer equal | `manage-tools.sh` |

### **Remember**

- In Bash, **exit code `0` means true/success** and **non-zero means false/failure** — the opposite of most programming languages.
- Always put spaces inside `[[` and `]]` (`[[ -f "$file" ]]`, not `[[-f "$file"]]`).
