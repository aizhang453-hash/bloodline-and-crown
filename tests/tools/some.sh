#!/bin/bash
# 只跑几组测试, 同时跑几个:  bash tests/tools/some.sh <同时几个> <组:第几份/共几份[:名字里有的字]> ...
# 例: bash tests/tools/some.sh 5 troops:0/3 troops:1/3 troops:2/3 play:0/1:army
# LIM 是每组最多几秒 (默认 300)。一组没有打印 PART 那一行, 就是超时了, 没跑完, 要分得更细再跑
source "$(dirname "$0")/env.sh"
n=$1; shift
printf '%s\n' "$@" | xargs -P "$n" -I{} bash -c 'r=$(timeout ${LIM:-300} "$GODOT" --headless --path "$PROJECT" -s "$HERE_W/run_part.gd" -- {} 2>&1 | grep -E "^PART|✗|SCRIPT ERROR|Parse|读不" | cut -c1-300 | sort | uniq -c | sort -rn | head -20); echo "$r"; echo "$r" | grep -q "PART" || echo "      没跑完 (超时): {}"'
