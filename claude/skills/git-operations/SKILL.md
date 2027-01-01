---
name: git-operations
description: How to write commit messages, PR titles, descriptions and comments, rewrite history, and set up branches and worktrees in Zach's repos. Load before the first commit, amend, rebase, force-push, worktree, PR, or PR comment of a session, whoever the text is written as; also when asked to split, squash, or clean up commits. Not needed for read-only git (log, diff, blame, status).
---

# Git operations

The global `CLAUDE.md` says what needs Zach's OK first, and covers signing and safe pushes; this skill is the how.
A repo's own rules (`AGENTS.md`, `CLAUDE.md`, `CONTRIBUTING.md`, PR template) win over everything here.

These rules apply whoever the text is written as.
PRs, issues and comments go out under Zach's account, so also load `zach-voice` for those.
A commit needs it only when Zach asks for his voice.

## Commit messages

Check `git log` before the first commit in a repo, and follow its convention for subjects.

- **Subject:** about 50 characters, going slightly over when that makes a better message.
  Imperative, capitalized, no trailing period, backticks around identifiers.
  Add a scope prefix (`zsh: Fix …`) or a Conventional Commits type (`fix: …`) only where the repo uses them.
- Name the change itself.
  When a whole branch is about one feature, don't repeat the feature in every subject.
- **Body:** wrapped at about 72, and only when there is something to say; a subject alone is fine.
  It gives the *why*, which the diff can't: the motivation, the constraint, why not the obvious approach, a link to the issue or changelog, and what a later reader needs to avoid undoing it by accident.
  Don't restate what the diff shows.
- **Trailers** (`Fixes #123`, `Co-Authored-By:`) go last.
  Keep the default Claude co-author trailer unless the repo sets another.
- One logical change per commit.
  Stage by path, and check `git diff --cached --stat` first: other sessions may share the checkout.

Write a message with a body to a file and use `git commit -F <file>`; quoting one in zsh mangles it.

## Branches and worktrees

- Work in a temporary worktree next to the clone: `~/dev/repo-a` gets `~/dev/repo-a.BRANCHNAME`.

  ```sh
  git -C ~/dev/repo-a fetch origin
  git -C ~/dev/repo-a worktree add --no-track -b BRANCHNAME ~/dev/repo-a.BRANCHNAME origin/main
  ```

- For work across many repos, prefer one project directory holding all the worktrees (`project-a/repo-{a,b,c}`), and ask Zach first.
- Clean up once the work has landed: `git worktree remove <path>`, then `git branch -d <branch>`.
  Check that it landed first: `-d` accepts a branch that is only pushed, and refuses one that was squash-merged.
  Don't force either command without asking.

## Rewriting history

An OK to rewrite covers the commits it was given for.

1. Before asking, check whether the commits are pushed (`git log @{u}..`, or `git branch -r --contains <commit>`), and say so: rewriting a pushed commit also needs a force-push, which others may notice.
2. Note the old tip (`git rev-parse HEAD`), so it can be restored.
3. Squash without an editor: `GIT_SEQUENCE_EDITOR=: git rebase -i --autosquash <base>`.
4. Compare the result: `git diff <old-tip> HEAD` is empty when only the history was meant to change; after moving onto a new base, use `git range-diff <old-base>..<old-tip> <new-base>..HEAD`.
   Check that the commits are still signed and kept their author (`git log --format='%h %G? %an %s'`).
5. Force-push only with a lease and an explicit refspec, and never to the default branch: `git push --force-with-lease origin HEAD:refs/heads/BRANCHNAME`.

Without an OK, correct an earlier commit with a `fixup!` or `amend!` commit, and say that a squash is pending.

## Pull requests

**Draft first.** Write the title, a blank line, then the body to the draft file, and give Zach its full path to edit:

```sh
draft="$(git rev-parse --absolute-git-dir)/PULLREQ_EDITMSG"
```

(In a worktree `.git` is a file, so don't build the path by hand.)
Once he approves, use the file as it is then, since he may have edited it:

```sh
gh pr create --title "$(head -n 1 "$draft")" --body-file <(tail -n +3 "$draft")
```

**Title:** like a commit subject, about 7 words.

**Description:** terse; small PRs get one to three lines.

- Start with the link (issue, related PR, upstream changelog), then why, what it depends on, and what reviewers must watch for.
- Don't recap the diff.
- Add a checklist only for rollout steps that gate the merge or must happen in order.
- One paragraph per line, comments included: GitHub shows a single newline there as a line break, so the one-sentence-per-line rule is only for Markdown files.
- No Claude session URL and no attribution line.

## PR and issue comments

Post only when asked.
First check that the point hasn't been made already, in all three places a PR keeps comments:

```sh
gh api --paginate "repos/OWNER/REPO/pulls/N/comments"   # inline
gh api --paginate "repos/OWNER/REPO/pulls/N/reviews"    # review bodies
gh api --paginate "repos/OWNER/REPO/issues/N/comments"  # conversation
```
