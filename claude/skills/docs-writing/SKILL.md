---
name: docs-writing
description: How to write and format READMEs, project docs, how-tos, runbooks, design notes, and other Markdown files in Zach's repos - what belongs in each, Markdown source style, and quoting commands and paths. Load before creating a Markdown file or writing, restructuring, or reviewing docs, whoever they are written as. Not for PR and issue text or commit messages (git-operations), or for chat replies.
---

# Writing docs

A repo's own rules (`AGENTS.md`, `CLAUDE.md`, `CONTRIBUTING.md`) and the style a file already has win over everything here.
These rules apply whoever the text is written as; load `zach-voice` too when it should read as Zach's.

## Markdown source

- One sentence per line, so a changed sentence is a one-line diff.
  This is for files only: GitHub shows single newlines in PRs, issues and comments as line breaks.
- A blank line before and after every heading, list, table and code block.
- Name the language on a code block (`sh`, `nix`, `yaml`).
- Headings, tables and bullets only where they carry real structure; prose otherwise.
- Don't reflow or restyle lines you aren't otherwise changing; it hides the real change.

## Commands, paths and names

Always set literal commands, programs, options and paths apart from the text, in docs, code comments and program output alike.
Use backticks where the format allows them, otherwise single or double quotes, whichever needs no escaping.

Commands should work when pasted: say where to run them, mark placeholders clearly (`HOST`, `<path>`), and say so when one needs root or changes something that's hard to undo.
Run a command before documenting it, or say it's untested.

## What goes where

- **README:** what this is and why it exists in the first sentence or two, and any reason not to use it.
  Then the general architecture and short how-tos: setup, usage with a real example, caveats.
  Don't list files one by one; such lists go stale with the next change, and the tree already shows them.
- **Conventions for contributors and agents:** `AGENTS.md` or `CLAUDE.md` (`CONTRIBUTING.md` in a repo that has one), not the README.
- **Runbook:** numbered steps in the order they're run, each with how to tell it worked; warnings before the step they apply to, and how to roll back.
- **Design notes:** the conclusion first, then the options with the reason each was rejected.

Keep each fact in one place and link to it from elsewhere.
Give the reason next to a rule, so a reader can tell when it doesn't apply.
Describe how things are now; git holds how they got there.

## Before finishing

- Links and paths resolve.
- The docs match the code as it is after this change, including other pages that mention what changed (`git grep` the old name).
