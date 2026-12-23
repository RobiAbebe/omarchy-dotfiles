# omarchy-dotfiles

My [Omarchy](https://omarchy.org) setup: Hyprland, the Omarchy shell (bar, plugins, themes, backgrounds), terminals, zsh, nvim and dev tools, plus the package list. One command puts it all back on a fresh Omarchy install.

## Fresh machine

Install Omarchy first, then run:

```bash
git clone https://github.com/RobiAbebe/omarchy-dotfiles ~/dotfiles
~/dotfiles/install.sh              # or: install.sh --no-packages
```

The installer:

1. installs every pacman and AUR package in `manifests/` (`--needed`, so it skips what's already installed)
2. symlinks every path in `links.txt` from `home/` into `$HOME`, moving anything it replaces to `~/.dotfiles-backup/<timestamp>/`
3. clones third-party **themes** and **plugins** at their pinned commits and re-applies my local edits from `patches/`
4. puts `dots` on your PATH, applies the saved theme, and reloads Hyprland and the shell

Log out and back in afterwards so session environment variables take effect.

## Day to day

```bash
dots sync "tweak bar"    # capture changes, scan for secrets, commit and push
dots status              # what changed since the last sync
dots add ~/.config/foo   # start tracking something new
dots forget ~/.config/foo
```

Tracked configs are symlinks into this repo, so an edit anywhere shows up as a git change. `dots sync` also:

- re-pulls a file in when an app replaced its symlink with a regular file (some apps save by writing a new file)
- refreshes the package lists, theme and plugin manifests, and the local-edit patches
- starts tracking any new plugin or theme that isn't a git clone (meaning one I wrote)
- refuses to commit if something looks like a token or private key (uses `gitleaks` if it's installed)

## Layout

```
home/                    mirror of $HOME; everything in here is symlinked into place
links.txt                which paths under home/ get linked
manifests/
  pacman.txt aur.txt     explicitly installed packages
  plugins.tsv            third-party shell plugins: id, git url, pinned commit
  themes.tsv             git-installed themes: name, git url, pinned commit
  external-links.tsv     plugins that packages provide (voxtype, superwhisper)
  theme-current          active theme
patches/plugins/*.patch  my edits to third-party plugins, applied on top of the pinned commit
dots                     the CLI
install.sh               fresh-machine bootstrap
```

## Not included

Secrets, SSH/GPG keys, browser profiles, app caches, `*.bak` files, the local-drop certificate and personal data such as the todo list. Machine-specific bits like `hypr/monitors.lua` are included: adjust them on a new machine with `omarchy hyprland monitor ...`.

Third-party plugins and themes belong to their authors. This repo stores only links to them and small patches.

## License

MIT for my own files (scripts, configs, `robi.*` plugins).
