# Prompt: starship, configured in ~/.config/starship.toml {{{

if (( $+commands[starship] )); then
  eval "$(starship init zsh)"
fi

# }}}

# Go up a directory with ctrl-e {{{

cd-up-widget() {
  cd ..
  # starship's prompt is a command substitution: redrawing re-runs it.
  zle reset-prompt
}
zle -N cd-up-widget

bindkey -M viins '^e' cd-up-widget
bindkey -M vicmd '^e' cd-up-widget

# }}}

# Type alt-e to display useful env metadata {{{

prompt-metadata-widget() {
  zle -M "${(j: :)${(@eoni)PROMPT_METADATA}}"
}
zle -N prompt-metadata-widget

bindkey -M viins '^[e' prompt-metadata-widget
bindkey -M vicmd '^[e' prompt-metadata-widget

# To add things to the metadata output, just append a string to the array.
# Single-quote to expand parameters at runtime; double-quote to expand at shell creation.
typeset -agxU PROMPT_METADATA

PROMPT_METADATA+=('aws:(${AWS_PROFILE:-${AWS_DEFAULT_PROFILE}})')
PROMPT_METADATA+=('aws-vault:(${AWS_VAULT})')
PROMPT_METADATA+=('tf:($(command terraform workspace show))')
PROMPT_METADATA+=('k8s:(${KUBE_CONTEXT:-$(kubectl config current-context 2>/dev/null)}${KUBE_NAMESPACE:+/${KUBE_NAMESPACE}})')
PROMPT_METADATA+=('venv:(${VIRTUAL_ENV})')

# }}}

# Type alt-d to display current working dir {{{

prompt-pwd-widget() {
  zle -M "$(pwd)"
}
zle -N prompt-pwd-widget

bindkey -M viins '^[d' prompt-pwd-widget
bindkey -M vicmd '^[d' prompt-pwd-widget

# }}}

# Type alt-g to display current git status {{{

git-status-widget() {
  zle -M "$(git status | sed 's/\t/        /')"
}
zle -N git-status-widget

bindkey -M viins '^[g' git-status-widget
bindkey -M vicmd '^[g' git-status-widget

# }}}
