#
# Lazy loading
#
if [[ ! -d "${ZSH_DEFER_HOME:=$HOME/.zsh_defer}" ]]; then
  git clone https://github.com/romkatv/zsh-defer $ZSH_DEFER_HOME
fi


#
# Zsh Configurations
#

## Key Bindings
bindkey -e

## Options
setopt auto_cd
setopt interactive_comments
setopt hist_expire_dups_first
setopt hist_find_no_dups
setopt hist_ignore_all_dups
setopt hist_ignore_dups
setopt hist_ignore_space
setopt hist_reduce_blanks
setopt share_history
HISTFILE=~/.zsh_history
HISTORY_IGNORE="(l[sal]|cd|clear|exit|lg|pwd|z|*<<*|*assume-role-with-saml*)"
HISTSIZE=10000
SAVEHIST=5000

## Completions
# Where home.packages lands: the per-user profile under nix-darwin, ~/.nix-profile
# under standalone home-manager. /run/current-system/sw keeps only what
# nix-darwin itself installs.
hm_profile=(/etc/profiles/per-user/$USER(N) $HOME/.nix-profile(N))
fpath=(
  $XDG_DATA_HOME/zsh/site-functions(N)
  $GOPATH/src/github.com/wbingli/zsh-claudecode-completion(N)
  $hm_profile[1]/share/zsh/site-functions(N)
  /run/current-system/sw/share/zsh/site-functions(N)
  $fpath
)
zstyle ':completion:*' matcher-list 'm:{[:lower:]}={[:upper:]}' 'm:{[:upper:]}={[:lower:]}' 'r:|=*' 'l:|=*'
zstyle ':completion:*' menu select
zstyle ':completion:*' format ' %F{yellow}-- %d --%f'
zstyle ':completion:*' group-name ''
zstyle ':completion:*' squeeze-slashes yes
zstyle ':completion:*:matches' group 'yes'
zstyle ':completion:*:*:*:users' ignored-patterns '_*' root daemon nobody
zstyle ':completion:*:(ssh|scp):*' group-order users files all-files hosts-domain hosts-host hosts-ipaddr
zstyle ':completion:*:(ssh|scp):*:hosts' ignored-patterns loopback ip6-loopback broadcasthost
zstyle ':completion:*' completer _complete _approximate
zstyle ':completion:*:approximate:*' max-errors 1 numeric
autoload -Uz $ZSH_DEFER_HOME/zsh-defer
autoload -Uz compinit && zsh-defer compinit


#
# Plugins
#
__load_plugins() {
  source "$hm_profile[1]/share/zsh/plugins/zsh-autosuggestions/zsh-autosuggestions.zsh"
  source "$hm_profile[1]/share/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh"
  source "$hm_profile[1]/share/zsh/plugins/you-should-use/you-should-use.plugin.zsh"
  eval "$(atuin init --disable-up-arrow zsh)"
  eval "$(direnv hook zsh)"
  eval "$(fzf --zsh)"
  eval "$(mise activate zsh)"
  eval "$(wt config shell init zsh)"
  eval "$(zoxide init zsh)"
}
zsh-defer __load_plugins


#
# Functions
#
zshexit() {
  (($? >= 128)) && exit 0
}

gi() {
  curl -sLw "\n" https://www.gitignore.io/api/$@ ;
}

y() {
  local tmp="$(mktemp -t "yazi-cwd.XXXXXX")" cwd
  yazi "$@" --cwd-file="$tmp"
  if cwd="$(command cat -- "$tmp")" && [ -n "$cwd" ] && [ "$cwd" != "$PWD" ]; then
    builtin cd -- "$cwd"
  fi
  rm -f -- "$tmp"
}

