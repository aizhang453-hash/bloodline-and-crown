#!/bin/bash
# 全部测试, 同时 5 组, 慢的先跑 (十五到二十几分钟):  bash tests/tools/all.sh
# 新加的测试文件要在 times.txt 里加一行: 大约多少毫秒 名字 几条
source "$(dirname "$0")/env.sh"
D="$OUT/all"; rm -rf "$D"; mkdir -p "$D"; export D
{ echo "300000 family:9/10"; for i in 0 1 2 3 4 5 6 7 8; do echo "9000 family:$i/10"; done
  awk '$2!="family" && $2!="play" && $2!="love" && $2!="factions"{p=int($1/18000)+1; if(p>$3)p=$3; for(i=0;i<p;i++) print $1/p, $2":"i"/"p}' "$HERE/times.txt"
  for i in 0 1 2 3 4 5 6 7 8 9; do echo "28000 play:$i/10"; done; for i in 0 1 2 3; do echo "20000 love:$i/4"; echo "19000 factions:$i/4"; done; } | sort -rn | awk '{print $2}' > "$D/jobs"
one() { n=$(echo "$1" | tr ':/' '__'); timeout 2400 "$GODOT" --headless --path "$PROJECT" -s "$HERE_W/run_part.gd" -- "$1" > "$D/$n.log" 2>&1; echo "$1 exit=$?" >> "$D/exit.txt"; }
export -f one; a=$SECONDS; xargs -P 5 -I{} bash -c 'one {}' < "$D/jobs"
echo "$(wc -l < "$D/jobs") 组, 用了 $((SECONDS-a)) 秒, 结果在 $D"; grep -v "exit=0" "$D/exit.txt"
grep -h "^PART" "$D"/*.log | sed 's/.*ran=\([0-9]*\) fail=\([0-9]*\).*/\1 \2/' | awk '{r+=$1;f+=$2} END{print "合计 跑了",r,"条, 不对",f}'; grep -h "✗" "$D"/*.log | cut -c1-300 | sort | uniq -c | head -30
