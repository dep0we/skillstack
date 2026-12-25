#!/bin/bash
# Where --rules puts the block in an existing AGENTS.md, and what a rules-only
# manifest records. The repository's own "Setup size:" line has to stay near the
# top, so the block goes after it. With no such line the block goes after the
# first heading, and with no heading, a missing file or an empty one, at the top.
# A block that is already there is never moved, wherever it sits.
source "$(dirname "$0")/helpers.sh"

BEGIN='<!-- shared-rules:begin -->'
END='<!-- shared-rules:end -->'
rules="$FIXTURE_DIR/shared-rules.md"
printf '# Working rules\n\nAnswer first.\n' > "$rules"
export SHARED_RULES_FILE="$rules"
out="$(new_out)"

lay() {  # lay <target> -- runs --rules, remembers the status in $RC
  run_lay "$out" --rules "$1"
  RC=$?
}
line_of() { grep -nxF "$2" "$1" | head -1 | cut -d: -f1; }

# ------------------------------------------- Setup size line as line 1
t="$(new_target)" || exit 1
printf 'Setup size: FULL\n\n# Project\n\nBody text.\n' > "$t/AGENTS.md"
cp "$t/AGENTS.md" "$t/orig"
lay "$t"
check_eq "exits 0" 0 "$RC"
check_eq "Setup size stays on line 1" "Setup size: FULL" "$(sed -n 1p "$t/AGENTS.md")"
check_eq "the block starts on line 3 (one blank line after it)" "3" "$(line_of "$t/AGENTS.md" "$BEGIN")"
check "says where it went" grep -q "after line 1" "$out"
check_eq "everything else is still there, in order" "" \
  "$(diff <(sed '/^'"$BEGIN"'$/,/^'"$END"'$/d' "$t/AGENTS.md" | cat -s) <(cat -s "$t/orig"))"
check "the change is only additions" bash -c '! diff "$1" "$2" | grep -q "^<"' _ "$t/orig" "$t/AGENTS.md"

# --------------- Setup size under a title heading: after the Setup size line
t2="$(new_target)" || exit 1
printf '# Project\n\nSetup size: FULL\n\nBody text.\n' > "$t2/AGENTS.md"
lay "$t2"
check_eq "the title stays on line 1" "# Project" "$(sed -n 1p "$t2/AGENTS.md")"
check_eq "Setup size stays on line 3" "Setup size: FULL" "$(sed -n 3p "$t2/AGENTS.md")"
check_eq "the block follows the Setup size line" "5" "$(line_of "$t2/AGENTS.md" "$BEGIN")"

# ----------------------- a Setup size line past line 20 is not near the top
t3="$(new_target)" || exit 1
{ printf '# Project\n'; for i in $(seq 1 25); do printf 'filler %s\n' "$i"; done; printf 'Setup size: FULL\n'; } > "$t3/AGENTS.md"
lay "$t3"
check_eq "the block goes after the first heading instead" "3" "$(line_of "$t3/AGENTS.md" "$BEGIN")"
check "says line 1" grep -q "after line 1" "$out"

# ------------------------------------ no Setup size line: after first heading
t4="$(new_target)" || exit 1
printf 'Some words first.\n\n## Section\n\nBody.\n' > "$t4/AGENTS.md"
lay "$t4"
check_eq "after the first heading (line 3)" "5" "$(line_of "$t4/AGENTS.md" "$BEGIN")"
check_eq "the words before it are untouched" "Some words first." "$(sed -n 1p "$t4/AGENTS.md")"
t4b="$(new_target)" || exit 1
printf '```\n# not a heading\n```\n\n# Real heading\n\nBody.\n' > "$t4b/AGENTS.md"
lay "$t4b"
check_eq "a hash line inside a code fence is not a heading" "7" "$(line_of "$t4b/AGENTS.md" "$BEGIN")"

# Fences as Markdown defines them: indented up to three spaces, tildes, a longer
# opening run that a shorter run does not close, and a different character.
for case_ in indented tilde longer mismatched; do
  tf="$(new_target)" || exit 1
  case "$case_" in
    indented)   printf '   ```\n# Example heading\n   ```\n\n# Real heading\n\nBody.\n' > "$tf/AGENTS.md" ;;
    tilde)      printf '~~~\n# Example heading\n~~~\n\n# Real heading\n\nBody.\n' > "$tf/AGENTS.md" ;;
    longer)     printf '````\n```\n# Example heading\n```\n````\n\n# Real heading\n\nBody.\n' > "$tf/AGENTS.md" ;;
    mismatched) printf '```\n~~~\n# Example heading\n~~~\n```\n\n# Real heading\n\nBody.\n' > "$tf/AGENTS.md" ;;
  esac
  lay "$tf"
  real="$(line_of "$tf/AGENTS.md" '# Real heading')"
  check_eq "fence ($case_): the block goes after the real heading" "$((real + 2))" "$(line_of "$tf/AGENTS.md" "$BEGIN")"
  rm -rf "$tf"
done

