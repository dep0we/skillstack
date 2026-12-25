# The shared rules come from claude-config, not the Systems folder

- **Status:** accepted
- **Date:** 2026-12-25
- **Approved by:** the maintainer
- **Reversible:** yes. The source is one function and one label.

## Context

`--rules` read a file under the Systems folder by default. The approved copy of
the shared rules is `user/shared-rules.md` in `dep0we/claude-config`. A run
without `SHARED_RULES_FILE` laid a different file, and a laid copy gave no way
to tell which approved version it held.

## Decision

The default source is `user/shared-rules.md` at `origin/main` of the
claude-config clone (`CLAUDE_CONFIG_REPO`, default `~/Projects/claude-config`),
read with git. The tool never fetches and never falls back to another file; a
missing clone or file stops the run. The manifest entry records the source name
and the commit that last changed the file.

## Cost accepted

A clone that is behind lays older text. The report prints the commit so this
shows, but the tool does not stop it.
