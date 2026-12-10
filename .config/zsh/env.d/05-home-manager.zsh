# home-manager's session variables (home.sessionVariables), for every shell: the
# entry files are this repo's, so home-manager can't hook them in itself.
for hm_vars in \
  "${HOME}/.nix-profile/etc/profile.d/hm-session-vars.sh" \
  "${XDG_STATE_HOME:-${HOME}/.local/state}/nix/profile/etc/profile.d/hm-session-vars.sh"
do
  [[ -r $hm_vars ]] && { source "$hm_vars"; break }
done
unset hm_vars
