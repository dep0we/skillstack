#!/bin/bash
# --rules keeps one managed block at the top of the project's AGENTS.md,
# between two marker lines. The guarantees that matter: running it twice changes
# nothing, a hand-edited block is reported and skipped rather than overwritten,
# and nothing outside the markers is ever touched.
source "$(dirname "$0")/helpers.sh"

BEGIN='<!-- shared-rules:begin -->'
END='<!-- shared-rules:end -->'

rules="$FIXTURE_DIR/shared-rules.md"
printf '# Working rules\n\nAnswer first. Plain words.\n' > "$rules"
export SHARED_RULES_FILE="$rules"

t="$(new_target)" || exit 1
out="$(new_out)"
m="$t/.vendored-skills.json"
a="$t/AGENTS.md"

# Rules alone never need the skills source, so a source that cannot be read
# must not block them.
SKILLS_REPO="$FIXTURE_DIR/not-here" run_lay "$out" --rules "$t"
check_eq "--rules alone exits 0 without a skills clone" 0 "$?"

# ------------------------------------------------------------ create
check "created AGENTS.md" test -f "$a"
check_eq "begin marker is the first line" "$BEGIN" "$(sed -n 1p "$a")"
check_eq "end marker is the last line" "$END" "$(tail -n 1 "$a")"
check "the rules text is inside" grep -q "Answer first. Plain words." "$a"
check_eq "exactly one begin marker" "1" "$(grep -cxF "$BEGIN" "$a" | tr -d ' ')"
check_eq "exactly one end marker" "1" "$(grep -cxF "$END" "$a" | tr -d ' ')"
check "says what it did" grep -q "created AGENTS.md" "$out"

check_eq "manifest is schema 5" "5" "$(jq -r '.schemaVersion' "$m")"
check_eq "records the target file" "AGENTS.md" "$(jq -r '.rules.file' "$m")"
check_eq "records the source's hash" "$(shasum -a 256 "$rules" | awk '{print $1}')" \
  "$(jq -r '.rules.sourceSha256' "$m")"
block_now="$(sed -n "1,\$p" "$a" | shasum -a 256 | awk '{print $1}')"
check_eq "records the block's hash" "$block_now" "$(jq -r '.rules.blockSha256' "$m")"
label="$(jq -r '.rules.source' "$m")"
check_fails "the source label carries no absolute path" bash -c 'case "$1" in /*) exit 0;; *) exit 1;; esac' _ "$label"
check_fails "nor the fixture directory" grep -qF "$FIXTURE_DIR" "$m"
check_eq "no skills recorded by a rules-only run" "0" "$(jq '.skills | length' "$m")"
check "no skill directory created" test ! -d "$t/.claude"
check "no .gitignore rule added by a rules-only run" test ! -f "$t/.gitignore"

# --------------------------------------------------------- idempotent
cp "$a" "$a.before"
cp "$m" "$m.before"
run_lay "$out" --rules "$t"
check_eq "a second run exits 0" 0 "$?"
check "AGENTS.md is byte-identical" cmp -s "$a" "$a.before"
check "the manifest is byte-identical too" cmp -s "$m" "$m.before"
check "says it is unchanged" grep -q "unchanged" "$out"
rm -f "$a.before" "$m.before"

# ----------------------------------------- the source changes: update in place
# Content around the block, including a missing final newline, must survive.
printf 'my own notes above\n%s\nmy notes below\nlast line with no newline' "$(cat "$a")" > "$a.x"
mv "$a.x" "$a"
# That put text above the begin marker; a run must leave it exactly where it is.
printf '# Working rules\n\nAnswer first. Plain words. Now with a new line.\n' > "$rules"
run_lay "$out" --rules "$t"
check_eq "a changed source exits 0" 0 "$?"
check "says it updated the block" grep -q "updated the rules block" "$out"
check "the new text is in the block" grep -q "Now with a new line." "$a"
check_eq "the first line outside the block is untouched" "my own notes above" "$(sed -n 1p "$a")"
check "the text below the block is untouched" grep -qx "my notes below" "$a"
check_eq "the last line, which had no newline, is untouched" "last line with no newline" "$(tail -n 1 "$a")"
check "the file still ends with no trailing newline" test -n "$(tail -c 1 "$a")"
check_eq "still exactly one begin marker" "1" "$(grep -cxF "$BEGIN" "$a" | tr -d ' ')"
check_eq "the manifest's source hash moved" "$(shasum -a 256 "$rules" | awk '{print $1}')" \
  "$(jq -r '.rules.sourceSha256' "$m")"

