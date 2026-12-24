# Text Processing, Archives & Download Tools

Utilities used to download releases, verify integrity, inspect text/config files, and extract archives.

### **Examples from your scripts**

Downloading and verifying SHA-256 checksums (`eksctl.sh`, `kubectl.sh`):

```bash
curl -fsSL "${base_url}/${archive}" -o "${TMP_DIR}/${archive}"
curl -fsSL "${base_url}/eksctl_checksums.txt" -o "${TMP_DIR}/eksctl_checksums.txt"

(
    cd "$TMP_DIR"
    grep -F "${archive}" eksctl_checksums.txt | sha256sum --check
    tar -xzf "${archive}"
)
```

Idempotent config edits with `grep` and `awk` (`agy.sh`):

```bash
if ! grep -qF 'export PATH="$HOME/.local/bin:$PATH"' "$bashrc"; then
    echo 'export PATH="$HOME/.local/bin:$PATH"' >>"$bashrc"
fi

awk '
    $0 == "# Antigravity CLI PATH" { skip_next_path = 1; next }
    skip_next_path && $0 == "export PATH=\"$HOME/.local/bin:$PATH\"" { skip_next_path = 0; next }
    { skip_next_path = 0 }
    $0 ~ /^alias agyd=/ { next }
    { print }
' "$bashrc" > "${TMP_DIR}/bashrc.clean"
```

Checking exact group membership (`jenkins-docker.sh`):

```bash
groups_list="$(id -nG jenkins 2>/dev/null || true)"
tr ' ' '\n' <<< "$groups_list" | grep -qx docker
```

Detecting CPU architecture (`aws-cli.sh`, `eksctl.sh`, `kind.sh`, `kubectl.sh`):

```bash
machine="$(uname -m)"
```

### **Important tools & flags**

| Tool / Flag | Purpose | Used in |
| ----------- | ------- | ------- |
| `curl -fsSL url -o file` | `-f` fail on HTTP errors, `-s` silent, `-S` show errors on failure, `-L` follow redirects | `Jenkins.sh`, `agy.sh`, `aws-cli.sh`, `docker-compose.sh`, `docker.sh`, `eksctl.sh`, `helm.sh`, `kind.sh`, `kubectl.sh`, `npm.sh`, `uvx.sh` |
| `wget -qO file` / `wget -qO-` | `-q` quiet, `-O file` writes to `file`, `-O-` streams to stdout (for piping into `gpg --dearmor`) | `Jenkins.sh`, `terraform.sh` |
| `gpg --yes --dearmor -o file` | Converts ASCII-armored PGP key to binary keyring format for APT `signed-by`; `--yes` overwrites idempotently without prompting | `terraform.sh` |
| `grep -q` | Quiet mode — prints nothing, signals match via exit code (`0` found, `1` not found) | `Jenkins.sh`, `docker.sh`, `jenkins-docker.sh` |
| `grep -qF` | Quiet + fixed-string match (disables regex so `$`, `.`, `"` are treated literally) | `agy.sh` |
| `grep -F` | Fixed-string match | `eksctl.sh` |
| `grep -qx` | Quiet + matches the **entire line** exactly (so `docker` won't match `docker-users`) | `jenkins-docker.sh` |
| `awk` | Pattern-scanning and text-processing language used to filter/rewrite `~/.bashrc` lines | `agy.sh` |
| `tr ' ' '\n'` | Translates characters (here: spaces to newlines, one group per line) | `jenkins-docker.sh` |
| `sha256sum --check` | Validates downloaded file integrity against its published SHA-256 hash | `eksctl.sh`, `kubectl.sh` |
| `uname -m` | Prints machine hardware name (`x86_64` / `aarch64`) | `aws-cli.sh`, `eksctl.sh`, `kind.sh`, `kubectl.sh` |
| `tar -xzf file.tar.gz` | Extracts a gzip-compressed tar archive (`-x` extract, `-z` gzip, `-f` file) | `eksctl.sh` (`tar` apt pkg ensured in `helm.sh` too) |
| `unzip -q file.zip -d dir` | Quietly extracts a zip archive into `dir` | `aws-cli.sh` |

### **Security note**

- Always use `curl -fsSL` (not just `curl -sL`): without `-f`, a `404` HTML error page gets saved with exit code `0` and later executed or extracted.
- Prefer checksum verification (`sha256sum --check`) for binary downloads whenever upstream publishes hashes.
