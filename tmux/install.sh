#!/usr/bin/env bash
# Link every file under tmux/home into $HOME, install the tools the config
# calls, and fetch the tpm plugins. Safe to re-run: a Coder workspace recreates
# its root filesystem on each start, so its login shell runs this again to
# reinstall the apt packages.
set -euo pipefail

here="$(cd "$(dirname "$0")" && pwd)"
src="$here/home"

# A file already at the target is kept beside it as <name>.bak.<epoch>.
link_all() {
  (cd "$src" && find . -type f) | while read -r rel; do
    rel="${rel#./}"
    target="$HOME/$rel"
    mkdir -p "$(dirname "$target")"
    if [ -L "$target" ] && [ "$(readlink "$target")" = "$src/$rel" ]; then
      continue
    fi
    if [ -e "$target" ] || [ -L "$target" ]; then
      mv "$target" "$target.bak.$(date +%s)"
    fi
    ln -s "$src/$rel" "$target"
  done
}

install_packages() {
  [ "$(uname)" = Linux ] || return 0
  local missing=""
  for cmd in tmux fzf nvim; do
    command -v "$cmd" >/dev/null || missing="$missing $cmd"
  done
  [ -n "$missing" ] || return 0
  missing="${missing/nvim/neovim}"
  echo "tmux/install.sh: installing$missing" >&2
  sudo -n apt-get update -qq \
    && sudo -n env DEBIAN_FRONTEND=noninteractive apt-get install -y -qq $missing >/dev/null \
    || echo "tmux/install.sh: could not install$missing; install them by hand" >&2
}

install_plugins() {
  local tpm="$HOME/.tmux/plugins/tpm"
  [ -d "$tpm" ] || git clone -q --depth 1 https://github.com/tmux-plugins/tpm "$tpm"
  "$tpm/bin/install_plugins" >/dev/null || echo "tmux/install.sh: tpm plugin install failed" >&2
}

install_packages
link_all
install_plugins
