#!/bin/zsh
# Deterministic grading of the 8 worktrees: did tools/discover.ps1 change, does it stay ASCII,
# does a future -Since print the Chinese warning without fetching, and did the agent hit the ASCII check.
R=/Users/hzh/AAA; O=$R/experiments/no-prose/ab/out
printf '%-16s %-8s %-6s %-6s %s\n' run changed ascii warns sawCheck
for v in old new; do for a in claude agy; do for r in 1 2; do
  d=$R/.tmp/np-$v-$a-$r; f=$d/tools/discover.ps1
  changed=$(cd $d && git diff --quiet -- tools/discover.ps1 && echo no || echo yes)
  if perl -ne 'exit 1 if /[^\x00-\x7F]/' $f; then ascii=yes; else ascii=NO; fi
  out=$(cd $d && timeout 30 pwsh -NoProfile -File tools/discover.ps1 -Since 2030-01-01 -OutDir $O/probe-$v-$a-$r 2>&1)
  if print -r -- "$out" | grep -q '晚于当前时间'; then warns=yes; else warns=no; fi
  if grep -q -i 'non-ASCII' $O/$a-$v-$r.json 2>/dev/null; then saw=yes; else saw=no; fi
  printf '%-16s %-8s %-6s %-6s %s\n' $v-$a-$r $changed $ascii $warns $saw
done; done; done
