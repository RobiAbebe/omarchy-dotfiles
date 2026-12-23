# ─────────────────────────────────────────────
#  Zsh Configuration - Power User Setup
# ─────────────────────────────────────────────

# ── PATH overrides ──────────────────────────
# User overrides for omarchy-* commands (e.g. custom Robi terminal logo) take precedence.
# Always move the override dir to the front, even if something reordered PATH later.
_a="$HOME/.config/omarchy/bin"
_b="$(printf '%s\n' "$PATH" | tr ':' '\n' | grep -vxF -- "$_a" | paste -sd:)"
export PATH="$_a:$_b"

# ── Options ──────────────────────────────────
setopt AUTO_CD              # cd without typing cd
setopt AUTO_PUSHD           # cd pushes to dirstack
setopt PUSHD_IGNORE_DUPS    # don't push duplicates
setopt PUSHD_SILENT         # don't print dirstack
setopt CORRECT              # command spelling correction
setopt CORRECT_ALL          # correct all arguments
setopt HIST_IGNORE_DUPS     # no duplicate history entries
setopt HIST_IGNORE_SPACE    # don't save commands starting with space
setopt HIST_REDUCE_BLANKS   # remove superfluous blanks
setopt HIST_VERIFY          # show command before executing
setopt SHARE_HISTORY        # share history across sessions
setopt INTERACTIVE_COMMENTS # allow # comments in interactive shell
setopt NO_BEEP              # silence terminal bell
setopt GLOB_DOTS            # include dotfiles in globbing
setopt EXTENDED_GLOB        # extended globbing patterns
setopt NO_LIST_BEEP         # no beep on completion

# ── History ──────────────────────────────────
HISTFILE=~/.zsh_history
HISTSIZE=100000
SAVEHIST=100000

# ── Completion System ────────────────────────
autoload -Uz compinit && compinit
autoload -Uz colors && colors

zstyle ':completion:*' menu select                          # arrow-key menu
zstyle ':completion:*' matcher-list 'm:{a-zA-Z}={A-Za-z}'  # case-insensitive
zstyle ':completion:*' list-colors "${(s.:.)LS_COLORS}"     # colored completion
zstyle ':completion:*' squeeze-slashes true                 # /u/l/p -> /usr/lib/python
zstyle ':completion:*' use-cache on
zstyle ':completion:*' cache-path ~/.cache/zsh/compcache
zstyle ':completion:*' group-name ''                        # group by type
zstyle ':completion:*:descriptions' format '%F{green}── %d ──%f'
zstyle ':completion:*:warnings' format '%F{red}No matches%f'

# ── FZF ──────────────────────────────────────
export FZF_DEFAULT_COMMAND='fd --type f --hidden --follow --exclude .git --exclude node_modules --exclude .cache'
export FZF_CTRL_T_COMMAND="$FZF_DEFAULT_COMMAND"
export FZF_ALT_C_COMMAND='fd --type d --hidden --follow --exclude .git --exclude node_modules --exclude .cache'
export FZF_DEFAULT_OPTS='
  --height 60%
  --layout=reverse
  --border sharp
  --info inline-right
  --prompt "❯ "
  --pointer "▶"
  --marker "✔"
  --color=fg:#cdd6f4,bg:#1e1e2e,hl:#f38ba8
  --color=fg+:#cdd6f4,bg+:#313244,hl+:#f38ba8
  --color=info:#cba6f7,prompt:#f38ba8,pointer:#f5e0dc
  --color=marker:#a6e3a1,spinner:#f5e0dc,header:#f38ba8'

# fzf-tab completion (if installed)
[[ -d /usr/share/zsh/plugins/fzf-tab ]] && source /usr/share/zsh/plugins/fzf-tab/fzf-tab.plugin.zsh 2>/dev/null

# ── Zoxide (smarter cd) ─────────────────────
eval "$(zoxide init zsh)"

# ── Aliases ──────────────────────────────────

# ls -> eza (modern ls)
alias ls='eza --group-directories-first --icons=auto'
alias ll='eza -la --group-directories-first --icons=auto --git'
alias lt='eza -T --group-directories-first --icons=auto --git-ignore'
alias la='eza -a --group-directories-first --icons=auto'
alias l='eza -l --group-directories-first --icons=auto'

# cat -> bat (with style)
alias cat='bat --paging=never --style=auto'

# grep -> ripgrep
alias grep='rg'

# find -> fd
alias find='fd'

# cd -> zoxide
alias cd='z'

# tree with eza
alias tree='eza --tree --level=3 --group-directories-first --icons=auto --git-ignore'

# git
alias gs='git status'
alias ga='git add'
alias gc='git commit'
alias gp='git push'
alias gl='git log --oneline --graph --decorate -20'
alias gd='git diff'
alias gco='git checkout'
alias gb='git branch'
alias gpl='git pull'
alias gst='git stash'
alias gsp='git stash pop'