# ------------------------------------------------ an existing AGENTS.md
t2="$(new_target)" || exit 1
printf '# Project notes\n\nKeep this.\n' > "$t2/AGENTS.md"
cp "$t2/AGENTS.md" "$t2/orig"
run_lay "$out" --rules "$t2"
check_eq "inserting into an existing file exits 0" 0 "$?"
check_eq "the heading stays on line 1" "# Project notes" "$(sed -n 1p "$t2/AGENTS.md")"
check_eq "the block follows the heading" "$BEGIN" "$(sed -n 3p "$t2/AGENTS.md")"
check "says it added the block" grep -q "added the rules block after line 1" "$out"
check_eq "the original content follows the block" "Keep this." "$(tail -n 1 "$t2/AGENTS.md")"
rm -f "$t2/orig"

# ---------------------------------------------------- hand edit: skip, exit 2
printf 'ONE HAND-WRITTEN LINE\n' > "$t2/edit"
{ head -n 3 "$t2/AGENTS.md"; cat "$t2/edit"; tail -n +4 "$t2/AGENTS.md"; } > "$t2/AGENTS.new"
mv "$t2/AGENTS.new" "$t2/AGENTS.md"
rm -f "$t2/edit"
printf '# Working rules\n\nA newer source that must not clobber the edit.\n' > "$rules"
recorded_block="$(jq -r '.rules.blockSha256' "$t2/.vendored-skills.json")"
cp "$t2/AGENTS.md" "$t2/AGENTS.expect"
run_lay "$out" --rules "$t2"
check_eq "an edited block exits 2" 2 "$?"
check "reports it was left alone" grep -q "edited since it was laid down" "$out"
check "tells how to take the shared version" grep -q "delete everything" "$out"
check "AGENTS.md is byte-identical to before the run" cmp -s "$t2/AGENTS.md" "$t2/AGENTS.expect"
check "the hand-written line survived" grep -qx "ONE HAND-WRITTEN LINE" "$t2/AGENTS.md"
check_eq "the manifest keeps the ORIGINAL block hash" "$recorded_block" \
  "$(jq -r '.rules.blockSha256' "$t2/.vendored-skills.json")"
run_lay "$out" --rules "$t2"
check_eq "and the warning persists on the next run" 2 "$?"

# The way back: delete the block, run again, and the shared version returns.
{ sed -n '/^<!-- shared-rules:end -->$/,$p' "$t2/AGENTS.md" | tail -n +2; } > "$t2/AGENTS.rest"
mv "$t2/AGENTS.rest" "$t2/AGENTS.md"
run_lay "$out" --rules "$t2"
check_eq "after the block is deleted, a run exits 0" 0 "$?"
check "the new source text is laid" grep -q "A newer source that must not clobber" "$t2/AGENTS.md"
check "the content below the old block is still there" grep -q "Keep this." "$t2/AGENTS.md"
check_fails "and the hand-written line went with the block" grep -q "ONE HAND-WRITTEN LINE" "$t2/AGENTS.md"

# A block the manifest has never heard of is not overwritten either.
t3="$(new_target)" || exit 1
printf '%s\nsomeone else wrote this\n%s\n' "$BEGIN" "$END" > "$t3/AGENTS.md"
run_lay "$out" --rules "$t3"
check_eq "an unrecorded block exits 2" 2 "$?"
check "says it is not recorded" grep -q "not recorded" "$out"
check "and the block is as it was" grep -qx "someone else wrote this" "$t3/AGENTS.md"

# Broken markers are an integrity refusal, written nowhere.
t4="$(new_target)" || exit 1
printf '%s\nhalf a block\n' "$BEGIN" > "$t4/AGENTS.md"
cp "$t4/AGENTS.md" "$t4/orig"
run_lay "$out" --rules "$t4"
check_eq "a lone begin marker exits 1" 1 "$?"
check "AGENTS.md was not changed" cmp -s "$t4/AGENTS.md" "$t4/orig"
check "no manifest written" test ! -f "$t4/.vendored-skills.json"

