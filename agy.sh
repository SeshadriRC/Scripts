#!/bin/bash

set -e

echo "======================================"
echo " Installing Antigravity CLI"
echo "======================================"

# Install Antigravity CLI
curl -fsSL https://antigravity.google/cli/install.sh | bash

# Add Antigravity to PATH
if ! grep -qF 'export PATH="$HOME/.local/bin:$PATH"' ~/.bashrc; then
    echo '' >> ~/.bashrc
    echo '# Antigravity CLI PATH' >> ~/.bashrc
    echo 'export PATH="$HOME/.local/bin:$PATH"' >> ~/.bashrc
fi

# Add alias
if ! grep -qF "alias agyd=" ~/.bashrc; then
    echo "alias agyd='agy --dangerously-skip-permissions'" >> ~/.bashrc
fi

# Apply changes immediately
export PATH="$HOME/.local/bin:$PATH"
source ~/.bashrc

echo "======================================"
echo " Antigravity setup completed!"
echo "======================================"

# Verify installation
if command -v agy >/dev/null 2>&1; then
    echo "Antigravity CLI: $(command -v agy)"
    echo "Alias: agyd"
else
    echo "ERROR: agy command not found!"
    exit 1
fi
