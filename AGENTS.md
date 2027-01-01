# Agent instructions

Shared user config (zsh, nvim, git, tmux, tig, and others) for the owner's Linux and macOS machines.
Keep this file updated as the repo changes.

## Repo is public

- Private, sensitive or per-machine config lives in a separate repo or layers on top through `*.local.*` files; it never belongs here.
- Never commit secrets, tokens, or other sensitive information.

## Layout and git

- On `main`, the work tree is the home directory itself (`GIT_DIR=~/.git_dotfiles`, `GIT_WORK_TREE=~`), so every file at the repo root lands in `~`.
  The `nix-refactor` branch moves to a normal clone that home-manager links from; until that lands on `main`, files that must not appear in `~` (this file, `CLAUDE.md`, `.claude/`, `flake.nix`, `flake.lock`, `nix/`) stay off `main`, and home-manager must never link them into `~`.
- On `main`, `.gitignore` is `*` (the work tree is `~`): add new files there with `git add -f`.
  On `nix-refactor` it ignores only private `*.local.*` files and `nix build` output.
- Commit subjects start with the area, then a capitalized summary: `vim: Fix …`, `zsh: Add …`, `git: …`, `refactor: …`.
  Aim for about 50 characters, and wrap bodies at about 72.
- Commit descriptions should say "why", not "what" (the diff already does that), unless providing a simple overview of a complex change.
- Attribution: the owner is author and committer (their git config; commits are GPG-signed).
  The trailer is `Co-Authored-By: AGENT_NAME_HERE <email>`; no session links.

## Nix (home-manager)

- `flake.nix` exports `homeModules.default` ([nix/home/](nix/home/)): generic modules that install what this config needs and link it into `~`.
  Private, per-host settings (which parts are on, where the checkout is) live in the consuming home-manager config, not here.
- The owner's private config builds from this checkout, not from a pinned commit: uncommitted changes to tracked files take effect at the next switch, and a new file needs `git add` first.
- Options live under `dotfiles.*`: `dotfiles.checkout` (absolute path of the checkout), `dotfiles.<part>.enable`.
- Config that changes often is live: `config.lib.dotfiles.live "<path>"` links `~/<path>` to the checkout (out of the Nix store), so edits apply without a rebuild.
  Stable config may be managed by home-manager instead.
- Parts: `cli` (tools, and stable configs copied into the store: git, tmux, tig, direnv), `gpg` (signing only), `ssh` (base config with 1Password's agent; hosts come from the consuming config, `config.lib.dotfiles.sshForwarding` for trusted ones), `zsh` and `nvim` (live), `plasma`, `terminals`, `secrets` (below).
- `dotfiles.claude`: Claude Code's user config. [claude/](claude/) is linked live into `~/.claude`, `settings.json` is merged at activation, third-party skills come from pinned flake inputs.
  A new skill in `claude/skills/` also goes in `ownSkills` in `nix/home/claude.nix`, and needs a switch to get its link.
- `dotfiles.secrets`: a layer declares groups of 1Password references (`op://`, never values) and the tools that need them; each tool gets a zsh wrapper that runs it under `op run`, or directly when its variables are already set; `op-env <group>…` exports groups into the current shell.
  Shell code that calls a wrapped tool only for state that needs no secret (e.g. the prompt) uses `command <tool>`, to skip the wrapper and its prompt.
- zsh's plugins come from Nix: `zsh.nix` writes their store paths to `$ZSH_DATA_DIR/nix-plugins.zsh` (never into the live tree), and the rc files load each by name (`plugin fzf-tab`) where its order needs; without that file the shell runs plugin-free.
  The entry files are this repo's, so `env.d/05-home-manager.zsh` sources home-manager's session variables.
- Other layers add zsh functions and rc files through `dotfiles.zsh.functions` and `dotfiles.zsh.rc`, written under `$ZSH_DATA_DIR` (the live tree can't take them); `.zshrc` sources both rc.d directories in file-name order.
- nvim is held at 0.11 by the `nixpkgs-nvim` input for the plugin pins; move it with the pins.
- `dotfiles.plasma` (Linux, KDE Plasma 6) declares desktop settings with plasma-manager (`overrideConfig` off: settings it doesn't declare stay as they are); apps it needs that nixpkgs lacks are packaged in [nix/pkgs/](nix/pkgs/).
- Format Nix files with `nixfmt` (`nix run nixpkgs#nixfmt-tree`).

## nvim

- `lua/zhimsel/core.lua` (options, key maps, autocommands) must stay plugin-free: `init.lua` loads it first and stops there when `NVIM_PROFILE=core` (hosts without plugins), before the lazy.nvim bootstrap.
  A key map that needs a plugin falls back when it's missing (`util.cmd_or`); plugin settings go in that plugin's spec; `after/plugin/` files return early without their plugin.
- Plugins come from lazy.nvim with one shared, tracked `lazy-lock.json`; without it, lazy.nvim installs every plugin at its newest commit, which breaks the config.
  A plugin wanted on only some machines uses `cond`, not `enabled = false`, so it stays in the lock everywhere.
- `:JIRA` and the `<leader>ju`/`juu` maps exist only where `JIRA_BASE_URL` is set (`https://<site>/browse`); a private layer sets it.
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
