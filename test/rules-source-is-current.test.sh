#!/bin/bash
# The default rules source is the claude-config checkout's origin/main. Before
# laying, that is compared with the live remote (ls-remote: nothing in the
# checkout changes). Behind, or unreachable, stops the run unless
# --allow-stale-rules says to lay the local commit anyway, and the manifest
# records whether the commit was confirmed current.
source "$(dirname "$0")/helpers.sh"

out="$(new_out)"
unset SHARED_RULES_FILE
ORIGIN="$FIXTURE_DIR/rules-origin"
CC="$FIXTURE_DIR/rules-clone"
mkdir -p "$ORIGIN/user"
git -C "$ORIGIN" init --quiet -b main
git -C "$ORIGIN" config user.email test@example.invalid
git -C "$ORIGIN" config user.name test
printf '# Made-up rules\n\nFirst made-up version.\n' > "$ORIGIN/user/shared-rules.md"
git -C "$ORIGIN" add -A
git -C "$ORIGIN" commit --quiet -m one
git clone --quiet "$ORIGIN" "$CC" 2>/dev/null
export CLAUDE_CONFIG_REPO="$CC"

# ---------------------------------------------------------------- current
t="$(new_target)" || exit 1
run_lay "$out" --rules "$t"
check_eq "a current checkout lays: exit 0" 0 "$?"
check_eq "the manifest says the commit was confirmed current" "true" "$(jq -r '.rules.sourceConfirmedCurrent' "$t/.vendored-skills.json")"
check "the report says it was confirmed" grep -q "confirmed current" "$out"
cp "$t/.vendored-skills.json" "$t/m.before"
cp "$t/AGENTS.md" "$t/a.before"
run_lay "$out" --rules "$t"
check "a second run changes nothing in the manifest" cmp -s "$t/.vendored-skills.json" "$t/m.before"
check "nor in AGENTS.md" cmp -s "$t/AGENTS.md" "$t/a.before"
check "the checkout's refs did not move" test "$(git -C "$CC" rev-parse origin/main)" = "$(git -C "$ORIGIN" rev-parse HEAD)"

# ----------------------------------------------------------------- behind
printf '# Made-up rules\n\nSecond made-up version.\n' > "$ORIGIN/user/shared-rules.md"
git -C "$ORIGIN" commit --quiet -am two
before_ref="$(git -C "$CC" rev-parse origin/main)"
t2="$(new_target)" || exit 1
run_lay "$out" --rules "$t2"
check_eq "a checkout that is behind stops: exit 1" 1 "$?"
check "the message says behind and names the fetch" grep -q "behind" "$out"
check "it names git fetch" grep -q "fetch origin" "$out"
check "it names the flag" grep -q -- "--allow-stale-rules" "$out"
check "nothing was written: no AGENTS.md" test ! -f "$t2/AGENTS.md"
check "nothing was written: no manifest" test ! -f "$t2/.vendored-skills.json"
check_eq "the checkout was not fetched" "$before_ref" "$(git -C "$CC" rev-parse origin/main)"

t3="$(new_target)" || exit 1
run_lay "$out" --rules --allow-stale-rules "$t3"
check_eq "with the flag the local commit is laid: exit 0" 0 "$?"
check "the older text is what was laid" grep -q "First made-up version." "$t3/AGENTS.md"
check_eq "the manifest says it was not confirmed" "false" "$(jq -r '.rules.sourceConfirmedCurrent' "$t3/.vendored-skills.json")"
check "the report says so" grep -q "NOT confirmed current" "$out"

# After a fetch it is current again, and the confirmed field follows.
git -C "$CC" fetch --quiet origin
run_lay "$out" --rules "$t3"
check_eq "after a fetch the run exits 0" 0 "$?"
check "the new text is laid" grep -q "Second made-up version." "$t3/AGENTS.md"
check_eq "and confirmed current is true" "true" "$(jq -r '.rules.sourceConfirmedCurrent' "$t3/.vendored-skills.json")"

# ------------------------------------------------------------ unreachable
CC2="$FIXTURE_DIR/rules-clone-offline"
git clone --quiet "$ORIGIN" "$CC2" 2>/dev/null
git -C "$CC2" remote set-url origin "$FIXTURE_DIR/no-such-remote"
t4="$(new_target)" || exit 1
CLAUDE_CONFIG_REPO="$CC2" run_lay "$out" --rules "$t4"
check_eq "an unreachable remote stops: exit 1" 1 "$?"
check "the message says it could not be reached" grep -q "could not be reached" "$out"
check "it names the flag" grep -q -- "--allow-stale-rules" "$out"
check "nothing was written" test ! -f "$t4/AGENTS.md"
t5="$(new_target)" || exit 1
CLAUDE_CONFIG_REPO="$CC2" run_lay "$out" --rules --allow-stale-rules "$t5"
check_eq "with the flag an unreachable remote lays: exit 0" 0 "$?"
check_eq "and is recorded as not confirmed" "false" "$(jq -r '.rules.sourceConfirmedCurrent' "$t5/.vendored-skills.json")"

# ---------------------------------------- an explicit file is not compared
printf '# Made-up\n\nExplicit file.\n' > "$FIXTURE_DIR/explicit.md"
t6="$(new_target)" || exit 1
SHARED_RULES_FILE="$FIXTURE_DIR/explicit.md" CLAUDE_CONFIG_REPO="$CC2" run_lay "$out" --rules "$t6"
check_eq "an explicit file lays without any remote: exit 0" 0 "$?"
check_eq "and records no confirmed field" "null" "$(jq -c '.rules.sourceConfirmedCurrent' "$t6/.vendored-skills.json")"

rm -rf "$t" "$t2" "$t3" "$t4" "$t5" "$t6" "$out"
finish
