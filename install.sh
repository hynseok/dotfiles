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

RC_LINE='if [ -f "$HOME/dotfiles/shell/rc.sh" ]; then . "$HOME/dotfiles/shell/rc.sh"; fi'
if grep -Fxq "$RC_LINE" "$TARGET_FILE" 2> /dev/null; then
    echo "skip: $TARGET_FILE already loads shell/rc.sh"
else
    printf '\n# from dotfiles\n%s\n' "$RC_LINE" >> "$TARGET_FILE"
    echo "Added shell/rc.sh to $TARGET_FILE"
fi

# Load the same PATH for the rest of this script
. "$DOTFILES_DIR/shell/rc.sh"

COURSIER_BIN="$HOME/.local/share/coursier/bin"

# -s: an earlier failed download may have left an empty cs behind
CS_PATH="$(command -v cs)"
if [ -n "$CS_PATH" ] && [ -s "$CS_PATH" ]; then
    echo "skip: coursier already exists"
else
    echo "Installing coursier"
    CS_TMP="$(mktemp -d)"
    if curl -fL "https://github.com/coursier/launchers/raw/master/cs-x86_64-pc-linux.gz" -o "$CS_TMP/cs.gz" &&
        gzip -d "$CS_TMP/cs.gz" && [ -s "$CS_TMP/cs" ] &&
        sudo install -m 755 "$CS_TMP/cs" /usr/local/bin/cs; then
        hash -r
        cs setup
    else
        echo "error: failed to install coursier, run install.sh again to retry" >&2
    fi
    rm -rf "$CS_TMP"
fi

CS_PATH="$(command -v cs)"
if command -v metals > /dev/null 2>&1 || [ -x "$COURSIER_BIN/metals" ]; then
    echo "skip: metals already exists"
elif [ -n "$CS_PATH" ] && [ -s "$CS_PATH" ]; then
    echo "Installing metals"
    cs install metals
else
    echo "skip: metals needs coursier"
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

	# ripgrep: Telescope live_grep, make/gcc: telescope-fzf-native build
	command -v rg > /dev/null 2>&1 || PACKAGES_TO_INSTALL+=("ripgrep")
	command -v make > /dev/null 2>&1 || PACKAGES_TO_INSTALL+=("make")
	command -v gcc > /dev/null 2>&1 || PACKAGES_TO_INSTALL+=("gcc")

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

	# ripgrep: Telescope live_grep, make/gcc: telescope-fzf-native build
	command -v rg > /dev/null 2>&1 || PACKAGES_TO_INSTALL+=("ripgrep")
	command -v make > /dev/null 2>&1 || PACKAGES_TO_INSTALL+=("make")
	command -v gcc > /dev/null 2>&1 || PACKAGES_TO_INSTALL+=("gcc")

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

