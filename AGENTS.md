Setup size: FULL

# skillstack

`bin/lay-pack.sh` copies chosen agent skills, and the shared-rules block, into other project repositories. Skills come from the pinned `dep0we/skills` commit; the rules text comes from `user/shared-rules.md` at `origin/main` of the claude-config clone (`CLAUDE_CONFIG_REPO`, default `~/Projects/claude-config`; or the file `SHARED_RULES_FILE` names), not from the pin. The tool never fetches that clone either; it only asks the live remote with `ls-remote` and stops if the clone is behind (`--allow-stale-rules` overrides). A defect here can be written into any project it lays into. `README.md` explains the tool; `docs/SPEC.md` is the design and the manifest contract.

## Verify

`bash test/run.sh` runs every `test/*.test.sh` and fails when it finds none. CI (`.github/workflows/ci.yml`) runs the same command, then `shellcheck -x --severity=warning` over `bin/*.sh` and `test/*.sh`. The tests need `jq`. Run shellcheck too before a pull request when it is installed; CI fails on a warning.

## Gotchas

- Skills come only from `dep0we/skills` at the commit in `source.lock` (or the file `SKILLS_LOCK_FILE` names). The tool never runs `git fetch` and never reads the clone's working tree (`SKILLS_REPO` points at the clone; the tool checks that it holds the pinned commit, not that it is `dep0we/skills`). Moving the pin means editing that lock file.
- There is no "lay every skill" option, on purpose (`README.md`, "Laying skills into a project").
- The tool never deletes a skill or rules file and never overwrites one whose hash moved; it rewrites only its own manifest. Keep both properties; tests cover them.
- Destination directories are named in `DEST_DIRS` in `bin/lay-pack.sh`, and the agents-only case is a literal a few lines below the `--targets` handling. Both must match the allowed prefixes in `docs/SPEC.md` section 4, which describe a merge gate that is specified and not built yet.
- `bin/vendor-skills.sh` and `bin/soften-tdd.py` refuse to run. `packs/` is superseded and kept because schema 4 manifests refer to it. Leave all three alone.
- The tests are written for bash 3.2 (macOS) and run on bash 5 in CI. Each test builds throwaway fixtures; none writes into a real project.

## Data boundary

The tool writes into other repositories, so never commit a machine path, credential, address or project data here. Test fixtures use invented content. `--rules` refuses a source that matches its patterns for a machine path, credential, email, IP address or private hostname. It does not catch other data; keep that check and do not rely on it alone.

## Decisions and receipts

- Rulings live in `docs/decisions/`, one dated file each. Add one for a durable decision the owner has made.
- Each change carries a work receipt in `docs/receipts/`, named for the branch with a leading `feat/` or `fix/` removed and other slashes turned into dashes. It has three non-empty sections: `Models`, `Skills`, `Reviews`. The folder is created by the first receipt. Nothing checks for a receipt yet.

## Unverified

- `README.md` "Status" says no remote exists. A GitHub remote does exist, so that line is out of date.
