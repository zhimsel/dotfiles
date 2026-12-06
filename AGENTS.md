# Agent instructions

Shared user config (zsh, nvim, git, tmux, tig, and others) for the owner's Linux and macOS machines.
Keep this file updated as the repo changes.

## Repo is public

- Private, sensitive or per-machine config lives in a separate repo or layers on top through `*.local.*` files; it never belongs here.
- Never commit secrets, tokens, or other sensitive information.

## Layout and git

- On `main`, the work tree is the home directory itself (`GIT_DIR=~/.git_dotfiles`, `GIT_WORK_TREE=~`), so every file at the repo root lands in `~`.
  The `nix-refactor` branch moves to a normal clone that home-manager links from; until that lands on `main`, files that must not appear in `~` (this file, `CLAUDE.md`, `.claude/`) stay off `main`, and home-manager must never link them into `~`.
- `.gitignore` is `*`: add new files with `git add -f`.
- Commit subjects start with the area, then a capitalized summary: `vim: Fix …`, `zsh: Add …`, `git: …`, `refactor: …`.
  Aim for about 50 characters, and wrap bodies at about 72.
- Commit descriptions should say "why", not "what" (the diff already does that), unless providing a simple overview of a complex change.
- Attribution: the owner is author and committer (their git config; commits are GPG-signed).
  The trailer is `Co-Authored-By: AGENT_NAME_HERE <email>`; no session links.

## nvim

- `lua/zhimsel/core.lua` (options, key maps, autocommands) must stay plugin-free: `init.lua` loads it first and stops there when `NVIM_PROFILE=core` (hosts without plugins), before the lazy.nvim bootstrap.
  A key map that needs a plugin falls back when it's missing (`util.cmd_or`); plugin settings go in that plugin's spec; `after/plugin/` files return early without their plugin.
- Plugins come from lazy.nvim with one shared `lazy-lock.json`.
  A plugin wanted on only some machines uses `cond`, not `enabled = false`, so it stays in the lock everywhere.
- Live configs find their sibling files from their own real path, never through `~`, so they work through symlinks and straight from a checkout.

## Testing

Test from the checkout without touching `~` or the installed plugins:

```sh
t=$(mktemp -d)
# core profile, clean state (nothing gets cloned into $t)
XDG_CONFIG_HOME=$PWD/.config XDG_DATA_HOME=$t/data XDG_STATE_HOME=$t/state XDG_CACHE_HOME=$t/cache \
  NVIM_PROFILE=core nvim --headless +messages +qa
# full config, with the installed plugins
XDG_CONFIG_HOME=$PWD/.config nvim --headless +messages +qa
```

No output means no startup errors.
Check the core profile on every nvim version in use (currently 0.11 and 0.12), e.g. with `nix run nixpkgs#neovim`.
