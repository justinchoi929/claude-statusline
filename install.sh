#!/bin/sh
# 安装状态栏：复制 statusline.sh，再改 settings.json 里的 statusLine 这一项。
# 改之前会备份；重复运行没有副作用。
set -eu
here=$(cd "$(dirname "$0")" && pwd)
conf=${CLAUDE_CONFIG_DIR:-$HOME/.claude}
settings=$conf/settings.json
target=$conf/statusline.sh
stamp=$(date +%Y%m%d-%H%M%S)
if [ "$conf" = "$HOME/.claude" ]; then command='~/.claude/statusline.sh'; else command="'$target'"; fi

for tool in jq git; do
  command -v "$tool" >/dev/null 2>&1 || { echo "缺少 $tool，请先安装。macOS 可以运行：brew install $tool" >&2; exit 1; }
done

mkdir -p "$conf"
if [ -s "$settings" ]; then
  jq -e 'type == "object"' "$settings" >/dev/null 2>&1 || { echo "$settings 不是有效的 JSON，没有改动任何文件。" >&2; exit 1; }
fi

if [ -e "$target" ] && ! cmp -s "$here/statusline.sh" "$target"; then
  cp -p "$target" "$target.bak-$stamp"
  echo "原来的脚本备份在 $target.bak-$stamp"
fi
cp "$here/statusline.sh" "$target"
chmod 755 "$target"

want=$(jq -nc --arg c "$command" '{type: "command", command: $c, refreshInterval: 30}')
umask 077 # settings.json 里可能有 token，新建的文件只有自己能读
[ -s "$settings" ] || echo '{}' > "$settings"
if jq -e --argjson w "$want" '.statusLine == $w' "$settings" >/dev/null; then
  echo "settings.json 已经设置好，没有改动。"
else
  cp -p "$settings" "$settings.bak-$stamp"
  tmp=$(mktemp "$conf/.settings.XXXXXX")
  trap 'rm -f "$tmp"' EXIT
  jq --argjson w "$want" '.statusLine = $w' "$settings" > "$tmp"
  cat "$tmp" > "$settings" # 写回原文件，保留它的权限和软链接
  echo "已更新 settings.json，原文件备份在 $settings.bak-$stamp"
fi

if ! { ls "$HOME/Library/Fonts" /Library/Fonts "$HOME/.local/share/fonts" 2>/dev/null; fc-list 2>/dev/null; } | grep -qiE 'nerd|[ -]NF'; then
  echo "提示：没找到 Nerd Font，图标可能显示成方块。macOS 可以运行：brew install --cask font-meslo-lg-nerd-font，再在终端里选用它。"
fi
echo "装好了。新开一个 Claude Code 会话就能看到，限额要等第一条回复之后才出现。"
