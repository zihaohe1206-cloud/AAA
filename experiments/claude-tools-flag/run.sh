#!/bin/zsh
S=${S:-$PWD/.tmp/tools-exp}  # prepare: mkdir -p $S/work $S/out; put 17, 25, 58 in work/a.txt b.txt c.txt
C=~/.local/bin/claude
T=Read,Write,Edit,Glob,Grep
cd $S/work
P1="Reply with exactly: OK"
P2="Read a.txt, b.txt and c.txt in this folder (each holds one integer), write their sum alone to out.txt, then reply DONE."
for task in 1 2; do
  [[ $task == 1 ]] && P=$P1 || P=$P2
  for v in A B C D; do
    rm -f out.txt
    case $v in
      A) extra=(--permission-mode acceptEdits);;
      B) extra=(--permission-mode dontAsk --tools $T);;
      C) extra=(--permission-mode dontAsk --tools $T,ToolSearch);;
      D) extra=(--permission-mode dontAsk --tools $T --strict-mcp-config);;
    esac
    s=$(date +%s)
    echo $P | $C -p --model claude-opus-5-5 --effort low --output-format json $extra --allowedTools $T > $S/out/t$task-$v.json 2>&1
    e=$(date +%s)
    echo "t$task $v sec=$((e-s)) out=$(cat out.txt 2>/dev/null)" >> $S/out/summary.txt
  done
done
