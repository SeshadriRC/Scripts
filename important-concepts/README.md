# Important Bash & Linux Concepts

Reference notes for every keyword, operator, and command used across the scripts in `../manual-installations/`.

| Topic | File | Key Concepts Covered | Scripts Covered |
| ----- | ---- | -------------------- | --------------- |
| `case` Statements | [case.md](./case.md) | `case`, `in`, patterns, `;;`, `*)`, `esac` | All 15 scripts |
| Shebang & Strict Mode | [shebang-and-strict-mode.md](./shebang-and-strict-mode.md) | `#!/bin/bash`, `set -e`, `set -euo pipefail`, `DEBIAN_FRONTEND` | All 15 scripts |
| Conditionals | [conditionals.md](./conditionals.md) | `if`, `then`, `elif`, `else`, `fi`, `[[ ... ]]`, `&&`, `\|\|`, test flags | All except `Ansible.sh` |
| Loops | [loops.md](./loops.md) | `while true`, `for ... in`, `do`, `done`, `{1..30}`, `break`, `continue` | All 15 scripts |
| Functions & Scope | [functions-and-scope.md](./functions-and-scope.md) | `local`, `return`, `exit`, `shift`, `source`, `export` | All 15 scripts |
| Variables & Arrays | [variables-arrays-and-expansions.md](./variables-arrays-and-expansions.md) | `$#`, `$@`, `${arr[*]}`, `${VAR:-default}`, `${BASH_SOURCE[0]}`, arrays, `$(...)`, `$((...))` | All except `Ansible.sh` |
| Redirection & Heredocs | [redirection-and-heredocs.md](./redirection-and-heredocs.md) | `>`, `>>`, `>/dev/null`, `2>/dev/null`, `2>&1`, `>&2`, `<<'EOF'`, `<<EOF`, `<<<`, `tee` | All except `Ansible.sh` |
| Traps & Temp Files | [traps-and-temp-files.md](./traps-and-temp-files.md) | `trap ... EXIT INT TERM`, `mktemp -d`, subshells `( ... )` | 8 scripts (see file) |
| Input, Output & Helpers | [input-output-and-helpers.md](./input-output-and-helpers.md) | `read -r -p`, `echo`, `printf`, `command -v`, `dirname`, `basename`, `lsb_release`, `id`, `getent`, `env` | All 15 scripts |
| Text, Archives & Downloads | [text-and-security-tools.md](./text-and-security-tools.md) | `curl`, `wget`, `gpg`, `grep`, `awk`, `tr`, `sha256sum`, `uname`, `tar`, `unzip` | 12 scripts (see file) |
| Linux Admin Commands | [linux-admin-commands.md](./linux-admin-commands.md) | `sudo`, `su`, `apt`/`apt-get`, `dpkg`, `systemctl`, `install`, `chmod`, `usermod`, `gpasswd` | All 15 scripts |
