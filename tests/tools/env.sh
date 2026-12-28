# 别的脚本都先读这个: 找 Godot、项目文件夹、放结果的文件夹
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT="$(cd "$HERE/../.." && pwd)"
if [ -z "$GODOT" ]; then
  # 项目专用稳定版优先。也可以用环境变量 GODOT 指定另一个安装位置。
  if [ -n "$LOCALAPPDATA" ]; then
    GODOT="$LOCALAPPDATA/Programs/BloodlineAndCrown/Godot-4.8/Godot_v4.8-stable_win64_console.exe"
    if command -v cygpath >/dev/null; then GODOT="$(cygpath -u "$GODOT")"; fi
    if [ ! -f "$GODOT" ]; then
      GODOT="$(ls "$LOCALAPPDATA"/Microsoft/WinGet/Packages/GodotEngine*/Godot_v4.8*console.exe 2>/dev/null | head -1)"
    fi
  fi
  if [ -z "$GODOT" ]; then
    if [ -x /Applications/Godot.app/Contents/MacOS/Godot ]; then
      GODOT=/Applications/Godot.app/Contents/MacOS/Godot
    else
      GODOT="$(command -v godot4 || command -v godot)"
    fi
  fi
  if [ -z "$GODOT" ]; then echo "请安装 Godot 4.8 或设置 GODOT 环境变量" >&2; exit 1; fi
fi
OUT="${OUT:-$(dirname "$(mktemp -u)")/bloodline_tests}"
if command -v cygpath >/dev/null; then PROJECT="$(cygpath -m "$PROJECT")"; HERE_W="$(cygpath -m "$HERE")"; else HERE_W="$HERE"; fi
export HERE HERE_W PROJECT GODOT OUT