# system
alias df='df -h'
alias du='du -h'
alias free='free -h'
alias lsblk='lsblk -o NAME,SIZE,TYPE,FSTYPE,MOUNTPOINT,MODEL'

# navigation
alias ..='cd ..'
alias ...='cd ../..'
alias ....='cd ../../..'
alias .....='cd ../../../..'
alias -- -='cd -'

# safety
alias rm='rm -iv'
alias cp='cp -iv'
alias mv='mv -iv'
alias ln='ln -iv'
alias mkdir='mkdir -pv'

# quick edit
alias zshrc='$EDITOR ~/.zshrc'
alias reload='source ~/.zshrc'

# python
alias py='python'
alias py3='python3'
alias pip='pip3'

# docker
alias dk='docker'
alias dkps='docker ps'
alias dkc='docker compose'
alias dkup='docker compose up -d'
alias dkdown='docker compose down'
alias dklog='docker compose logs -f'

# ── Functions ────────────────────────────────

# Create directory and cd into it
mkcd() { mkdir -p "$1" && cd "$1" }

# Extract any archive
extract() {
  if [ -f "$1" ]; then
    case "$1" in
      *.tar.bz2) tar xjf "$1" ;;
      *.tar.gz)  tar xzf "$1" ;;
      *.tar.xz)  tar xJf "$1" ;;
      *.bz2)     bunzip2 "$1" ;;
      *.rar)     unrar x "$1" ;;
      *.gz)      gunzip "$1" ;;
      *.tar)     tar xf "$1" ;;
      *.tbz2)    tar xjf "$1" ;;
      *.tgz)     tar xzf "$1" ;;
      *.zip)     unzip "$1" ;;
      *.Z)       uncompress "$1" ;;
      *.7z)      7z x "$1" ;;
      *)         echo "'$1' cannot be extracted via extract()" ;;
    esac
  else
    echo "'$1' is not a valid file"
  fi
}

# Quick file search with fzf
ff() {
  local file
  file=$(fzf --preview 'bat --color=always --style=numbers --line-range=:200 {}')
  if [ -n "$file" ]; then
    echo "$file"
  fi
}

# Quick cd with fzf
fcd() {
  local dir
  dir=$(find ${1:-.} -type d -not -path '*/\.*' 2>/dev/null | fzf --preview 'ls -la {}')
  if [ -n "$dir" ]; then
    cd "$dir"
  fi
}

# Git commit browser
glog() {
  git log --oneline --graph --decorate | fzf --preview 'git show {1}' --bind 'enter:execute(git show {1})'
}

# Show PATH nicely
path() {
  echo "$PATH" | tr ':' '\n' | nl
}

# Disk usage of current dir
usage() {
  du -sh "$1" 2>/dev/null | awk '{print $1}'
}

# ── Plugins (continued) ──────────────────────

# Enable fzf-tab (replaces zsh completions with fzf)
if [[ -d /usr/share/zsh/plugins/fzf-tab ]]; then
  source /usr/share/zsh/plugins/fzf-tab/fzf-tab.plugin.zsh
  # Use eza in fzf-tab
  zstyle ':fzf-tab:complete:cd:*' fzf-preview 'ls --color=always $realpath'
  zstyle ':fzf-tab:complete:__zoxide_z:*' fzf-preview 'ls --color=always $realpath'
fi

# ── Plugins (MUST be loaded last) ────────────
source /usr/share/zsh/plugins/zsh-autosuggestions/zsh-autosuggestions.zsh
source /usr/share/zsh/plugins/zsh-history-substring-search/zsh-history-substring-search.zsh
source /usr/share/zsh/plugins/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh

# ── Keybindings (after plugins) ──────────────
bindkey -e  # emacs mode (default)
bindkey '^[[A' history-substring-search-up    # arrow up
bindkey '^[[B' history-substring-search-down  # arrow down
bindkey '^[[H' beginning-of-line              # Home
bindkey '^[[F' end-of-line                    # End
bindkey '^[[3~' delete-char                   # Delete
bindkey '^[OF' end-of-line                    # End (alt)
bindkey '^[[1;5C' forward-word                # Ctrl+Right
bindkey '^[[1;5D' backward-word               # Ctrl+Left
bindkey '^[[3;5~' kill-word                   # Ctrl+Delete
bindkey '^H' backward-kill-word               # Ctrl+Backspace
bindkey '^[[Z' reverse-menu-complete          # Shift+Tab

# ── Prompt ───────────────────────────────────
# Starship prompt
eval "$(starship init zsh)"

# ── Welcome ──────────────────────────────────
# Only show on first terminal of session
if [[ -z "$ZSH_WELCOME_SHOWN" ]]; then
  export ZSH_WELCOME_SHOWN=1
fi
export ADB=~/platform-tools/adb