.sync() {
  local dotfiles_dir=$DOTFILES ret=0 darwin_rebuild=/run/current-system/sw/bin/darwin-rebuild
  local home_manager=$HOME/.nix-profile/bin/home-manager

  pushd -q "$dotfiles_dir" || return 1

  # Pull the latest changes from the remote repository
  git pull || { popd -q; return 1; }

  # Rebuild from the flake. On macOS that is nix-darwin: Nix packages,
  # Homebrew casks and the Mac App Store apps all come from nix/modules, and
  # sudo resets PATH, so darwin-rebuild has to be called by its absolute path.
  # On Linux it is a standalone home-manager, which needs no sudo and finds its
  # configuration by "$USER@$(hostname -s)".
  #
  # Dotfiles come from home-manager either way, so the rebuild is the whole of
  # .sync -- a machine with neither has nothing to sync and needs its
  # install.*.sh first.
  if [[ -x $darwin_rebuild ]]; then
    sudo $darwin_rebuild switch --flake "$dotfiles_dir/nix" || ret=$?
  elif [[ -x $home_manager ]]; then
    $home_manager switch -b hm-bak --flake "$dotfiles_dir/nix" || ret=$?
  else
    print -u2 ".sync: no darwin-rebuild or home-manager here; run ./install.${${OSTYPE%%[0-9]*}%%-*}.sh first"
    ret=1
  fi

  popd -q
  return $ret
}

## ZLE Widgets
git-repos() {
  local repo
  repo=$(ghq list | fzf \
    --height=40% \
    --reverse \
    --prompt="> " \
    --preview="bat --color=always --language=markdown $(ghq root)/{}/README.md" \
  )
  zle reset-prompt
  [[ -z "$repo" ]] && return
  BUFFER="builtin cd -- $(ghq root)/${repo}"
  zle accept-line
}
zle -N git-repos
bindkey '^G' git-repos         # ctrl+g for repos

# The session picker below works both as a ZLE widget and as a plain command.
# $WIDGET is only set while a widget runs, so it tells the two apart: from a
# widget a TTY-taking command has to go through BUFFER and accept-line, while
# called by name the function already owns the TTY and can run it directly.
# Binding or unbinding a key then needs no change to the body
tmux-sessions() {
  local session
  session=$(tmux list-sessions 2>/dev/null | fzf \
    --height=40% \
    --reverse \
    --prompt="> " \
    --preview='tmux capture-pane -ep -t $(echo {} | cut -d: -f1)' \
    --preview-window=right:50%:follow \
  | cut -d: -f1)
  [[ -n "$WIDGET" ]] && zle reset-prompt
  [[ -z "$session" ]] && return
  if [[ -n "$TMUX" ]]; then
    tmux switch-client -t "$session"
  elif [[ -n "$WIDGET" ]]; then
    BUFFER="tmux attach -t ${(q)session}"
    zle accept-line
  else
    tmux attach -t "$session"
  fi
}
zle -N tmux-sessions

# Fill a Bitwarden password into the command line (no Enter, nothing on the clipboard)
bw-fill() {
  local id pw
  # Without a session bw prompts for the master password and crashes when cancelled
  if [[ -z "$BW_SESSION" ]]; then
    zle -M 'bw: locked. Run: export BW_SESSION=$(bw unlock --raw)'
    return
  fi
  # Names are not unique, so pick by id. Columns: name, user, id, uri, has-totp, note, updated;
  # the preview shows user, password, TOTP etc. (fetched on demand by bw, so no secrets in argv or the list)
  id=$(bw --nointeraction list items | jq -r '.[] | select(.login.password != null) | [.name, (.login.username // ""), .id, (.login.uris[0].uri // ""), (if .login.totp then 1 else 0 end), (((.notes // "") | split("\n")[0]) // "" | gsub("\t"; " ")), .revisionDate[:10]] | @tsv' \
    | fzf --height=40% --reverse --prompt="> " --delimiter=$'\t' --with-nth=1 \
      --preview='printf "user: %s\npass: %s\nuri:  %s\nnote: %s\nupd:  %s\n" {2} "$(bw --nointeraction get password {3})" {4} {6} {7}; [[ {5} == 1 ]] && printf "totp: %s\n" "$(bw --nointeraction get totp {3})"' \
      --preview-window=right:50%:hidden --bind='alt-p:toggle-preview' | cut -f3)
  zle reset-prompt
  [[ -z "$id" ]] && return
  pw=$(bw --nointeraction get password "$id") && LBUFFER+="$pw"
}
zle -N bw-fill
bindkey '^\' bw-fill          # ctrl+\ for Bitwarden (Rex sends it for ctrl+shift+b)

