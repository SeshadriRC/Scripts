# Redirection, Pipes, Heredocs & Here-Strings

Redirection controls where a command reads stdin (`0`), writes stdout (`1`), and writes stderr (`2`).

### **Examples from your scripts**

Suppressing output (`docker.sh`, `aws-cli.sh`, etc.):

```bash
if ! command -v aws >/dev/null 2>&1; then
    echo "ERROR: 'aws' was not found on PATH after installation." >&2
    exit 1
fi
```

Suppressing only errors (`Jenkins.sh`):

```bash
output="$(systemctl list-unit-files "$unit" 2>/dev/null || true)"
```

Single-quoted heredoc — **no variable expansion** (`Jenkins.sh`):

```bash
sudo tee /etc/apt/sources.list.d/jenkins.list >/dev/null <<'EOF'
deb [signed-by=/etc/apt/keyrings/jenkins-keyring.asc] https://pkg.jenkins.io/debian-stable binary/
EOF
```

Unquoted heredoc — **expands variables and `$(...)`** (`docker.sh`, `docker-compose.sh`):

```bash
sudo tee /etc/apt/sources.list.d/docker.list >/dev/null <<EOF
deb [arch=$(dpkg --print-architecture) signed-by=/etc/apt/keyrings/docker.asc] https://download.docker.com/linux/ubuntu ${codename} stable
EOF
```

Here-string (`<<<`) to avoid piping (`Jenkins.sh`, `jenkins-docker.sh`):

```bash
grep -q "^${unit}" <<< "$output"
tr ' ' '\n' <<< "$groups_list" | grep -qx docker
```

### **Important operators & commands**

| Operator / Command | Purpose | Used in |
| ------------------ | ------- | ------- |
| `>` | Redirect stdout to a file (overwrites) | `agy.sh` |
| `>>` | Redirect stdout to a file (appends to `~/.bashrc`) | `agy.sh` |
| `>/dev/null` | Discard stdout | All except `Ansible.sh` (14 scripts) |
| `2>/dev/null` | Discard stderr | `Jenkins.sh`, `docker.sh`, `jenkins-docker.sh` |
| `2>&1` | Redirect stderr (`2`) to wherever stdout (`1`) is pointing | All except `Ansible.sh` (14 scripts) |
| `>&2` | Send message to stderr (best practice for `ERROR:` messages) | All except `Ansible.sh` (14 scripts) |
| `\|` | Pipe — sends stdout of left command to stdin of right command | `eksctl.sh`, `jenkins-docker.sh`, `kubectl.sh`, `terraform.sh` |
| `<<'EOF'` | **Quoted heredoc** — literal text, no `$var` or `$(...)` expansion | `Jenkins.sh` |
| `<<EOF` | **Unquoted heredoc** — expands `$var` and `$(...)` inside the block | `docker-compose.sh`, `docker.sh`, `manage-tools.sh`, `terraform.sh` |
| `<<< "$var"` | **Here-string** — feeds a variable directly as stdin without `echo \|` | `Jenkins.sh`, `docker.sh`, `jenkins-docker.sh` |
| `tee file` | Writes stdin to `file` (and stdout). Pair with `sudo tee` because `sudo cmd > file` runs the redirection as your **non-root** user | `Jenkins.sh`, `docker-compose.sh`, `docker.sh`, `terraform.sh` |

### **Classic `sudo` gotcha**

```bash
# WRONG: redirection fails with Permission denied
sudo echo "line" > /etc/apt/sources.list.d/app.list

# RIGHT: tee runs under sudo
sudo tee /etc/apt/sources.list.d/app.list >/dev/null <<< "line"
```
