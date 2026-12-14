#!/usr/bin/env bash
set -Eeuo pipefail

# Install or uninstall Antigravity CLI for the current user.
# Usage: ./agy.sh [install|uninstall]

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=lib/common.sh
source "${SCRIPT_DIR}/lib/common.sh"

print_usage() {
    cat <<EOF
Usage: $(basename "$0") [install|uninstall]

Install or uninstall Antigravity CLI (~/.local/bin/agy) and its ~/.bashrc entries.
Runs for the current user (no sudo required).
Defaults to 'install' if no action is provided.
EOF
}

install_agy() {
    local bashrc="${HOME}/.bashrc"
    make_temp_dir

    echo "Installing Antigravity CLI..."
    curl -fsSL https://antigravity.google/cli/install.sh -o "${TMP_DIR}/install-agy.sh"
    bash "${TMP_DIR}/install-agy.sh"

    touch "$bashrc"
    if ! grep -qF 'export PATH="$HOME/.local/bin:$PATH"' "$bashrc"; then
        {
            echo ''
            echo '# Antigravity CLI PATH'
            echo 'export PATH="$HOME/.local/bin:$PATH"'
        } >>"$bashrc"
    fi

    if ! grep -qF "alias agyd=" "$bashrc"; then
        echo "alias agyd='agy --dangerously-skip-permissions'" >>"$bashrc"
    fi

    export PATH="${HOME}/.local/bin:${PATH}"
    verify_command_present agy --version
    echo "Alias configured in ${bashrc}: agyd='agy --dangerously-skip-permissions'"
    echo "Run 'source ~/.bashrc' in your shell to activate PATH/alias changes."
}

uninstall_agy() {
    local bashrc="${HOME}/.bashrc"

    rm -f "${HOME}/.local/bin/agy" "${HOME}/.local/bin/agy."*.old

    if [[ -f "$bashrc" ]]; then
        make_temp_dir
        awk '
            $0 == "# Antigravity CLI PATH" { skip_next_path = 1; next }
            skip_next_path && $0 == "export PATH=\"$HOME/.local/bin:$PATH\"" { skip_next_path = 0; next }
            { skip_next_path = 0 }
            $0 ~ /^alias agyd=/ { next }
            { print }
        ' "$bashrc" > "${TMP_DIR}/bashrc.clean"
        chmod --reference="$bashrc" "${TMP_DIR}/bashrc.clean"
        mv "${TMP_DIR}/bashrc.clean" "$bashrc"
        echo "Cleaned Antigravity CLI entries from ${bashrc}."
    fi

    if [[ -e "${HOME}/.local/bin/agy" ]]; then
        echo "ERROR: ${HOME}/.local/bin/agy still exists." >&2
        exit 1
    fi
    verify_command_absent agy
    echo "Note: Antigravity user data in ~/.gemini/antigravity-cli (if any) was preserved."
}

parse_action "$@"
init_logging "agy" "${XDG_STATE_HOME:-${HOME}/.local/state}/agy-${ACTION}.log"
case "$ACTION" in
    install)   install_agy ;;
    uninstall) uninstall_agy ;;
esac
finish_script "agy"
