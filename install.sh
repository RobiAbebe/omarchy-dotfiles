#!/usr/bin/env bash
# Restore this Omarchy setup on a fresh machine.
#
#   git clone https://github.com/RobiAbebe/omarchy-dotfiles ~/dotfiles
#   ~/dotfiles/install.sh            # everything
#   ~/dotfiles/install.sh --no-packages
#
set -euo pipefail
DOTS="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
export DOTS
source "$DOTS/lib/common.sh"

PACKAGES=1
for a in "$@"; do
  case "$a" in
    --no-packages) PACKAGES=0 ;;
    -h|--help) sed -n '2,7p' "$0"; exit 0 ;;
    *) die "unknown option: $a" ;;
  esac
done

command -v omarchy >/dev/null || warn "omarchy not found - this repo expects a fresh Omarchy install"
command -v git >/dev/null || die "git is required"

((PACKAGES)) && "$DOTS/dots" packages
"$DOTS/dots" link
"$DOTS/dots" restore

step "Private per-machine files"
[[ -e "$HOME/.XCompose.local" ]] || { : >"$HOME/.XCompose.local"; info "created ~/.XCompose.local (put private compose entries here)"; }
if ! git config --file "$HOME/.config/git/config.local" user.email >/dev/null 2>&1; then
  warn "set your git identity:  git config --file ~/.config/git/config.local user.name 'NAME'"
  warn "                        git config --file ~/.config/git/config.local user.email 'EMAIL'"
fi

step "Installing the dots command"
mkdir -p "$HOME/.local/bin"
ln -sfn "$DOTS/dots" "$HOME/.local/bin/dots"
info "~/.local/bin/dots"

if [[ -s "$DOTS/manifests/theme-current" ]] && command -v omarchy >/dev/null; then
  theme="$(cat "$DOTS/manifests/theme-current")"
  step "Applying theme: $theme"
  omarchy theme set "$theme" || warn "could not set theme '$theme'"
fi

if [[ -n "${HYPRLAND_INSTANCE_SIGNATURE:-}" ]]; then
  step "Reloading desktop"
  hyprctl reload >/dev/null || true
  omarchy restart shell >/dev/null 2>&1 || true
fi

step "Done"
info "Anything replaced was moved to ~/.dotfiles-backup/"
info "Log out and back in so session env vars (uwsm/env.d, environment.d) apply."
