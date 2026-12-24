# Shebang & Strict Mode

The first lines of every script control **which interpreter runs it** and **how failures are handled**.

### **Syntax**

```bash
#!/bin/bash
set -euo pipefail
```

### **Examples from your scripts**

From `Ansible.sh`:

```bash
#!/bin/bash
set -e
```

From `Jenkins.sh`, `docker.sh`, `aws-cli.sh`, etc.:

```bash
#!/bin/bash
set -euo pipefail

sudo DEBIAN_FRONTEND=noninteractive apt-get install -y jenkins
```

### **Important keywords & flags**

| Keyword / Flag | Purpose | Used in |
| -------------- | ------- | ------- |
| `#!/bin/bash` | **Shebang** — tells the OS kernel to execute the file using `/bin/bash` | All scripts except leading blank line in `Ansible.sh` (14 scripts) |
| `set -e` | **errexit** — exits immediately if a command returns a non-zero exit code | `Ansible.sh` (standalone); part of `-euo pipefail` in the other 14 |
| `set -u` | **nounset** — treats referencing an unset variable as an error and exits | All except `Ansible.sh` |
| `set -o pipefail` | Pipeline returns the exit code of the **first failing command**, not just the last command | All except `Ansible.sh` |
| `DEBIAN_FRONTEND=noninteractive` | Prevents `apt-get` / `dpkg` from blocking on interactive prompts (e.g., timezone, config diffs) | `Jenkins.sh`, `aws-cli.sh`, `docker-compose.sh`, `docker.sh`, `eksctl.sh`, `helm.sh`, `kind.sh`, `kubectl.sh`, `npm.sh`, `terraform.sh`, `uvx.sh` |

### **Production gotchas**

- **Blank line before shebang**: The kernel only recognizes `#!` at byte 0 of the file. (In `Ansible.sh`, a leading blank line means `./Ansible.sh` relies on the shell fallback rather than the shebang.)
- **Intentional non-zero commands under `set -e`**: Append `|| true` or use `if cmd; then ... fi` when failure is expected (e.g., `sudo systemctl stop jenkins || true`).
- **SIGPIPE under `set -o pipefail`**: Piping a large command into `grep -q` or `head` can cause exit code `141` (`SIGPIPE`). That is why your scripts capture output first (`output="$(...)"`) and match with `<<< "$output"`.
- **Unset variables under `set -u`**: Guard optional variables with `${VAR:-}` (e.g., `${TMP_DIR:-}`, `${SUDO_USER:-}`).
