# Sourced from ~/.bashrc or ~/.zshrc (the line is added by install.sh).
alias ll='ls -alF'
alias la='ls -A'
alias l='ls -CF'
alias c='clear'
alias vi='nvim'
alias vim='nvim'

case ":$PATH:" in
    *":$HOME/.local/bin:"*) ;;
    *) PATH="$HOME/.local/bin:$PATH" ;;
esac
case ":$PATH:" in
    *":/opt/nvim-linux-x86_64/bin:"*) ;;
    *) PATH="$PATH:/opt/nvim-linux-x86_64/bin" ;;
esac
export PATH

if [ "$TERM" = "xterm-ghostty" ] || [ "$TERM_PROGRAM" = "ghostty" ]; then
    export SNACKS_GHOSTTY=true
fi
