. /etc/os-release

echo "Installing LSPs.."

TARGET_LINK="$HOME/.local/bin/lua-language-server"

case $ID in
  ubuntu)
	APT_PKGS=()
	command -v clangd > /dev/null 2>&1 || APT_PKGS+=(clangd)
	command -v pylsp > /dev/null 2>&1 || APT_PKGS+=(python3-pylsp)
	if [ ${#APT_PKGS[@]} -gt 0 ]; then
		sudo apt update && sudo apt install -y "${APT_PKGS[@]}"
	else
		echo "skip: clangd, pylsp already exist"
	fi
	if [ ! -e "$TARGET_LINK" ]; then
		LUALS_VERSION="3.17.1"
		LUALS_TARBALL="lua-language-server-${LUALS_VERSION}-linux-x64.tar.gz"
		wget "https://github.com/LuaLS/lua-language-server/releases/download/${LUALS_VERSION}/${LUALS_TARBALL}" -O "$LUALS_TARBALL" && \
		mkdir -p ~/.local/share/lua-lang-server ~/.local/bin && \
		tar --extract --file "$LUALS_TARBALL" -av -C ~/.local/share/lua-lang-server && \
		ln -s ~/.local/share/lua-lang-server/bin/lua-language-server "$TARGET_LINK"
		rm -f "./$LUALS_TARBALL"
	else
		echo "skip: lua-language-server already exists"
	fi
    ;;

  arch) 
	PACMAN_PKGS=()
	for pkg in bear clang lua-language-server python-lsp-server; do
		pacman -Qi "$pkg" > /dev/null 2>&1 || PACMAN_PKGS+=("$pkg")
	done
	if [ ${#PACMAN_PKGS[@]} -gt 0 ]; then
		yes | sudo pacman -Syu && yes | sudo pacman -S "${PACMAN_PKGS[@]}"
	else
		echo "skip: LSPs already exist"
	fi
    ;;

  *) echo "Your distribution is not supported :("
      ;;
esac

