# Loops (`while`, `for`, `break`, `continue`)

Loops repeat blocks of commands — either indefinitely (interactive menus), over a list/array, or a fixed number of retry attempts.

### **Syntax**

```bash
while condition
do
    # Commands
done

for item in list
do
    # Commands
done
```

### **Examples from your scripts**

Infinite menu loop (all scripts, e.g., `Ansible.sh`):

```bash
while true
do
    echo "1. Install Ansible"
    echo "2. Uninstall Ansible"
    echo "3. Exit"
    read -r -p "Enter your choice [1-3]: " choice
    # ... case statement ...
done
```

Polling retry loop with brace expansion and `break` (`Jenkins.sh`, `jenkins-docker.sh`):

```bash
local attempt
for attempt in {1..30}; do
    if systemctl is-active --quiet jenkins; then
        break
    fi
    sleep 2
done
```

Iterating over an array (`docker.sh`):

```bash
for pkg in "${conflicts[@]}"; do
    if dpkg -s "$pkg" >/dev/null 2>&1; then
        to_remove+=("$pkg")
    fi
done
```

Skipping an iteration with `continue` (`manage-tools.sh`):

```bash
if ! id -u jenkins >/dev/null 2>&1; then
    echo "[${index}/${total}] Skipping 'jenkins-docker': user 'jenkins' not found."
    skipped+=("$tool")
    continue
fi
```

### **Important keywords**

| Keyword | Purpose | Used in |
| ------- | ------- | ------- |
| `while` | Repeats as long as the condition exits `0` | All 15 scripts |
| `true` | Builtin that always returns exit code `0` (creates an infinite loop with `while true`) | All 15 scripts |
| `for` / `in` | Iterates over each word/element in a list or array | All except `Ansible.sh` (`in` also in `case ... in` across all 15) |
| `do` / `done` | Opens and closes a loop body (`for`, `while`, `until`) | All 15 scripts |
| `{1..30}` | **Brace expansion** — generates numbers `1` through `30` without spawning `seq` | `Jenkins.sh`, `jenkins-docker.sh` |
| `break` | Exits the nearest enclosing loop immediately | `Jenkins.sh`, `jenkins-docker.sh` |
| `continue` | Skips the rest of the current iteration and starts the next one | `manage-tools.sh` |

### **Production tip**

- Always quote `"${array[@]}"` in `for item in "${array[@]}"` so elements containing spaces aren't split into separate words.
- Add a bounded timeout (`{1..30}` + `sleep 2` = 60s max) to health-check loops so scripts never hang forever waiting for a broken service.
