# Work receipt: shared rules block

## Models

- Claude Sonnet 5.5 (`claude-sonnet-5-5`) ran the tool and the checks. Codex CLI reviewed the first version in the automations repository only.

## Skills

- None used. The block was laid with skillstack `bin/lay-pack.sh --rules` from its pull request 11 (head ), with claude-config `user/shared-rules.md` at main, commit a7261813fd03, as the source.

## Reviews

- No manual independent review. The change is the tool's output, the same two files as in the automations pull request, whose first version had a manual Codex review with no defect found. The tool was then fixed (block placed after the `Setup size:` line, no account handle in the manifest) and this change was laid again, so it relies on the automatic review of this pull request. Fixes after that review, if any, are not covered by it.
- Checks: CI `test` job (tests and shellcheck) runs on this pull request.
