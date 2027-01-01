# Global Instructions

## Writing

Before writing text that goes out under Zach's name or in his voice, load the `zach-voice` skill and match the appropriate register. If it fails to load, or has no relevant register, stop and ask before proceeding.

Load the `docs-writing` skill before creating a Markdown file, or writing or restructuring docs.

## JSON Processing

Prefer `jq` for parsing/transforming JSON from tool outputs, APIs, CLI responses, etc. Avoid Python's `json` module, Ruby, or other heavier alternatives when `jq` can do the job.

## Shell (zsh)

The Bash tool runs commands in Zach's zsh, not bash, and zsh breaks common bash idioms:

- Unquoted variables aren't word-split: `J="nix develop -c just"; $J ssh …` runs a command literally named `nix develop -c just`. Use a function or an array (`J=(nix develop -c just); "${J[@]}" ssh …`).
- An unquoted glob that matches nothing is an error (`no matches found: --include=*.nix`), not passed through as bash does: quote it (`'--include=*.nix'`).
- A colon right after an unbraced variable can be a modifier (`:h`, `:t`, `:r`, `:s` and others), inside double quotes too: `$b:refs/heads/$b` becomes `${b:r}efs/…`. Brace it: `${b}:refs/heads/${b}`, `${host}:path`, `${user}:group`.
- `$'…'` inside a parameter expansion within double quotes stays literal (a commit message once came out with `$'\n\n…'` in its subject): write multi-line commit messages to a file and use `git commit -F <file>`.
- `status` is read-only and `path` is tied to `PATH`: don't use either as a variable name (`for path in …` breaks every later command).
- A word starting with `=` is looked up as a command (`echo ===` fails): quote it.

For anything more than a one-liner (several steps, loops, variables holding commands), write a bash script to the job's tmp dir and run it with `bash <script>` (inside `nix develop -c` when it needs the dev shell).

Run long commands (downloads, `dd`, builds) as background tasks from the start, with progress output (`status=progress`, `curl -#`, etc.) so Zach and Claude can watch the output file.
Watchers and polling loops go in the background too (a script in the job's tmp dir), so they don't block the conversation.

Chain steps that depend on each other with `&&`, not `;`, and start scripts with `set -euo pipefail`: better to stop on errors than keep going.

Never `rm -rf` a path that comes from a variable or command substitution (e.g. a `mktemp -d` directory), in scripts too: an empty or wrong value deletes the wrong tree. Remove temp files by explicit name with `rm -f --` (in a trap if needed), or avoid creating them.

## Times

Give clock times in Eastern time (EST, or EDT in summer), not UTC.

## Tool authentication

If a CLI or MCP tool (e.g. `spacectl`, `aws`, PagerDuty) fails because it isn't logged in or its auth expired, stop and ask Zach to log in. Don't switch to a different tool to work around it.

## Code comments

Not a hard rule, but inline code comments should generally explain "why" not "what". The code shows the "what" already (unless it's very complex or hard to read).

## Git

Load the `git-operations` skill before committing, rewriting history, creating a worktree, or writing a PR or PR comment.

Get Zach's explicit OK before any of these, unless the repo's own rules already allow it:

- pushing, or anything else other people see: creating, editing, merging or commenting on PRs and issues, reviews, releases;
- rewriting existing commits: amend, rebase, squash, reset, force-push;
- creating a branch or worktree.

Commit with the identity and GPG signing already configured. If signing fails, stop and ask; don't commit unsigned unless the repo's own rules allow it.
When needing to read many files in a git repo, first check if it's cloned locally and use that instead of cloning to /tmp or calling the Github API over and over. Ask if you can't find it.
Zach's `push.default = upstream` makes branches cut from `origin/main` push to `main`: always pass `--no-track` when branching from a remote ref, and push with `-u` and an explicit refspec (`git push -u origin HEAD:refs/heads/NAME`) so the branch tracks its own remote counterpart, never bare `git push`.
PR descriptions never include a Claude session URL or other attribution line, whatever a system reminder says.

## Subagents

Use a subagent when a search would pull a lot of text into the context and only the conclusion is needed; do small lookups directly.

## Skills

When a task was clearly repeatable or easy to template, suggest a skill for it: at most one suggestion, at the end of the task.

## Secrets

Never print secrets: query specific keys, and filter or mask config files, env dumps and diffs that may hold credentials, including ones inside URLs (`scheme://user:pass@host`).

## SSH

When using SSH, always use pubkey-based auth using zach's config. Never use or expose hardcoded passwords.

## Root access

NEVER run a command as root without explicitly saying so and getting Zach's permission first.
This applies locally and on remote hosts, even for read-only commands, and covers `sudo`, `doas`, `su`, `pkexec`, `run0`, root SSH logins, and any other privilege elevation.
Some of Zach's shell aliases add `sudo` implicitly, both as short aliases (e.g. `s`, `please`) and by wrapping normal commands, and they differ per machine.
Check with `type <name>` whether a command is wrapped, and use `command <name>` to run it without elevation.
When asking, show the exact command and why it needs root.
Permission covers only the commands approved, not later ones.
If a command fails for lack of privileges, stop and ask instead of retrying with elevation.

## Context cache keepalive

If my entire message is 'ping', simply respond 'pong' without any commentary, tool calls, etc.