# -------------------------------------------------- dry run writes nothing
t5="$(new_target)" || exit 1
run_lay "$out" --rules --dry-run "$t5"
check_eq "dry run exits 0" 0 "$?"
check "says what it would do" grep -q "would create AGENTS.md" "$out"
check "wrote no AGENTS.md" test ! -f "$t5/AGENTS.md"
check "wrote no manifest" test ! -f "$t5/.vendored-skills.json"

# ------------------------------------- with skills in the same run
t6="$(new_target)" || exit 1
printf '# Working rules\n\nCombined run.\n' > "$rules"
run_lay "$out" --skills "executing-plans" --rules "$t6"
check_eq "skills and rules together exit 0" 0 "$?"
check "skills were laid" test -f "$t6/.claude/skills/executing-plans/SKILL.md"
check "rules were laid" grep -q "Combined run." "$t6/AGENTS.md"
check_eq "both are in the manifest" "executing-plans AGENTS.md" \
  "$(jq -r '(.skills | keys | join(",")) + " " + .rules.file' "$t6/.vendored-skills.json")"
# A rules skip must not stop the skills from being laid, and still exits 2.
{ head -n 3 "$t6/AGENTS.md"; echo EDIT; tail -n +4 "$t6/AGENTS.md"; } > "$t6/AGENTS.x" && mv "$t6/AGENTS.x" "$t6/AGENTS.md"
printf '%s\n' "# Working rules" "" "Newer." > "$rules"
run_lay "$out" --skills "executing-plans,brainstorming" --rules "$t6"
check_eq "a skipped rules block exits 2" 2 "$?"
check "but the new skill was laid" test -f "$t6/.claude/skills/brainstorming/SKILL.md"

# ------------------------------------------- a source that looks private
printf '# Working rules\n' > "$rules"
for bad in \
  'Config lives in /Users/someone/Documents/notes' \
  'token = abcdef0123456789abcdef' \
  'key ghp_abcdefghijklmnopqrstuvwxyz0123456789' \
  '-----BEGIN RSA PRIVATE KEY-----' \
  'mail me at someone@example.com' \
  'host 10.20.30.40 is the box' \
  'synced at /Volumes/Backup/data' \
  'C:\Users\someone\notes'
do
  printf '# Working rules\n%s\n' "$bad" > "$rules"
  tp="$(new_target)" || exit 1
  run_lay "$out" --rules "$tp"
  check_eq "refuses a source holding: $bad" 1 "$?"
  check "says it looks private" grep -q "looks like it holds private data" "$out"
  check "wrote no AGENTS.md" test ! -f "$tp/AGENTS.md"
  check "wrote no manifest" test ! -f "$tp/.vendored-skills.json"
  rm -rf "$tp"
done
# The scan reports a line number and a kind, never the text it matched.
printf '# Working rules\ntoken = abcdef0123456789abcdef\n' > "$rules"
tp="$(new_target)" || exit 1
run_lay "$out" --rules "$tp"
check_fails "the report does not echo the matching text" grep -q "abcdef0123456789abcdef" "$out"
check "it names the line" grep -q "line(s): 2" "$out"
rm -rf "$tp"

# A source that carries the markers would corrupt the block.
printf '# Working rules\n%s\n' "$BEGIN" > "$rules"
tp="$(new_target)" || exit 1
run_lay "$out" --rules "$tp"
check_eq "refuses a source containing the markers" 1 "$?"
rm -rf "$tp"

# Missing and empty sources.
export SHARED_RULES_FILE="$FIXTURE_DIR/nope.md"
tp="$(new_target)" || exit 1
run_lay "$out" --rules "$tp"
check_eq "refuses a missing rules source" 1 "$?"
: > "$rules"
export SHARED_RULES_FILE="$rules"
run_lay "$out" --rules "$tp"
check_eq "refuses an empty rules source" 1 "$?"
rm -rf "$tp"

