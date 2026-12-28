#!/bin/bash
# 查界面上的字有没有超出框 (十分钟左右):  bash tests/tools/fit.sh
# 会开真的窗口, 挪到屏幕外面了。fit_part.gd 是把 tests/text_fit.gd 拆成几份, 改了一个要改另一个
source "$(dirname "$0")/env.sh"
D="$OUT/fit"; rm -rf "$D"; mkdir -p "$D"; export D
one() { n=$(echo "$1" | tr ':' '_'); timeout 1500 "$GODOT" --path "$PROJECT" --disable-vsync --position 5000,5000 -s "$HERE_W/fit_part.gd" -- "$1" > "$D/$n.log" 2>&1; echo "$1 exit=$?"; grep -E "^FIT|^超出|SCRIPT ERROR" "$D/$n.log" | cut -c1-250; }
export -f one; printf '%s\n' years:0:3 years:1:3 years:2:3 kings:0:6 kings:1:6 kings:2:6 kings:3:6 kings:4:6 kings:5:6 land:0:1 | xargs -P 5 -I{} bash -c 'one {}'
