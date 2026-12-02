# Kept in sync with the Aliases section of zsh/.zshrc -- that file is the one
# that gets used day to day, this one is for bash on the Linux boxes, before
# ~/.bash_profile hands an interactive login over to zsh
# (Debian's default ~/.bashrc sources ~/.bash_aliases).
#
# Three kinds of thing in .zshrc deliberately do not appear here:
#   - macOS application paths: cisco, tailscale, chafa (kitty graphics format)
#   - the YSU_IGNORED_ALIASES juggling, which belongs to the zsh you-should-use
#     plugin and has no bash equivalent, so the eza calls below are bare
#   - functions and ZLE widgets, which are zsh syntax

# Rex starts the LDAP login shell; hand its interactive login terminals to zsh.
if [[ $- == *i* && -n ${REX_BLOCK:-} && -x $HOME/.nix-profile/bin/zsh ]] && shopt -q login_shell; then
  exec "$HOME/.nix-profile/bin/zsh" -l
fi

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
alias gc='git commit'
alias gcg='git fetch --prune && git switch main && git reset --hard origin/main && git branch -vv | awk "/: gone]/{print (\$1 == \"*\" || \$1 == \"+\") ? \$2 : \$1}" | xargs --no-run-if-empty git branch --delete --force'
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
alias grb='git rebase'
alias grh='git reset'
alias grs='git restore'
alias gst='git status'
alias gsta='git stash'
alias gsw='git switch'
alias gwt='git worktree'
alias k='kubectl'
alias kaf='kubectl apply --filename'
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
alias kubeoff='starship config kubernetes.disabled true'
alias kubeon='starship config kubernetes.disabled false'
alias lg='lazygit'
alias lzd='lazydocker'
alias mv='mv -i'
alias rm='rm -i'
alias trans='trans --brief :ja'
alias vpnoff='starship config custom.vpn.disabled true'
alias vpnon='starship config custom.vpn.disabled false'

# The ls family needs eza, which a bare Linux box may not have -- fall back to
# GNU ls there. (The old `ls -G --color=auto` could not work either way: -G is
# BSD ls, --color is GNU.) macOS gets GNU ls from nixpkgs' coreutils, so the
# fallback is GNU on both platforms.
if command -v eza >/dev/null 2>&1; then
  alias l='eza --color=auto --icons=auto --all --oneline'
  alias la='eza --color=always --icons --long --header --group --git --color-scale=all --all'
  alias lk='eza --color=auto --icons=auto --long --header --group --git --git-repos --color-scale=all --sort=size --reverse'
  alias ll='eza --color=auto --icons=auto --long --header --group --git --git-repos --color-scale=all'
  alias lr='eza --color=auto --icons=auto --long --header --group --git --recurse'
  alias ls='eza --color=auto --icons=auto'
  alias lt='eza --color=auto --icons=auto --long --header --group --git --git-repos --color-scale=all --sort=newest'
  alias tree='eza --color=always --icons --tree'
else
  alias l='ls --color=auto -1A'
  alias la='ls --color=auto -lhA'
  alias lk='ls --color=auto -lhSr'
  alias ll='ls --color=auto -lh'
  alias lr='ls --color=auto -lhR'
  alias ls='ls --color=auto'
  alias lt='ls --color=auto -lhtr'
fi
