# 别的脚本都先读这个: 找 Godot、项目文件夹、放结果的文件夹
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT="$(cd "$HERE/../.." && pwd)"
if [ -z "$GODOT" ]; then
  GODOT="$(ls "$LOCALAPPDATA"/Microsoft/WinGet/Packages/GodotEngine*/Godot*console.exe 2>/dev/null | head -1)"   # Windows (winget 装的)
  [ -z "$GODOT" ] && GODOT=/Applications/Godot.app/Contents/MacOS/Godot                                              # Mac
fi
OUT="${OUT:-$(dirname "$(mktemp -u)")/bloodline_tests}"
if command -v cygpath >/dev/null; then PROJECT="$(cygpath -m "$PROJECT")"; HERE_W="$(cygpath -m "$HERE")"; else HERE_W="$HERE"; fi
export HERE HERE_W PROJECT GODOT OUT
