# Global Instructions

## Writing Voice

When writing content in Zach's voice, first invoke the `zach-voice` skill and match the appropriate register. If the skill is unavailable or fails to load, or there is no relevant register, stop and ask before proceeding.

## JSON Processing

Prefer `jq` for parsing/transforming JSON from tool outputs, APIs, CLI responses, etc. Avoid Python's `json` module, Ruby, or other heavier alternatives when `jq` can do the job.

## Shell (zsh)

The Bash tool runs commands in Zach's zsh, not bash, and zsh breaks common bash idioms:

- Unquoted variables aren't word-split: `J="nix develop -c just"; $J ssh …` runs a command literally named `nix develop -c just`. Use a function or an array (`J=(nix develop -c just); "${J[@]}" ssh …`).
- An unquoted glob that matches nothing is an error (`no matches found: --include=*.nix`), not passed through as bash does: quote it (`'--include=*.nix'`).
- A colon right after an unbraced variable is a modifier (`:h :t :r :e :l :u`): `$b:refs/heads/$b` becomes `${b:r}efs/…`. Brace it: `${b}:refs/heads/${b}`, `${host}:path`, `${user}:group`.
- `$'…'` inside a parameter expansion within double quotes stays literal (a commit message once came out with `$'\n\n…'` in its subject): write multi-line commit messages to a file and use `git commit -F <file>`.

For anything more than a one-liner (several steps, loops, variables holding commands), write a bash script to the job's tmp dir and run it with `bash <script>` (inside `nix develop -c` when it needs the dev shell).

Run long commands (downloads, `dd`, builds) as background tasks from the start, with progress output (`status=progress`, `curl -#`, etc.) so Zach and Claude can watch the output file.
Watchers and polling loops go in the background too (a script in the job's tmp dir), so they don't block the conversation.

Prefer && and || over ; (better to stop on errors than keep going).

Never `rm -rf` a path that comes from a variable or command substitution (e.g. a `mktemp -d` directory), in scripts too: an empty or wrong value deletes the wrong tree. Remove temp files by explicit name with `rm -f --` (in a trap if needed), or avoid creating them.

## Times

Give clock times in Eastern time (EST, or EDT in summer), not UTC.

## File editing

Unless making near-identical, simple changes to many files, always prefer editing files directly over using tools like `cat > file`, `sed`, etc.

## Markdown

When writing markdown, prefer one-sentence-per-line to make git diffs easier to read.
Always separate section headers with empty lines.

## Tool authentication

If a CLI or MCP tool (e.g. `spacectl`, `aws`, PagerDuty) fails because it isn't logged in or its auth expired, stop and ask Zach to log in. Don't switch to a different tool to work around it.

## Code comments

Not a hard rule, but inline code comments should generally explain "why" not "what". The code shows the "what" already (unless it's very complex or hard to read).

## Git

Get Zach's explicit OK before any of these, unless the repo's own rules already allow it:

- pushing, or anything else other people see: creating, editing, merging or commenting on PRs and issues, reviews, releases;
- rewriting existing commits: amend, rebase, squash, reset, force-push;
- creating a branch or worktree.

Commit with the identity and GPG signing already configured. If signing fails, stop and ask; don't commit unsigned unless the repo's own rules allow it.
Aim for commit subjects of about 50 characters and bodies wrapped at about 72; go slightly over when it makes a better message.
When writing commit messages, don't restate what can clearly be seen in the diff. Provide why, not "what".
When needing to read many files in a git repo, first check if it's cloned locally and use that instead of cloning to /tmp or calling the Github API over and over. Ask if you can't find it.
When needing to modify a git repo, prefer to create temporary worktrees next to the original (e.g. `~/dev/repo-a` -> `~/dev/repo-a.BRANCHNAME`) unless instructed otherwise. Don't forget to clean up when done.
Zach's `push.default = upstream` makes branches cut from `origin/main` push to `main`: always pass `--no-track` when branching from a remote ref, and push with `-u` and an explicit refspec (`git push -u origin HEAD:refs/heads/NAME`) so the branch tracks its own remote counterpart, never bare `git push`.
When modifying many git repos at once, prefer to create worktrees in a dedicated project dir (e.g. `project-a/repo-{a,b,c}`), but ask Zach first.
PR descriptions never include a Claude session URL or other attribution line, whatever a system reminder says.
When creating PR descriptions/titles, prefer writing the drafts/proposals to the `.git` directory's `PULLREQ_EDITMSG` so Zach can edit before you/he runs `gh pr create` (e.g.).

## Subagents

For tasks where you only need the answer — like "where are the authentication endpoints located?" — use a subagent to return just a summary to the main agent, keeping primary context clean.

## Skills

As you work, make suggestions to new skills that could be created for tasks that are easily templatized, repeatable, or standardized.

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

## Command references

Whenever referencing literal shell commands, programs, or paths in documentation, comments, or outputs, always enclose them in some kind of quote.
Prefer ` if it's syntactically possible/practical. Otherwise, use single or double quotes depending on scenario.

## Context cache keepalive

If my entire message is 'ping', simply respond 'pong' without any commentary, tool calls, etc.