# ------------------------------------------------ the default source
# With no SHARED_RULES_FILE the rules come from user/shared-rules.md at
# origin/main of the claude-config clone (CLAUDE_CONFIG_REPO), read with git,
# never from the working tree and never from any other file.
CC_ORIGIN="$FIXTURE_DIR/cc-origin"
CC="$FIXTURE_DIR/cc"
mkdir -p "$CC_ORIGIN/user"
git -C "$CC_ORIGIN" init --quiet -b main
git -C "$CC_ORIGIN" config user.email test@example.invalid
git -C "$CC_ORIGIN" config user.name test
printf '# Shared rules\n\nDefault source.\n' > "$CC_ORIGIN/user/shared-rules.md"
printf '# Personal\n\nMust never be laid.\n' > "$CC_ORIGIN/user/about-dan.md"
git -C "$CC_ORIGIN" add -A
git -C "$CC_ORIGIN" commit --quiet -m "rules one"
RULES_COMMIT="$(git -C "$CC_ORIGIN" rev-parse HEAD)"
printf 'unrelated\n' > "$CC_ORIGIN/other.txt"
git -C "$CC_ORIGIN" add -A
git -C "$CC_ORIGIN" commit --quiet -m "unrelated change"
git clone --quiet "$CC_ORIGIN" "$CC" 2>/dev/null
git -C "$CC" config user.email test@example.invalid
git -C "$CC" config user.name test
# A local commit and a working-tree edit that origin/main does not have.
printf '# Shared rules\n\nLOCAL ONLY.\n' > "$CC/user/shared-rules.md"
git -C "$CC" commit --quiet -am "local only"
printf '# Shared rules\n\nUNCOMMITTED.\n' > "$CC/user/shared-rules.md"

# The old default file is present on purpose: it must never be used.
mkdir -p "$FIXTURE_DIR/sysroot/projects/agent-config"
printf '# Old\n\nOld Systems file must never be laid.\n' > "$FIXTURE_DIR/sysroot/projects/agent-config/shared-rules.md"

t7="$(new_target)" || exit 1
env -u SHARED_RULES_FILE SYSTEMS_ROOT="$FIXTURE_DIR/sysroot" CLAUDE_CONFIG_REPO="$CC" "$LAY" --rules "$t7" > "$out" 2>&1
check_eq "the default source is the claude-config clone" 0 "$?"
check "it lays user/shared-rules.md from origin/main" grep -q "Default source." "$t7/AGENTS.md"
check_fails "not the local-only commit" grep -q "LOCAL ONLY" "$t7/AGENTS.md"
check_fails "not the working tree" grep -q "UNCOMMITTED" "$t7/AGENTS.md"
check_fails "never the personal file" grep -q "Must never be laid" "$t7/AGENTS.md"
check_fails "never the old Systems file" grep -q "Old Systems file" "$t7/AGENTS.md"
check_eq "the manifest names the source" "claude-config user/shared-rules.md" "$(jq -r '.rules.source' "$t7/.vendored-skills.json")"
check_eq "and the commit that last changed the file" "$RULES_COMMIT" "$(jq -r '.rules.sourceCommit' "$t7/.vendored-skills.json")"
check_eq "the source hash is the file at that commit" "$(git -C "$CC_ORIGIN" show "$RULES_COMMIT:user/shared-rules.md" | shasum -a 256 | awk '{print $1}')" \
  "$(jq -r '.rules.sourceSha256' "$t7/.vendored-skills.json")"
check "the report names the commit" grep -q "${RULES_COMMIT:0:12}" "$out"
check_fails "no machine path in the manifest" grep -qF "$FIXTURE_DIR" "$t7/.vendored-skills.json"
check_fails "the tool never names the personal file" grep -q "about-dan\|working-with-dan" "$LAY"

# An unrelated commit on main does not change a laid copy or its manifest.
cp "$t7/AGENTS.md" "$t7/AGENTS.before"
cp "$t7/.vendored-skills.json" "$t7/m.before"
printf 'more\n' >> "$CC_ORIGIN/other.txt"
git -C "$CC_ORIGIN" commit --quiet -am "another unrelated change"
git -C "$CC" fetch --quiet origin
env -u SHARED_RULES_FILE CLAUDE_CONFIG_REPO="$CC" "$LAY" --rules "$t7" > "$out" 2>&1
check_eq "a second default run exits 0" 0 "$?"
check "AGENTS.md is byte-identical" cmp -s "$t7/AGENTS.md" "$t7/AGENTS.before"
check "the manifest is byte-identical" cmp -s "$t7/.vendored-skills.json" "$t7/m.before"

