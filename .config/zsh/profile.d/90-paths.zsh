# Add ~/bin to beginning of stack (mosty last) to allow
# overriding any system-installed executables
# Native installers (Claude Code, pipx, uv tools) put their binaries in
# ~/.local/bin; ~/bin stays ahead of it
path=("$HOME/bin" "$HOME/.local/bin" $path)