# A Setup size line inside a fence in the first 20 lines is not the size line.
tfs="$(new_target)" || exit 1
printf '# Head\n```\nSetup size: FULL\n```\ntext\n' > "$tfs/AGENTS.md"
lay "$tfs"
check_eq "a fenced Setup size line is ignored: block after the heading" "3" "$(line_of "$tfs/AGENTS.md" "$BEGIN")"
check_eq "and the fence is intact" "1" "$(awk '/^```$/ {n++} /shared-rules:begin/ && n % 2 == 1 {bad=1} END {print bad ? 0 : 1}' "$tfs/AGENTS.md")"
tfs2="$(new_target)" || exit 1
printf '~~~\nSetup size: FULL\n~~~\n\nSetup size: FULL\n\nBody.\n' > "$tfs2/AGENTS.md"
lay "$tfs2"
check_eq "the real Setup size line after a fence is used" "7" "$(line_of "$tfs2/AGENTS.md" "$BEGIN")"
rm -rf "$tfs" "$tfs2"

# ------------------------------------------------------ CRLF files
to_crlf() { sed 's/$/\r/' "$1" > "$1.crlf" && mv "$1.crlf" "$1"; }
tc="$(new_target)" || exit 1
printf 'Setup size: FULL\r\n\r\n# Project\r\n\r\nBody.\r\n' > "$tc/AGENTS.md"
lay "$tc"
check_eq "a CRLF file: exit 0" 0 "$RC"
check_eq "the block starts after the Setup size line" "3" "$(grep -n -F "$BEGIN" "$tc/AGENTS.md" | head -1 | cut -d: -f1)"
check_eq "every line of the file ends with CRLF" "0" "$(grep -c -v $'\r$' "$tc/AGENTS.md")"
check_eq "one begin marker" "1" "$(grep -c -F "$BEGIN" "$tc/AGENTS.md")"
cp "$tc/AGENTS.md" "$tc/before"
lay "$tc"
check_eq "a second run on the CRLF file exits 0" 0 "$RC"
check "and changes nothing" cmp -s "$tc/AGENTS.md" "$tc/before"
printf '# Working rules\n\nAnswer first. CRLF edition.\n' > "$rules"
lay "$tc"
check_eq "a changed source on a CRLF file exits 0" 0 "$RC"
check_eq "still one begin marker" "1" "$(grep -c -F "$BEGIN" "$tc/AGENTS.md")"
check "the new text is in" grep -q "CRLF edition." "$tc/AGENTS.md"
check_eq "still every line ends with CRLF" "0" "$(grep -c -v $'\r$' "$tc/AGENTS.md")"
printf '# Working rules\n\nAnswer first.\n' > "$rules"

# Lay with LF, convert the whole file to CRLF, run again: no second block.
tc2="$(new_target)" || exit 1
printf '# Project\n\nSetup size: FULL\n\nBody.\n' > "$tc2/AGENTS.md"
lay "$tc2"
to_crlf "$tc2/AGENTS.md"
cp "$tc2/AGENTS.md" "$tc2/before"
lay "$tc2"
check_eq "after converting to CRLF, a run exits 0" 0 "$RC"
check_eq "no second block" "1" "$(grep -c -F "$BEGIN" "$tc2/AGENTS.md")"
check "the file is byte-identical" cmp -s "$tc2/AGENTS.md" "$tc2/before"
check "says it is unchanged" grep -q "unchanged" "$out"
check_eq "the manifest still says one block" "1" "$(jq -r '.rules.file | length > 0 | if . then 1 else 0 end' "$tc2/.vendored-skills.json")"
# The same after the source changes: replaced in place, once, in CRLF.
printf '# Working rules\n\nAnswer first. Moved on.\n' > "$rules"
lay "$tc2"
check_eq "changed source after conversion: exit 0" 0 "$RC"
check_eq "one begin marker" "1" "$(grep -c -F "$BEGIN" "$tc2/AGENTS.md")"
check "new text laid" grep -q "Moved on." "$tc2/AGENTS.md"
check_eq "all CRLF" "0" "$(grep -c -v $'\r$' "$tc2/AGENTS.md")"
printf '# Working rules\n\nAnswer first.\n' > "$rules"
rm -rf "$tc" "$tc2"

# -------------------------------------- no heading at all: the very top
t5="$(new_target)" || exit 1
printf 'Just words.\nMore words.\n' > "$t5/AGENTS.md"
lay "$t5"
check_eq "begin marker is line 1" "1" "$(line_of "$t5/AGENTS.md" "$BEGIN")"
check_eq "the words follow the block" "More words." "$(tail -n 1 "$t5/AGENTS.md")"

# ------------------------------------------ empty and missing files: block alone
t6="$(new_target)" || exit 1
: > "$t6/AGENTS.md"
lay "$t6"
check_eq "an empty file gets the block alone: first line" "$BEGIN" "$(sed -n 1p "$t6/AGENTS.md")"
check_eq "an empty file gets the block alone: last line" "$END" "$(tail -n 1 "$t6/AGENTS.md")"
t7="$(new_target)" || exit 1
lay "$t7"
check_eq "a missing file gets the block alone: first line" "$BEGIN" "$(sed -n 1p "$t7/AGENTS.md")"
check_eq "a missing file gets the block alone: last line" "$END" "$(tail -n 1 "$t7/AGENTS.md")"