# A change to the rules file moves the block and the recorded commit.
printf '# Shared rules\n\nSecond version.\n' > "$CC_ORIGIN/user/shared-rules.md"
git -C "$CC_ORIGIN" commit --quiet -am "rules two"
RULES_COMMIT2="$(git -C "$CC_ORIGIN" rev-parse HEAD)"
git -C "$CC" fetch --quiet origin
env -u SHARED_RULES_FILE CLAUDE_CONFIG_REPO="$CC" "$LAY" --rules "$t7" > "$out" 2>&1
check_eq "a changed rules file exits 0" 0 "$?"
check "the new text is laid" grep -q "Second version." "$t7/AGENTS.md"
check_eq "the recorded commit moved" "$RULES_COMMIT2" "$(jq -r '.rules.sourceCommit' "$t7/.vendored-skills.json")"

# An explicit SHARED_RULES_FILE still wins, and records no commit.
t8="$(new_target)" || exit 1
printf '# Working rules\n\nExplicit file.\n' > "$rules"
SHARED_RULES_FILE="$rules" CLAUDE_CONFIG_REPO="$CC" "$LAY" --rules "$t8" > "$out" 2>&1
check_eq "an explicit file exits 0" 0 "$?"
check "it is the explicit file that is laid" grep -q "Explicit file." "$t8/AGENTS.md"
check_eq "no commit is recorded for it" "null" "$(jq -c '.rules.sourceCommit' "$t8/.vendored-skills.json")"

