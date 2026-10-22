#!/bin/bash
# thanks larsks, https://stackoverflow.com/questions/75146772/how-to-detect-os-system-using-bash

# set -e

DOTFILES_DIR="$HOME/dotfiles"
CURRENT_SHELL=$(basename "$SHELL")

if [ -x /opt/nvim-linux-x86_64/bin/nvim ]; then
    echo "skip: NeoVim already exists"
else
    echo "Installing NeoVim"
    curl -LO https://github.com/neovim/neovim/releases/latest/download/nvim-linux-x86_64.tar.gz
    sudo rm -rf /opt/nvim-linux-x86_64
    sudo tar -C /opt -xzf nvim-linux-x86_64.tar.gz
    rm ./nvim-linux-x86_64.tar.gz
fi

if [ "$CURRENT_SHELL" = "zsh" ]; then
    TARGET_FILE="$HOME/.zshrc"
elif [ "$CURRENT_SHELL" = "bash" ]; then
    TARGET_FILE="$HOME/.bashrc"
else
    echo "Your shell is not supported: $CURRENT_SHELL"
    exit 1
fi

read -r -d '' CONTENT << 'EOF'
# from dotfiles
alias ll='ls -alF'
alias la='ls -A'
alias l='ls -CF'
alias c='clear'
alias vi='nvim'
alias vim='nvim'
export PATH="$HOME/.local/bin:$PATH:/opt/nvim-linux-x86_64/bin"
if [ "$TERM" = "xterm-ghostty" ] || [ "$TERM_PROGRAM" = "ghostty" ]; then
    export SNACKS_GHOSTTY=true
fi
EOF

echo "$CONTENT" | while IFS= read -r line || [ -n "$line" ]; do
    if ! grep -Fxq "$line" "$TARGET_FILE"; then
        echo "$line" >> "$TARGET_FILE"
        echo "Added: $line"
    else
        echo "Skipped (already exists): $line"
    fi
done

echo "Configuration update complete for $TARGET_FILE"

source $TARGET_FILE

COURSIER_BIN="$HOME/.local/share/coursier/bin"

if command -v cs > /dev/null 2>&1; then
    echo "skip: coursier already exists"
else
    echo "Installing coursier"
    curl -fL "https://github.com/coursier/launchers/raw/master/cs-x86_64-pc-linux.gz" | gzip -d > cs
    chmod +x cs
    sudo mv cs /usr/local/bin/
    cs setup
fi

if command -v metals > /dev/null 2>&1 || [ -x "$COURSIER_BIN/metals" ]; then
    echo "skip: metals already exists"
else
    echo "Installing metals"
    cs install metals
fi

. /etc/os-release

case $ID in
  ubuntu) echo "Detected distribution : Ubuntu"
	if command -v tmux > /dev/null 2>&1; then
		echo "skip: Tmux already exists"
	else
		echo "Installing Tmux.."
		sudo apt update
		sudo apt install -y tmux
	fi

	PACKAGES_TO_INSTALL=()
	if command -v magick > /dev/null 2>&1 || command -v convert > /dev/null 2>&1; then
		echo "skip: ImageMagick already exists"
	else
		PACKAGES_TO_INSTALL+=("imagemagick")
	fi

	if command -v gs > /dev/null 2>&1; then
		echo "skip: Ghostscript already exists"
	else
		PACKAGES_TO_INSTALL+=("ghostscript")
	fi

	if command -v pdftoppm > /dev/null 2>&1; then
		echo "skip: Poppler utilities already exists"
	else
		PACKAGES_TO_INSTALL+=("poppler-utils")
	fi

	if [ ${#PACKAGES_TO_INSTALL[@]} -ne 0 ]; then
		echo "Installing ${PACKAGES_TO_INSTALL[*]}.."
		sudo apt update
		sudo apt install -y "${PACKAGES_TO_INSTALL[@]}"
	fi
    ;;

  arch) echo "Detected distribution : Arch"
	if command -v tmux > /dev/null 2>&1; then
		echo "skip: Tmux already exists"
	else
		echo "Installing Tmux.."
		yes | sudo pacman -Syu && yes | sudo pacman -S tmux
	fi

	PACKAGES_TO_INSTALL=()
	if command -v magick > /dev/null 2>&1 || command -v convert > /dev/null 2>&1; then
		echo "skip: ImageMagick already exists"
	else
		PACKAGES_TO_INSTALL+=("imagemagick")
	fi

	if command -v gs > /dev/null 2>&1; then
		echo "skip: Ghostscript already exists"
	else
		PACKAGES_TO_INSTALL+=("ghostscript")
	fi

	if command -v pdftoppm > /dev/null 2>&1; then
		echo "skip: Poppler utilities already exists"
	else
		PACKAGES_TO_INSTALL+=("poppler")
	fi

	if [ ${#PACKAGES_TO_INSTALL[@]} -ne 0 ]; then
		echo "Installing ${PACKAGES_TO_INSTALL[*]}.."
		yes | sudo pacman -Syu && yes | sudo pacman -S "${PACKAGES_TO_INSTALL[@]}"
	fi
    ;;

  *) echo "Your distribution is not supported :("
     exit 1  
    ;;
esac

# Ensure ~/.local/bin/magick wrapper exists for ImageMagick 6 compatibility
if ! command -v magick > /dev/null 2>&1 || [ -L "$HOME/.local/bin/magick" ]; then
	mkdir -p "$HOME/.local/bin"
	rm -f "$HOME/.local/bin/magick"
	cat << 'EOF' > "$HOME/.local/bin/magick"
#!/bin/sh
case "$1" in
    identify|convert|mogrify|composite|compare|montage)
        sub="$1"
        shift
        exec "$sub" "$@"
        ;;
    *)
        exec convert "$@"
        ;;
esac
EOF
	chmod +x "$HOME/.local/bin/magick"
	echo "Created ImageMagick 7 compatibility wrapper: ~/.local/bin/magick"
fi

source $DOTFILES_DIR/nvim/install.sh
source $DOTFILES_DIR/tmux/install.sh

