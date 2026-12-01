#!/bin/sh
# verify.sh -- assert cost.sh against the fixtures. Prints PASS/FAIL lines,
# exits 0 only if every assertion holds.
set -u

here=$(cd "$(dirname "$0")" && pwd)
root=$(cd "$here/.." && pwd)
cost="$root/bin/cost.sh"
fx="$here/fixtures"
fail=0

check() { # check <label> <expected> <actual>
  if [ "$2" = "$3" ]; then
    echo "PASS $1"
  else
    echo "FAIL $1: expected [$2] got [$3]"
    fail=1
  fi
}

# --- 1. single file, exact byte accounting -------------------------------
out=$(sh "$cost" "$fx/demo/SKILL.md") || { echo "FAIL cost.sh exited nonzero"; exit 1; }
check "single file yields exactly one line" 1 "$(printf '%s\n' "$out" | wc -l | tr -d ' ')"

f_total=$(printf '%s\n' "$out" | awk -F'\t' '{print $2}')
f_l1=$(printf '%s\n' "$out" | awk -F'\t' '{print $3}')
f_l2=$(printf '%s\n' "$out" | awk -F'\t' '{print $4}')
f_t1=$(printf '%s\n' "$out" | awk -F'\t' '{print $5}')
f_t2=$(printf '%s\n' "$out" | awk -F'\t' '{print $6}')

file_bytes=$(wc -c < "$fx/demo/SKILL.md" | tr -d ' ')
check "total bytes = file bytes - 2 fence lines (8)" "$((file_bytes - 8))" "$f_total"

# independent re-computation of L1 with sed+wc (not awk)
fm_bytes=$(sed -n '2,/^---$/p' "$fx/demo/SKILL.md" | sed '$d' | wc -c | tr -d ' ')
check "L1 bytes match independent sed+wc count" "$fm_bytes" "$f_l1"
check "L2 bytes = total - L1" "$((f_total - f_l1))" "$f_l2"
check "L1 tokens = ceil(sed-derived L1 / 4)" "$(((fm_bytes + 3) / 4))" "$f_t1"
check "L2 tokens = ceil(L2 / 4)" "$(((f_l2 + 3) / 4))" "$f_t2"

# --- 2. tree scan --------------------------------------------------------
out2=$(sh "$cost" "$fx/tree") || { echo "FAIL tree scan exited nonzero"; exit 1; }
check "tree scan finds both skills" 2 "$(printf '%s\n' "$out2" | wc -l | tr -d ' ')"
check "tree output is sorted by path" "alpha" "$(printf '%s\n' "$out2" | head -1 | awk -F'\t' '{n=split($1,a,"/"); print a[n-1]}')"

# --- 3. malformed input must fail loudly --------------------------------
sh "$cost" "$fx/bad/no-frontmatter" >/dev/null 2>&1
check "missing frontmatter -> exit 1" 1 "$?"

# --- 4. usage errors ----------------------------------------------------
sh "$cost" >/dev/null 2>&1
check "no arguments -> exit 2" 2 "$?"
sh "$cost" /nope/nope >/dev/null 2>&1
check "nonexistent path -> exit 2" 2 "$?"

exit "$fail"
