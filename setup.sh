#!/bin/bash
set -e

echo "Setting up dotfiles..."

# Add dotfiles alias to the appropriate shell rc file
ALIAS_LINE="alias dotfiles='git --git-dir=\$HOME/.dotfiles --work-tree=\$HOME/.config'"

if [[ "$SHELL" == *"zsh"* ]]; then
    RC_FILE="$HOME/.zshrc"
elif [[ "$SHELL" == *"bash"* ]]; then
    RC_FILE="$HOME/.bashrc"
else
    echo "Unknown shell: $SHELL - please add the alias manually"
    RC_FILE=""
fi

if [[ -n "$RC_FILE" ]]; then
    if ! grep -q "alias dotfiles=" "$RC_FILE" 2>/dev/null; then
        echo "$ALIAS_LINE" >> "$RC_FILE"
        echo "Added dotfiles alias to $RC_FILE"
    else
        echo "Dotfiles alias already exists in $RC_FILE"
    fi
fi

# Download zellij plugins
mkdir -p ~/.config/zellij/plugins

echo "Downloading zsm plugin..."
curl -sL -o ~/.config/zellij/plugins/zsm.wasm \
  "https://github.com/liam-mackie/zsm/releases/latest/download/zsm.wasm"

echo "Downloading harpoon plugin..."
curl -sL -o ~/.config/zellij/plugins/harpoon.wasm \
  "https://github.com/Nacho114/harpoon/releases/latest/download/harpoon.wasm"

# TypeScript 7 provides the LSP that nvim/lua/plugins/tsgo.lua points at. It has
# to be global: most projects still pin typescript 5.x locally, which has no --lsp.
if command -v npm >/dev/null 2>&1; then
    if [[ "$(tsc --version 2>/dev/null)" == "Version 7."* ]]; then
        echo "TypeScript 7 already installed ($(tsc --version))"
    else
        echo "Installing TypeScript 7 globally..."
        npm install -g typescript@7
    fi
else
    echo "npm not found - install it, then run: npm install -g typescript@7"
fi

echo "Done! Run 'source $RC_FILE' to use the dotfiles alias."
