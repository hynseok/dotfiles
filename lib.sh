# Shared helpers for the install scripts.

# link_config SRC DEST: make DEST a symlink to SRC.
# Anything already at DEST is moved to DEST.bak.<timestamp>, never deleted.
link_config() {
    local src="$1" dest="$2" backup

    if [ ! -e "$src" ]; then
        echo "error: $src does not exist" >&2
        return 1
    fi
    if [ "$(readlink -f "$dest")" = "$(readlink -f "$src")" ]; then
        echo "skip: $dest is already linked"
        return 0
    fi
    if [ -e "$dest" ] || [ -L "$dest" ]; then
        backup="$dest.bak.$(date +%Y%m%d-%H%M%S)"
        mv -T "$dest" "$backup" || return 1
        echo "Backed up $dest to $backup"
    fi
    mkdir -p "$(dirname "$dest")" && ln -s "$src" "$dest" && echo "Linked $dest -> $src"
}
