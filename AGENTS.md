# Scripts Repository Conventions

## New or Updated Tool Scripts (`manual-installations/*.sh`)
- Match the structure of `manual-installations/Ansible.sh`: header block, section dividers, numbered `[x/N]` progress banners, dedicated `install_*` / `uninstall_*` functions, and interactive `while true` menu.
- Keep scripts self-contained (no `lib/common.sh` dependency), use `set -euo pipefail`, `read -r -p`, `trap cleanup EXIT INT TERM` when using `mktemp -d`, `DEBIAN_FRONTEND=noninteractive` on apt calls, and `sudo tee` for root-owned file writes.
- Include optional non-interactive `install|uninstall|--help` CLI dispatch before the menu loop.
- Register the new tool in `manual-installations/manage-tools.sh` (`INSTALL_ORDER`, `UNINSTALL_ORDER`, `list_tools`) if applicable.

## Concept Documentation (`important-concepts/`)
- Whenever adding or modifying a `.sh` script, scan it for any Bash keywords, operators, expansions, or Linux commands not already documented in `important-concepts/` (following the style of `important-concepts/case.md`).
- Update the matching concept guide (or create a new `.md` file if it's a new topic), add the script filename to the **Used in** column, and keep `important-concepts/README.md` in sync.
- Do not modify `important-concepts/case.md` or `manual-installations/Ansible.sh` unless explicitly asked.

## Validation Before Pushing
- Run `bash -n manual-installations/*.sh` and smoke-test `--help` and menu exit on any new or changed script.
- Confirm no leftover `lib/common.sh` references and no broken links in `important-concepts/README.md`.

## Quick Prompt for Adding a New Script

```text
I added manual-installations/<script>.sh. Update it to match our repo conventions, document any new concepts with source filenames in important-concepts/, register it in manage-tools.sh, and push to origin/main.
```
