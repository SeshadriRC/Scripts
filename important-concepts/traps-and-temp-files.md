# Traps, Cleanup & Subshells

Scripts that download installers or create temp directories should always clean up — even on error or `Ctrl+C`.

### **Examples from your scripts**

Cleanup trap (`agy.sh`, `aws-cli.sh`, `eksctl.sh`, `helm.sh`, `kind.sh`, `kubectl.sh`, `npm.sh`, `uvx.sh`):

```bash
TMP_DIR=""

cleanup() {
    if [[ -n "${TMP_DIR:-}" && -d "$TMP_DIR" ]]; then
        rm -rf "$TMP_DIR"
        TMP_DIR=""
    fi
}
trap cleanup EXIT INT TERM
```

Creating a unique temp directory (`aws-cli.sh`):

```bash
TMP_DIR="$(mktemp -d)"
curl -fsSL "$url" -o "${TMP_DIR}/awscliv2.zip"
```

Subshell `( ... )` for isolated `cd` (`eksctl.sh`, `kubectl.sh`):

```bash
(
    cd "$TMP_DIR"
    grep -F "${archive}" eksctl_checksums.txt | sha256sum --check
    tar -xzf "${archive}"
)
```

### **Important keywords & commands**

| Keyword / Command | Purpose | Used in |
| ----------------- | ------- | ------- |
| `trap fn EXIT INT TERM` | Runs `fn` automatically when the script exits normally/on error (`EXIT`), on `Ctrl+C` (`INT`), or on kill (`TERM`) | `agy.sh`, `aws-cli.sh`, `eksctl.sh`, `helm.sh`, `kind.sh`, `kubectl.sh`, `npm.sh`, `uvx.sh` |
| `mktemp -d` | Creates a unique temporary directory under `/tmp` with restrictive permissions (`0700`) — prevents filename collisions and symlink attacks | `agy.sh`, `aws-cli.sh`, `eksctl.sh`, `helm.sh`, `kind.sh`, `kubectl.sh`, `npm.sh`, `uvx.sh` |
| `( ... )` | **Subshell** — runs commands in a child shell so directory changes (`cd`) and variable edits don't leak back to the main script | `eksctl.sh`, `kubectl.sh` |

### **Why reset `TMP_DIR=""` inside `cleanup`?**

- Because these scripts have an interactive `while true` menu, a user might install, uninstall, or exit in one session.
- Clearing `TMP_DIR=""` after removing the directory prevents `cleanup` from targeting an already-deleted path if triggered again on `EXIT`.
- Calling `cleanup` inside `install_*` also frees temp space immediately rather than waiting until the user exits the menu.
