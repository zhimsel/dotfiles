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
