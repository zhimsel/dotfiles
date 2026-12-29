[[ $OSTYPE == darwin* ]] || return 0

# Homebrew, for what Nix doesn't supply yet
for brew in /opt/homebrew/bin/brew /usr/local/bin/brew; do
  [[ -x $brew ]] && { eval "$("$brew" shellenv)"; break }
done
unset brew

# Nix's profiles go back in front: `brew shellenv` puts Homebrew first, and
# path_helper (/etc/zprofile) puts the system's directories first, which would
# hide Nix's GNU tools behind the BSD ones. NIX_PROFILES lists the user's last.
for nix_profile in ${=NIX_PROFILES}; do
  path=("${nix_profile}/bin" $path)
done
unset nix_profile

# Go's default is ~/go, in plain sight
export GOPATH="${HOME}/.go"
path+=("${GOPATH}/bin")

# Rancher Desktop's docker, kubectl, etc. (set there to leave PATH to us)
path+=("${HOME}/.rd/bin")
