autoload -Uz +X compinit \
  && compinit
autoload -Uz +X bashcompinit \
  && bashcompinit

# fzf-tab needs compinit done, and must load before plugins that wrap widgets.
plugin fzf-tab
# Wraps every widget, so it goes last.
plugin fast-syntax-highlighting
