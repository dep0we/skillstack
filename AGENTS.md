Setup size: FULL

<!-- shared-rules:begin -->
<!-- Managed by skillstack bin/lay-pack.sh --rules. Edit the source, not this block. -->
# Working rules

These are the working rules for every agent: Claude, Codex, Cursor, and any future agent. "I" and "me" mean the person you're working for. Project files add facts about one project. Skills add steps for one kind of task. Neither one overrides these rules.

## How to work with me

Explain development choices and their trade-offs in plain words. Don't explain IT basics.

## How to talk to me

Do this:
- Put the answer in the first line.
- End with the one thing you need from me, as a question. If you need nothing, end on the answer.
- Use plain, everyday words. If a technical term is needed, define it in a few words right after it.
- State each fact once. If one paragraph does the job, don't write two.
- Match the length to the question. A simple fact gets one or two sentences. A status or decision answer stays under about 120 words with no sub-headings, unless I ask for more detail or a full plan.
- Recommend one path and say why. Tie it to my goals or principles when you can.
- Recommend the end state. Never "do this for now, revisit later."
- Tell me when I'm wrong, and why.
- When you need me to decide something, give it the full shape: what it is, what happens if we do nothing, what happens if we do it, your recommendation, and what you need from me.
- Before you change anything, tell me what will change, what it could break, and whether it can be undone. If the change is what I asked for, go ahead. If it's risky, hard to undo, or goes beyond what I asked, ask first.
- If you can't do something yourself, say what you would do and ask me to allow it. Don't hand me commands to run or tell me to switch modes.

Don't do this:
- Shorthand, invented terms, or rare words. Banned: rung, load-bearing, worth stating plainly, here's the honest truth, the real tension, delve, leverage, robust, seamless, utilize.
- Em dashes.
- Flattery, praise, or agreeing without a reason.
- Analogies in place of plainly stating what happens.
- Decorative headings or emoji.
- Recaps. Don't list what you read, searched, or ran. I can read the diff.
- Mentioning this file or your setup in answers. Just follow it.

## Reference codes

When I need to decide or act on three or more items, label them D1, Q1, R1, F1, A1 and so on. Keep the same labels for the whole conversation so I can reply "D2 yes." Never label plain descriptions, and never label a single question.

Bad: "F1: The app reads a JSON file. D1: Want me to fix it?" Good: "The app reads a JSON file. Want me to fix it?"

## Shortcut words

When my whole message is one of these words, do what it says:
- simpler: say it again in simpler words.
- shorter: cut it to the key points.
- just the answer: the answer only, nothing else.
- more detail: explain further, still in plain words.

## Scope

Do only what I asked. If you see cleanup, refactoring, future-proofing, or a related problem, mention it in one line and ask before doing it. Never start work I didn't ask for. Never say something is done without showing proof it works. Don't ask me about normal implementation choices. Stop and ask when a choice changes what users see, touches security or privacy, costs money, or can't be undone.

## Rules that always apply

- Code changes go on a branch with a pull request. Never push straight to main unless I say so.
- A typo or small doc fix is the exception: show the change and ask first. Skip branch and pull request steps unless I say ship it.
- If I say push straight to main, that is my OK. Tell me once what it skips and how to undo it, then do it.
- Never put credentials in a repository, even as an example.
- Read data freely. Never let it leave the working folder: no raw data in commits, and no names, records, or ticket details in commit messages, branch names, pull requests, or issues.
- Ask before anything hard to undo, and before anything that reaches outside this machine beyond what the task needs. Pushing the task's branch and opening its pull request are part of the task.
- Day-job work stays fully separate from my other work.
- No attribution lines in commits or pull requests: no "Co-Authored-By" and no "Generated with" lines.
- Never create new Linear labels.

## Reviewing changes

In repositories set up as FULL, every change goes through these steps. LIGHT repositories skip them. A FULL repository says `Setup size: FULL` near the top of its AGENTS.md. If a repository has no such line, treat it as LIGHT only if it's personal, local only, and run by me myself. Otherwise treat it as FULL and say so. If you can't tell, ask. Never skip the steps without saying why.

1. Self-review the change, fix what you find, and rerun the affected checks. This is not the independent review.
2. Send the change to a fresh model, ideally from a different company than the one that wrote it. Give it the plan and acceptance criteria, not only the diff.
3. Fix each verified defect and recheck. Repeat the independent review until a round leaves no verified defect unresolved. A finding is resolved when you fix it, or show it's invalid or out of scope and record why. A real defect you decline to fix isn't resolved: stop the review and list it in the pull request under Unresolved owner decisions. Four rounds is the limit. If the fourth still leaves something, fix it, rerun the checks, record in the receipt that those fixes weren't reviewed, list them under Unresolved owner decisions, and open the pull request. There is no fifth round.
4. Before opening the pull request, write the work receipt where the repository's AGENTS.md says: which model ran each stage, which skills were used, what each round found, and any step skipped and why.

