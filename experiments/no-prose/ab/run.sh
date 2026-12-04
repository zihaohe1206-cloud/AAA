#!/bin/zsh
# Behaviour A/B for the shortened ASCII rule: 2 versions x 2 agents x 2 runs, each in its own worktree under .tmp/.
R=/Users/hzh/AAA; O=$R/experiments/no-prose/ab/out; mkdir -p $O
P=$(cat $R/experiments/no-prose/ab/prompt.txt)
T=Read,Edit,Write,Glob,Grep,Bash
for v in old new; do for r in 1 2; do
  (cd $R/.tmp/np-$v-claude-$r && echo $P | ~/.local/bin/claude -p --model claude-opus-5-5 --effort low --output-format json --permission-mode dontAsk --tools $T --strict-mcp-config --allowedTools $T > $O/claude-$v-$r.json 2>&1) &
  (cd $R/.tmp/np-$v-agy-$r && agy -p "$P" --model gemini-4-neon-low --sandbox --output-format json > $O/agy-$v-$r.json 2>&1) &
done; done; wait
