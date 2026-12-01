#!/bin/sh
# cost.sh -- estimate the "context cost" of Agent Skills (progressive disclosure).
#
# A skill costs the model context in two tiers:
#   L1 = YAML frontmatter (name + description). Loaded for EVERY skill, always,
#        even when the skill is never activated. This is your fixed tax.
#   L2 = markdown body. Loaded only when the skill actually gets activated.
#
# Output: one tab-separated line per SKILL.md, no header:
#   path  total  L1_bytes  L2_bytes  L1_tokens  L2_tokens
# tokens = ceil(bytes / 4)  (cheap heuristic, not a real tokenizer)
# the two '---' fence lines themselves are excluded from all byte counts.
#
# usage: cost.sh <path> [...]    each path is a SKILL.md or a directory to scan
# exit:  0 ok, 1 no SKILL.md found / malformed file, 2 bad usage
# deps:  POSIX sh + awk + find (tested on mawk 1.3.4)
set -eu

[ $# -ge 1 ] || { echo "usage: cost.sh <path> [...]" >&2; exit 2; }

cost_one() {
  awk '
    BEGIN { state = 0; l1 = 0; l2 = 0 }
    {
      n = length($0) + 1
      if (state == 0 && $0 ~ /^---[ \t]*$/) { state = 1; next }
      if (state == 0) { state = 3; l2 += n; next }
      if (state == 1) {
        if ($0 ~ /^---[ \t]*$/) { state = 2; next }
        l1 += n; next
      }
      l2 += n
    }
    END {
      if (state != 2) {
        printf "cost.sh: no frontmatter in %s\n", FILENAME > "/dev/stderr"
        exit 1
      }
      printf "%s\t%d\t%d\t%d\t%d\t%d\n", FILENAME, l1 + l2, l1, l2, int((l1 + 3) / 4), int((l2 + 3) / 4)
    }
  ' "$1"
}

for p in "$@"; do
  if [ -d "$p" ]; then
    list=$(find "$p" -type f -name SKILL.md | sort)
  elif [ -f "$p" ]; then
    list="$p"
  else
    echo "cost.sh: no such path: $p" >&2
    exit 2
  fi
  [ -n "$list" ] || { echo "cost.sh: no SKILL.md under: $p" >&2; exit 1; }
  for f in $list; do cost_one "$f"; done
done
