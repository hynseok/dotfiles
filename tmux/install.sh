DOTFILES_DIR="${DOTFILES_DIR:-$HOME/dotfiles}"
source "$DOTFILES_DIR/lib.sh"
link_config "$DOTFILES_DIR/tmux/tmux.conf" "$HOME/.tmux.conf"