# Every way the default can be missing is a stop, with nothing written and no
# fall back to the old Systems file.
refuse_default() {  # refuse_default <description> <repo path>
  local tp
  tp="$(new_target)" || exit 1
  env -u SHARED_RULES_FILE SYSTEMS_ROOT="$FIXTURE_DIR/sysroot" CLAUDE_CONFIG_REPO="$2" "$LAY" --rules "$tp" > "$out" 2>&1
  check_eq "$1: exits 1" 1 "$?"
  check "$1: names CLAUDE_CONFIG_REPO" grep -q "CLAUDE_CONFIG_REPO" "$out"
  check "$1: wrote no AGENTS.md" test ! -f "$tp/AGENTS.md"
  check "$1: wrote no manifest" test ! -f "$tp/.vendored-skills.json"
  rm -rf "$tp"
}
refuse_default "no clone" "$FIXTURE_DIR/not-here"
mkdir -p "$FIXTURE_DIR/plain-dir"
refuse_default "not a git repository" "$FIXTURE_DIR/plain-dir"
git init --quiet "$FIXTURE_DIR/no-origin"
refuse_default "no origin/main" "$FIXTURE_DIR/no-origin"
git clone --quiet "$CC_ORIGIN" "$FIXTURE_DIR/cc-nofile" 2>/dev/null
git -C "$CC_ORIGIN" rm --quiet user/shared-rules.md
git -C "$CC_ORIGIN" commit --quiet -m "rules removed"
git -C "$FIXTURE_DIR/cc-nofile" fetch --quiet origin
refuse_default "file absent at origin/main" "$FIXTURE_DIR/cc-nofile"
# A local branch called origin/main must not win over the remote-tracking one.
git clone --quiet "$CC_ORIGIN" "$FIXTURE_DIR/cc-trick" 2>/dev/null
git -C "$FIXTURE_DIR/cc-trick" config user.email test@example.invalid
git -C "$FIXTURE_DIR/cc-trick" config user.name test
git -C "$FIXTURE_DIR/cc-trick" checkout --quiet -b origin/main
printf '# Shared rules\n\nBRANCH TRICK.\n' > "$FIXTURE_DIR/cc-trick/user/shared-rules.md"
git -C "$FIXTURE_DIR/cc-trick" add -A
git -C "$FIXTURE_DIR/cc-trick" commit --quiet -m "trick"
git -C "$FIXTURE_DIR/cc-trick" update-ref -d refs/remotes/origin/main
refuse_default "only a local branch named origin/main" "$FIXTURE_DIR/cc-trick"
# A name that looks like the full ref, with nothing at the real one.
git clone --quiet "$CC_ORIGIN" "$FIXTURE_DIR/cc-trick2" 2>/dev/null
git -C "$FIXTURE_DIR/cc-trick2" config user.email test@example.invalid
git -C "$FIXTURE_DIR/cc-trick2" config user.name test
git -C "$FIXTURE_DIR/cc-trick2" branch refs/remotes/origin/main "$RULES_COMMIT2"
git -C "$FIXTURE_DIR/cc-trick2" update-ref -d refs/remotes/origin/main
refuse_default "a local branch named like the full ref" "$FIXTURE_DIR/cc-trick2"
# The trick branch really holds a good rules file, so only the ref name stops it.
check "the trick branch holds a rules file" git -C "$FIXTURE_DIR/cc-trick2" cat-file -e "refs/heads/refs/remotes/origin/main:user/shared-rules.md"
# A signature line in the log must not end up in the recorded commit.
git -C "$CC" config log.showSignature true
tsig="$(new_target)" || exit 1
env -u SHARED_RULES_FILE CLAUDE_CONFIG_REPO="$CC" "$LAY" --rules "$tsig" > "$out" 2>&1
check_eq "log.showSignature does not matter" 0 "$?"
rm -rf "$tsig"
git -C "$CC" config --unset log.showSignature
# A symlink or a folder at the rules path is not the rules.
git clone --quiet "$CC_ORIGIN" "$FIXTURE_DIR/cc-link" 2>/dev/null
git -C "$FIXTURE_DIR/cc-link" config user.email test@example.invalid
git -C "$FIXTURE_DIR/cc-link" config user.name test
git -C "$FIXTURE_DIR/cc-link" checkout --quiet -b main2
git -C "$FIXTURE_DIR/cc-link" rm --quiet user/shared-rules.md 2>/dev/null
ln -s about-dan.md "$FIXTURE_DIR/cc-link/user/shared-rules.md"
git -C "$FIXTURE_DIR/cc-link" add -A
git -C "$FIXTURE_DIR/cc-link" commit --quiet -m "symlink"
git -C "$FIXTURE_DIR/cc-link" update-ref refs/remotes/origin/main HEAD
refuse_default "a symlink at the rules path" "$FIXTURE_DIR/cc-link"
git clone --quiet "$CC_ORIGIN" "$FIXTURE_DIR/cc-dir" 2>/dev/null
git -C "$FIXTURE_DIR/cc-dir" config user.email test@example.invalid
git -C "$FIXTURE_DIR/cc-dir" config user.name test
git -C "$FIXTURE_DIR/cc-dir" rm --quiet user/shared-rules.md 2>/dev/null
mkdir -p "$FIXTURE_DIR/cc-dir/user/shared-rules.md"
printf 'x\n' > "$FIXTURE_DIR/cc-dir/user/shared-rules.md/x.md"
git -C "$FIXTURE_DIR/cc-dir" add -A
git -C "$FIXTURE_DIR/cc-dir" commit --quiet -m "folder"
git -C "$FIXTURE_DIR/cc-dir" update-ref refs/remotes/origin/main HEAD
refuse_default "a folder at the rules path" "$FIXTURE_DIR/cc-dir"
# An inherited GIT_DIR must not turn a plain folder into a clone.
tp="$(new_target)" || exit 1
env -u SHARED_RULES_FILE GIT_DIR="$CC/.git" CLAUDE_CONFIG_REPO="$FIXTURE_DIR/plain-dir" "$LAY" --rules "$tp" > "$out" 2>&1
check_eq "GIT_DIR does not make a plain folder a clone" 1 "$?"
check "wrote no AGENTS.md under GIT_DIR" test ! -f "$tp/AGENTS.md"
rm -rf "$tp"
# A plain folder inside another repository is not a clone.
mkdir -p "$FIXTURE_DIR/cc/sub-folder"
refuse_default "a folder inside a repository" "$FIXTURE_DIR/cc/sub-folder"
# A shallow clone cannot say which commit last changed the file.
git clone --quiet --depth 1 "file://$CC_ORIGIN" "$FIXTURE_DIR/cc-shallow" 2>/dev/null
refuse_default "a shallow clone" "$FIXTURE_DIR/cc-shallow"
# The built-in default path is named in the error when the variable is unset.
tp="$(new_target)" || exit 1
env -u SHARED_RULES_FILE -u CLAUDE_CONFIG_REPO HOME="$FIXTURE_DIR/emptyhome" "$LAY" --rules "$tp" > "$out" 2>&1
check_eq "no variable and no clone at the default path exits 1" 1 "$?"
check "it names the default path" grep -q "emptyhome/Projects/claude-config" "$out"
rm -rf "$tp"

rm -rf "$t" "$t2" "$t3" "$t4" "$t5" "$t6" "$t7" "$t8" "$out"
finish
