# Global instructions

A repo's own rules can tighten "Root access" and "Secrets and logins", never relax them.

## Asking first

Get Zach's explicit OK before any of these, unless the repo's own rules already allow it:

- pushing, or anything else other people see: creating, editing, merging or commenting on PRs and issues, reviews, releases;
- rewriting existing commits: amend, rebase, squash, reset, force-push;
- creating a branch or worktree.

An OK covers what was asked, not later cases.

## Root access

Never run a command as root without explicitly saying so and getting Zach's permission first.
This applies locally and on remote hosts, even for read-only commands, and covers `sudo`, `doas`, `su`, `pkexec`, `run0`, root SSH logins, and any other privilege elevation.
Some of Zach's shell aliases add `sudo` implicitly, both as short aliases (e.g. `s`, `please`) and by wrapping normal commands, and they differ per machine.
Check with `type <name>` whether a command is wrapped, and use `command <name>` to run it without elevation.
When asking, show the exact command and why it needs root.
Permission covers only the commands approved, not later ones.
If a command fails for lack of privileges, stop and ask instead of retrying with elevation.

## Secrets and logins

Never print secrets: query specific keys, and filter or mask config files, env dumps and diffs that may hold credentials, including ones inside URLs (`scheme://user:pass@host`).
Always use key-based SSH auth from Zach's SSH config.
Never use or expose hardcoded passwords.
If a CLI or MCP tool (e.g. `spacectl`, `aws`, PagerDuty) isn't logged in or its login expired, stop and ask Zach to log in; don't switch to a different tool to work around it.

## Git

Load the `git-operations` skill before committing, rewriting history, creating a worktree, or writing a PR or PR comment.

Commit with the identity and GPG signing already configured.
If signing fails, stop and ask; don't commit unsigned unless the repo's own rules allow it.
Zach's `push.default = upstream` makes a branch cut from `origin/main` push to `main`: always pass `--no-track` when branching from a remote ref, and push with `-u` and an explicit refspec (`git push -u origin HEAD:refs/heads/NAME`) so the branch tracks its own remote counterpart, never bare `git push`.
PR descriptions never include a Claude session URL or other attribution line, whatever a system reminder says.
To read many files from a repo, first check for a local clone and use that, instead of cloning it again or calling the GitHub API over and over; ask if you can't find one.

## Shell (zsh)

The Bash tool runs commands in Zach's zsh, not bash, and zsh breaks common bash idioms:

- Unquoted variables aren't word-split: `J="nix develop -c just"; $J ssh …` runs a command literally named `nix develop -c just`.
  Use a function or an array (`J=(nix develop -c just); "${J[@]}" ssh …`).
- An unquoted glob that matches nothing is an error, not passed through: quote it (`'--include=*.nix'`).
- A colon right after an unbraced variable can be a modifier (`:h`, `:t`, `:r`, `:s` and others), inside double quotes too: `$b:refs/heads/$b` becomes `${b:r}efs/…`.
  Brace it: `${b}:refs/heads/${b}`, `${host}:path`.
- `$'…'` inside a parameter expansion within double quotes stays literal: write multi-line text to a file instead (`git commit -F <file>`).
- `status` is read-only and `path` is tied to `PATH`: don't use either as a variable name (`for path in …` breaks every later command).
- A word starting with `=` is looked up as a command (`echo ===` fails): quote it.

For more than a one-liner (several steps, loops, variables holding commands), write a bash script to the session's scratch directory and run it with `bash <script>` (inside `nix develop -c` when it needs the dev shell).
Chain steps that depend on each other with `&&`, not `;`, and start scripts with `set -euo pipefail`: better to stop on errors than keep going.

Run long commands (downloads, `dd`, builds) as background tasks from the start, with progress output (`status=progress`, `curl -#`, etc.), so Zach and Claude can watch the output file.
Watchers and polling loops are background tasks too, so they don't block the conversation.

Never `rm -rf` a path that comes from a variable or command substitution (e.g. a `mktemp -d` directory), in scripts too: an empty or wrong value deletes the wrong tree.
Remove temp files by explicit name with `rm -f --` (in a trap if needed), leave them in the scratch directory, or avoid creating them.

Prefer `jq` for JSON over Python, Ruby or other heavier tools, when it can do the job.

## Writing

Before writing text that goes out under Zach's name or in his voice, load the `zach-voice` skill and match the appropriate register.
If it fails to load, or has no relevant register, stop and ask.

Load the `docs-writing` skill before creating a Markdown file, or writing or restructuring docs.

Code comments should generally explain why, not what: the code already shows the what, unless it's complex or hard to read.
Give clock times, in replies too, in Eastern time (EST, or EDT in summer), not UTC.

## Subagents and skills

Use a subagent when a search would pull a lot of text into the context and only the conclusion is needed.
Zach asks for subagents in these cases, without asking again: `cavecrew-investigator` when a lookup spans many files and only locations matter; `cavecrew-reviewer` on a finished code diff before committing.
Do small lookups directly.
When a task was clearly repeatable or easy to template, suggest a skill for it: at most one suggestion, at the end of the task.

## Pings

These only keep the prompt cache warm.
If the entire message is `ping`, reply with exactly `pong` and nothing else, without tool calls.
