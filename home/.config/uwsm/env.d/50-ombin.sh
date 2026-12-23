# Give ~/.config/omarchy/bin precedence over packaged omarchy-* commands in the
# Hyprland session (covers menu-launched installs), so the custom Robi logo wins.
_a="$HOME/.config/omarchy/bin"
_b="$(printf '%s\n' "$PATH" | tr ':' '\n' | grep -vxF -- "$_a" | paste -sd:)"
export PATH="$_a:$_b"