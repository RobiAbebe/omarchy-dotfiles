# shellcheck shell=bash
# Shared helpers for `dots` and install.sh

DOTS="${DOTS:-$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)}"
HOME_DIR="$DOTS/home"
LINKS="$DOTS/links.txt"
MANIFESTS="$DOTS/manifests"
PATCHES="$DOTS/patches"
OMA="$HOME/.config/omarchy"
BACKUP_DIR="$HOME/.dotfiles-backup/$(date +%Y%m%d-%H%M%S)"
# per-machine record of entries dots has linked here (repair only touches these)
STATE="${XDG_STATE_HOME:-$HOME/.local/state}/dots/linked"
mark_linked() { mkdir -p "$(dirname "$STATE")"; grep -qxF "$1" "$STATE" 2>/dev/null || echo "$1" >>"$STATE"; }
is_linked_here() { grep -qxF "$1" "$STATE" 2>/dev/null; }

if [[ -t 1 ]]; then
  c_b=$'\e[1m' c_g=$'\e[32m' c_y=$'\e[33m' c_r=$'\e[31m' c_d=$'\e[2m' c_0=$'\e[0m'
else
  c_b= c_g= c_y= c_r= c_d= c_0=
fi
step() { printf '%s==>%s %s%s%s\n' "$c_g" "$c_0" "$c_b" "$*" "$c_0"; }
info() { printf '    %s\n' "$*"; }
warn() { printf '%s  ! %s%s\n' "$c_y" "$*" "$c_0" >&2; }
die()  { printf '%s  x %s%s\n' "$c_r" "$*" "$c_0" >&2; exit 1; }

# Entries of links.txt (paths relative to $HOME), skipping comments/blank lines
link_entries() { grep -vE '^\s*(#|$)' "$LINKS" 2>/dev/null || true; }

# Move something out of the way into the backup dir, keeping its path
backup_path() {
  local p="$1" rel="${1#"$HOME"/}"
  mkdir -p "$BACKUP_DIR/$(dirname "$rel")"
  mv "$p" "$BACKUP_DIR/$rel"
  info "${c_d}backed up ~/$rel -> $BACKUP_DIR/$rel${c_0}"
}

# Make ~/<rel> a symlink to $HOME_DIR/<rel>
link_one() {
  local rel="$1" src="$HOME_DIR/$1" dst="$HOME/$1"
  [[ -e "$src" || -L "$src" ]] || { warn "missing in repo: home/$rel (skipped)"; return; }
  if [[ -L "$dst" && "$(readlink "$dst")" == "$src" ]]; then mark_linked "$rel"; return; fi
  if [[ -e "$dst" || -L "$dst" ]]; then backup_path "$dst"; fi
  mkdir -p "$(dirname "$dst")"
  ln -s "$src" "$dst"
  mark_linked "$rel"
  info "linked ~/$rel"
}

# github ssh url -> https, so a fresh machine can clone without keys
https_url() { sed -E 's#^git@github\.com:#https://github.com/#' <<<"$1"; }