#
# Aliases
#
alias chafa='chafa --format=kitty'
alias cisco='/opt/cisco/secureclient/bin/vpn'
alias claudep="CLAUDECODE= MAX_THINKING_TOKENS=0 claude --print --no-session-persistence --model haiku --tools='' --disable-slash-commands --setting-sources='' --system-prompt=''"
alias codexp='codex exec --ephemeral --skip-git-repo-check --sandbox read-only --ignore-user-config --disable shell_tool --disable apps --disable plugins --disable hooks --config model="gpt-6-luna" --config web_search="disabled" --config model_reasoning_effort="low" 2>/dev/null'
alias cp='cp -i'
alias curl='curl --silent'
alias d='docker'
alias dc='docker compose'
alias dcd='docker compose down'
alias dctx='docker context'
alias dcu='docker compose up'
alias dex='docker exec --interactive --tty'
alias di='docker images'
alias dl='docker logs'
alias dlf='docker logs --follow'
alias dps='docker ps'
alias dpsa='docker ps --all'
alias drm='docker rm'
alias drmi='docker rmi'
alias drun='docker run --interactive --tty --rm'
alias dstart='docker start'
alias dstop='docker stop'
alias g='git'
alias ga='git add'
alias gb='git branch'
alias gcg='YSU_IGNORED_ALIASES=("g" "gf") && git fetch --prune && git switch main && git reset --hard origin/main && git branch -vv | awk "/: gone]/{print (\$1 == \"*\" || \$1 == \"+\") ? \$2 : \$1}" | xargs --no-run-if-empty git branch --delete --force && unset YSU_IGNORED_ALIASES'
alias gc='git commit'
alias gco='git checkout'
alias gd='git diff'
alias gf='git fetch'
alias ghce='gh copilot explain'
alias ghcs='gh copilot suggest'
alias gl='git log --graph --pretty=format:"%x09%C(blue)%h %C(magenta)%an%C(auto)%d%C(reset) %s %C(green)(%cr)"'
alias gm='git merge'
alias gp='git push'
alias gpf='git push --force-with-lease'
alias gpl='git pull'
alias grh='git reset'
alias grb='git rebase'
alias grs='git restore'
alias gst='git status'
alias gsta='git stash'
alias gsw='git switch'
alias gwt='git worktree'
alias k='kubectl'
alias kaf='kubectl apply --filename'
alias kcat='docker run --interactive --rm --platform linux/amd64 edenhill/kcat:1.7.1'
alias kctx='kubectl config use-context'
alias kd='kubectl describe'
alias kdd='kubectl describe deployment'
alias kdel='kubectl delete'
alias kdp='kubectl describe pod'
alias kds='kubectl describe service'
alias kex='kubectl exec --stdin --tty'
alias kg='kubectl get'
alias kgd='kubectl get deployments'
alias kgi='kubectl get ingresses'
alias kgn='kubectl get nodes'
alias kgp='kubectl get pods'
alias kgs='kubectl get services'
alias kl='kubectl logs'
alias klf='kubectl logs --follow'
alias kns='kubectl config set-context --current --namespace'
alias kubeon='starship config kubernetes.disabled false'
alias kubeoff='starship config kubernetes.disabled true'
alias la='eza --color=always --icons --long --header --group --git --color-scale=all --all'
alias lg='lazygit'
alias ll='YSU_IGNORED_ALIASES=("ls") && eza --color=auto --icons=auto --long --header --group --git --git-repos --color-scale=all && unset YSU_IGNORED_ALIASES'
alias ls='eza --color=auto --icons=auto'
alias lt='YSU_IGNORED_ALIASES=("ls") && eza --color=auto --icons=auto --long --header --group --git --git-repos --color-scale=all --sort=newest && unset YSU_IGNORED_ALIASES'
alias lzd='lazydocker'
alias mv='mv -i'
alias rm='rm -i'
alias trans='trans --brief :ja'
alias tree='eza --color=always --icons --tree'
alias vpnon='starship config custom.vpn.disabled false'
alias vpnoff='starship config custom.vpn.disabled true'
alias wtl='wt list'
alias wtr='wt remove'
alias wts='wt switch'

#
# Prompt
#
eval "$(starship init zsh)"

__load_starship_config() {
  local width=$COLUMNS

  if [[ $width -ge 100 ]]; then
    export STARSHIP_CONFIG=~/.config/starship.toml
  else
    export STARSHIP_CONFIG=~/.config/starship-minimal.toml
  fi
}
add-zsh-hook precmd __load_starship_config
TRAPWINCH() { __load_starship_config }


#
# Profiler
#
if type zprof >/dev/null 2>&1; then
  zprof | bat --language=log --color=always --pager=never
fi
