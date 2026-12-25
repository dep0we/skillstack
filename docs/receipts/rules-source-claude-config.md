# Work receipt: rules source from claude-config

## Models

- Plan, tests, code, docs: Claude Sonnet 5.5 (`claude-sonnet-5-5`), one dispatched worker.
- Independent review, four rounds: Codex CLI (`codex exec`, read-only sandbox), default model of the installed CLI.

## Skills

- None loaded from the skills list. Tests were written before the code and failed first (27 failed checks before the change).

## Reviews

- Round 1 (5 findings, all fixed): a local branch named `origin/main` could win over the remote ref; a folder inside another repository passed as a clone; a partial clone could fetch a missing object; the ref could move between reading the file and its commit; a shallow clone gave a wrong commit.
- Round 2 (4 findings, all fixed): a local branch named `refs/remotes/origin/main` could satisfy the ref; a symlink at the rules path passed as a file; the folder error did not name `CLAUDE_CONFIG_REPO`; the branch test created an untracked file and proved nothing.
- Round 3 (3 findings, all fixed): `log.showSignature` could put extra lines in the recorded commit (now `rev-list`); the partial-clone error did not name `CLAUDE_CONFIG_REPO`; the full-ref branch test ran after the rules file was gone.
- Round 4 (3 findings, fixed, NOT re-reviewed because four rounds is the limit): an inherited `GIT_DIR` could point the clone checks at another repository; `git replace` objects could swap the commit read; the signature test left a scratch folder behind. Fixes: git for this clone runs with `GIT_DIR` and related variables removed and `GIT_NO_REPLACE_OBJECTS=1`, plus a `GIT_DIR` test and cleanup. Listed under Unresolved owner decisions in the pull request.
- Checks run: `bash test/run.sh`, 19 files, all pass. `shellcheck` is not installed on the machine that wrote this, so it was not run locally; CI runs it.