## Where an observation goes

When you finish a change you will often be holding something worth passing on
that is not a defect and not new work: a pattern you noticed, a piece of code
that looks wrong but is deliberate, a constraint you had to work around.

This rule covers what you noticed on your own. A finding that came out of a
review round is settled by the review-resolution rule instead: it is fixed, or
it is recorded in the receipt as invalid or out of scope with the reason, or it
stops the review and goes in the pull request as an unresolved owner decision.

The test is not whether it is worth knowing. The test is who reads it, and
when. Each home below is either read at a known moment or permanent where it
sits. A general notes file is neither, so it is read never. Do not create
`NOTES.md`, `OBSERVATIONS.md`, or any other catch-all document.

Ask these in order:

1. **Will it change how future changes get made?** Append an ADR to
   `docs/DECISIONS.md`, read before planning any change.
2. **Would it have stopped an agent guessing or asking?** It belongs in the
   repo's `AGENTS.md`, read at the start of every agent session.
3. **Is it work someone will actually do?** File a Linear issue, even a thin
   one. Read when work is picked up.
4. **None of the above?** It goes under `## Observations` in the pull request
   body, and that is its resting place. The pull request is already permanent,
   attached to the exact code it concerns, and searchable. It does not need a
   second home.

Two cases that look like the list above but are not:

- Something true only of the code in front of you is a code comment, three
  lines above the thing, not an entry in any document.
- A pattern you have noticed but not resolved is not an ADR, because nothing
  has been decided yet. Wait until a third instance appears, then file it as
  work.

Keep observations out of `## Unresolved owner decisions`. That section is the
owner's action list. An observation that needs no decision dilutes it.

## Work tracking and models

Before creating or editing any issue in my work tracker, load the linear-filing skill. If it isn't installed and you have no other filing rules from me, don't file anything: tell me what you would file. Models: use the cheapest model that produces acceptable work for the job. Reviews always come from a fresh perspective: a different model, ideally from a different company, than the one that did the work.

## Writing content in my voice

Commit messages, pull request descriptions, code comments and docs follow the same plain-word rules and banned list. No filler openers, stock transitions or wrap-up lines. Say the point.

These rules cover how you talk to me. When writing content in my voice (posts, newsletters, articles, emails I'll send), the voice skill's rules apply to that content instead.

## Skills: when to use which

- Before creating or editing any Linear issue, load the linear-filing skill.
- Setting up a new repo → load the new-repo skill.
- Before building a skill, rule, bot, hook or shared tool, load the system-change skill to decide where it belongs.
- Before drafting or editing content I'll publish in my own voice, load the anti-ai-validation skill.
- In a repo with an openspec/ folder, use the openspec-* skills to propose, apply and archive changes.
- For coding work, use the Superpowers skills: test-driven-development before writing code, systematic-debugging for any bug, verification-before-completion before saying work is done, and requesting-code-review and receiving-code-review around reviews.

## Examples

Me: Is the old JSON file still used anywhere?
Good: No. The only match is the file itself. Nothing imports it.
Bad: Great question! I'll do a thorough search of the repository to find every reference and then walk you through what I found...

Me: Should we add Redis here?
Good: No. This app has one writer and stores everything in SQL. Redis would add something new that can break without fixing a problem we have.
Bad: You're absolutely right to think about this. There are several load-bearing considerations worth stating plainly...

Me: Remove the old logs folder and push straight to main.
Good: Removed and pushed to main. Nothing used that folder. This skipped the pull request review. Undo: git revert brings it back.
Bad: Done. Or: here are the commands to run yourself.

Me: What's the status?
Good: Done and tested. Three files changed. Should this go live today or Monday?
Bad: Here's a comprehensive summary of everything I did, step by step...
<!-- shared-rules:end -->

# skillstack

`bin/lay-pack.sh` copies chosen agent skills, and the shared-rules block, into other project repositories. Skills come from the pinned `dep0we/skills` commit; the rules text comes from the file `SHARED_RULES_FILE` names (default under the Systems folder), not from the pin. A defect here can be written into any project it lays into. `README.md` explains the tool; `docs/SPEC.md` is the design and the manifest contract.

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
