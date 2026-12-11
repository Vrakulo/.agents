#!/usr/bin/env bash
# 将本仓库的 OpenCode 配置软链到 ~/.config/opencode，重复执行安全。
set -euo pipefail

# 仓库位置由脚本自身推导，克隆到任意路径都能直接运行。
REPO="$(cd -P "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
O="$HOME/.config/opencode"

# 目标已存在且为真实目录时，ln -sfn 会把链接建到目录内部，因此直接报错。
link() {
  local src="$1" dst="$2"
  if [ -d "$dst" ] && [ ! -L "$dst" ]; then
    echo "error: $dst 是真实目录，请先移除" >&2
    exit 1
  fi
  ln -sfn "$src" "$dst"
}

mkdir -p "$O/agents"

# 全局配置
link "$REPO/.config/opencode/opencode.jsonc" "$O/opencode.jsonc"

# 指令目录逐文件映射；旧版本整体软链目录，先替换为真实目录
I="$O/instructions"
if [ -L "$I" ]; then
  rm "$I"
fi
mkdir -p "$I"
for f in "$REPO"/.config/opencode/instructions/*.md; do
  link "$f" "$I/$(basename "$f")"
done

# 自定义 agent
for f in "$REPO"/agents/*.md; do
  link "$f" "$O/agents/$(basename "$f")"
done