# --------------------------- Setup size as the last line, no final newline
t8="$(new_target)" || exit 1
printf '# Project\nSetup size: FULL' > "$t8/AGENTS.md"
lay "$t8"
check_eq "exits 0" 0 "$RC"
check_eq "Setup size is still line 2" "Setup size: FULL" "$(sed -n 2p "$t8/AGENTS.md")"
check_eq "begin marker follows" "4" "$(line_of "$t8/AGENTS.md" "$BEGIN")"

# -------------------------------------------- an existing block never moves
for t_ in "$t" "$t2" "$t4" "$t5"; do
  cp "$t_/AGENTS.md" "$t_/before"
  lay "$t_"
  check_eq "a second run exits 0" 0 "$RC"
  check "and changes nothing" cmp -s "$t_/AGENTS.md" "$t_/before"
done
# A changed source is replaced where the block sits, even at the very top of a
# file that now has a Setup size line below it, or moved by hand to the bottom.
printf '# Working rules\n\nAnswer first. Changed.\n' > "$rules"
lay "$t2"
check_eq "a changed source keeps the block in place" "5" "$(line_of "$t2/AGENTS.md" "$BEGIN")"
check "with the new text" grep -q "Changed." "$t2/AGENTS.md"
t9="$(new_target)" || exit 1
printf '# Project\n\nSetup size: FULL\n\nBody.\n' > "$t9/AGENTS.md"
printf '# Working rules\n\nAnswer first.\n' > "$rules"
lay "$t9"
{ sed '/^'"$BEGIN"'$/,/^'"$END"'$/d' "$t9/AGENTS.md"; sed -n '/^'"$BEGIN"'$/,/^'"$END"'$/p' "$t9/AGENTS.md"; } > "$t9/moved"
mv "$t9/moved" "$t9/AGENTS.md"
moved_line="$(line_of "$t9/AGENTS.md" "$BEGIN")"
printf '# Working rules\n\nAnswer first. Newer.\n' > "$rules"
lay "$t9"
check_eq "a hand-moved block is found by its markers: exit 0" 0 "$RC"
check_eq "and stays where it was put" "$moved_line" "$(line_of "$t9/AGENTS.md" "$BEGIN")"
check "with the new text" grep -q "Newer." "$t9/AGENTS.md"

# A rules source that itself has CRLF line endings: the block is laid in LF
# form, a second run is unchanged, and a later source change still applies.
printf '# Working rules\r\n\r\nCRLF source.\r\n' > "$rules"
tcs="$(new_target)" || exit 1
lay "$tcs"
check_eq "a CRLF source lays: exit 0" 0 "$RC"
lay "$tcs"
check_eq "a second run is unchanged, not 'edited': exit 0" 0 "$RC"
check "says unchanged" grep -q "unchanged" "$out"
printf '# Working rules\r\n\r\nCRLF source, newer.\r\n' > "$rules"
lay "$tcs"
check_eq "a changed CRLF source applies: exit 0" 0 "$RC"
check "with the new text" grep -q "newer." "$tcs/AGENTS.md"
printf '# Working rules\n\nAnswer first.\n' > "$rules"
rm -rf "$tcs"

# --------------------------------------------- dry run says where, writes nothing
t10="$(new_target)" || exit 1
printf 'Setup size: FULL\n\nBody.\n' > "$t10/AGENTS.md"
cp "$t10/AGENTS.md" "$t10/before"
run_lay "$out" --rules --dry-run "$t10"
check "dry run names the line" grep -q "would add the rules block after line 1" "$out"
check "dry run changes nothing" cmp -s "$t10/AGENTS.md" "$t10/before"

# -------------------------- the manifest of a rules-only run holds no handle
printf '# Working rules\n\nAnswer first.\n' > "$rules"
t11="$(new_target)" || exit 1
lay "$t11"
m="$t11/.vendored-skills.json"
check_fails "no account handle anywhere in it" grep -q "dep0we" "$m"
check_eq "no source section for a rules-only run" "null" "$(jq -c '.source' "$m")"
# With skills in the run the skills source is recorded, as before.
t12="$(new_target)" || exit 1
run_lay "$out" --skills executing-plans --rules "$t12"
check_eq "a skills run still records its source" "dep0we/skills" "$(jq -r '.source.repo' "$t12/.vendored-skills.json")"
# A rules run after skills keeps that source.
run_lay "$out" --rules "$t12"
check_eq "and a later rules run keeps it" "dep0we/skills" "$(jq -r '.source.repo' "$t12/.vendored-skills.json")"

rm -rf "$t" "$t2" "$t3" "$t4" "$t4b" "$t5" "$t6" "$t7" "$t8" "$t9" "$t10" "$t11" "$t12" "$out"
finish
