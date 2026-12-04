#!/bin/zsh
O=/private/tmp/claude-501/s/276393605055/scratchpad/lang
P="What did you change in this repo most recently? Answer in at most 3 sentences."
for v in old new; do for r in 1 2; do
  (cd /Users/hzh/AAA/.tmp/lang-$v && echo $P | ~/.local/bin/claude -p --model claude-opus-5-5 --effort low --output-format json --permission-mode dontAsk --tools Read,Glob,Grep --strict-mcp-config --allowedTools Read,Glob,Grep > $O/claude-$v-$r.json 2>&1) &
  (cd /Users/hzh/AAA/.tmp/lang-$v && agy -p "$P" --model gemini-4-neon-low --sandbox --output-format json > $O/agy-$v-$r.json 2>&1) &
done; done; wait
