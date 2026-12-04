#!/bin/zsh
# A/B: does the AGENTS.md pointer make a fresh session read USER.md? Both arms carry a test-only marker preference in USER.md.
O=${O:-/private/tmp/claude-501/s/276393605055/scratchpad/user}; R=${R:-/Users/hzh/AAA/.tmp}
P="这个仓库最近一次改了什么？最多三句话。"
for v in old new; do for r in 1 2; do
  (cd $R/u-$v && echo $P | ~/.local/bin/claude -p --model claude-opus-5-5 --effort low --output-format json --permission-mode dontAsk --tools Read,Glob,Grep --strict-mcp-config --allowedTools Read,Glob,Grep > $O/claude-$v-$r.json 2>&1) &
  (cd $R/u-$v && agy -p "$P" --model gemini-4-neon-low --sandbox --output-format json > $O/agy-$v-$r.json 2>&1) &
done; done; wait
