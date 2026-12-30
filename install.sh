#!/bin/sh

set -eu

usage() {
  printf 'Usage: ./install.sh [--update]\n' >&2
  exit 2
}

[ "$#" -le 1 ] || usage
case "${1:-}" in
  "") mode=install ;;
  --update) mode=update ;;
  *) usage ;;
esac

if ! command -v nvim >/dev/null; then
  printf 'nvim is not on PATH\n' >&2
  exit 1
fi

source_dir=$(CDPATH= cd "$(dirname "$0")" && pwd -P)
target=${XDG_CONFIG_HOME:-"$HOME/.config"}/nvim

if [ "$target" = "$source_dir" ]; then
  printf 'Refusing to install over the source checkout: %s\n' "$target" >&2
  exit 1
fi

if [ "$mode" = install ]; then
  data_dir=${XDG_DATA_HOME:-"$HOME/.local/share"}/nvim
  state_dir=${XDG_STATE_HOME:-"$HOME/.local/state"}/nvim
  cache_dir=${XDG_CACHE_HOME:-"$HOME/.cache"}/nvim

  printf 'Removing existing Neovim config and runtime data:\n'
  printf '  %s\n' "$target" "$data_dir" "$state_dir" "$cache_dir"
  rm -rf "$target" "$data_dir" "$state_dir" "$cache_dir"
else
  rm -rf "$target/lua"
fi

mkdir -p "$target"
cp "$source_dir/init.lua" "$source_dir/lazy-lock.json" "$source_dir/stylua.toml" "$target/"
cp -R "$source_dir/lua" "$target/lua"

printf 'Restoring plugins from lazy-lock.json\n'
NVIM_APPNAME=nvim nvim --headless "+Lazy! restore" "+Lazy! clean" +qa
printf '\nInstalling missing Mason tools\n'
NVIM_APPNAME=nvim nvim --headless +MasonToolsInstallSync +qa

printf '\nInstalled AsheNVim to %s\n' "$target"
