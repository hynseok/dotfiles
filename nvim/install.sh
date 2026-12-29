#! /bin/bash

set -e

DOTFILES_DIR="$HOME/dotfiles"

source $DOTFILES_DIR/nvim/install-lsp.sh

source "$DOTFILES_DIR/lib.sh"
link_config "$DOTFILES_DIR/nvim" "$HOME/.config/nvim"
