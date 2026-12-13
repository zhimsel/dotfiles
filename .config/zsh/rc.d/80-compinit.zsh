autoload -Uz +X compinit \
  && compinit
autoload -Uz +X bashcompinit \
  && bashcompinit

# fzf-tab needs compinit done, and must load before plugins that wrap widgets.
plugin fzf-tab
# fzf-tab only on a second Tab in a row; the first completes as plain zsh does
# (fills in a single match, else lists them).
if (( $+widgets[fzf-tab-complete] )); then
  fzf-tab-on-second-tab() {
    if [[ $LASTWIDGET == fzf-tab-on-second-tab ]]; then
      zle fzf-tab-complete
    else
      zle .fzf-tab-orig-$_ftb_orig_widget
    fi
  }
  zle -N fzf-tab-on-second-tab
  bindkey -M emacs '^I' fzf-tab-on-second-tab
  bindkey -M viins '^I' fzf-tab-on-second-tab
fi
# Wraps every widget, so it goes last.
plugin fast-syntax-highlighting
