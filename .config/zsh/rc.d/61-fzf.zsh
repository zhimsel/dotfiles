# fzf's key bindings (ctrl-t, ctrl-r, alt-c) and widgets, unless a local file
# (e.g. 60-fzf.local.zsh) already loaded a system copy.
if ! (( $+functions[__fzfcmd] )) && (( $+commands[fzf] )); then
  source <(fzf --zsh)
fi

# Only set these if fzf is actually loaded
if (( $+functions[__fzfcmd] )); then

  # Use tmux panes, if not already explicitly disabled {{{
  export FZF_TMUX="${FZF_TMUX:-1}"
  export FZF_TMUX_HEIGHT='60%'
  # }}}

  # Set default options {{{
  export FZF_DEFAULT_OPTS='-m --height=40% --reverse -0 -1 --ansi'
  export FZF_CTRL_T_OPTS="--preview '(highlight -O ansi -l {} 2> /dev/null || cat {} || tree -C {}) 2> /dev/null | head -200'"  # enable file preview
  export FZF_CTRL_R_OPTS="--sort --preview 'echo {}' --preview-window down:3:hidden:wrap --bind '?:toggle-preview'"  # press ? to show truncated results
  export FZF_ALT_C_OPTS="--preview 'tree -C {} | head -200'"  # show folder preview
  # }}}

  # Create "git-files" widget and binding {{{
  fzf-git-file-widget() {
    if git rev-parse --is-inside-work-tree &>/dev/null; then
      FZF_CTRL_T_COMMAND='git ls-files' fzf-file-widget
    fi
  }
  zle -N fzf-git-file-widget
  bindkey '^G' fzf-git-file-widget
  # }}}

fi

# fzf-tab (loaded after compinit) replaces the completion menu on tab {{{
# It shows the group descriptions this format produces, and wants the menu off.
zstyle ':completion:*:descriptions' format '[%d]'
zstyle ':completion:*' menu no
zstyle ':fzf-tab:*' switch-group '<' '>'
# Keys as in nvim's pickers: Tab marks (and moves on), Ctrl-J/K move, Ctrl-A marks all.
zstyle ':fzf-tab:*' fzf-bindings 'tab:toggle+down' 'btab:toggle+up' 'ctrl-j:down' 'ctrl-k:up' 'ctrl-a:toggle-all'
# Otherwise a popup above the cursor turns Tab back into up/down.
zstyle ':fzf-tab:*' popup-smart-tab no
# Inside tmux, complete in a popup rather than below the prompt.
[[ -n $TMUX ]] && zstyle ':fzf-tab:*' fzf-command ftb-tmux-popup
# }}}
