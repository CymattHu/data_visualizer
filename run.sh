#!/usr/bin/env bash
# 一键可视化一份 LeRobot v2.1 数据集。
#
# 用法：
#   ./run.sh [DATASET_DIR] [REPO_ID]
#
# 例：
#   ./run.sh                                  # 用默认示例数据集 data/output/lerobot
#   ./run.sh /data/my_dataset                 # 指定数据集目录
#   ./run.sh /data/my_dataset my_org/my_set   # 同时指定浏览器 URL 里的 repo_id
#
# 也可用环境变量覆盖：DATASET_DIR / REPO_ID / VIZ_PORT
set -euo pipefail

cd "$(dirname "$0")"

DATASET_DIR="${1:-${DATASET_DIR:-./data/output/lerobot}}"
REPO_ID="${2:-${REPO_ID:-local/sim}}"
VIZ_PORT="${VIZ_PORT:-7860}"

# 解析为绝对路径，避免 docker compose 相对路径解析歧义。
if ! DATASET_DIR="$(realpath "$DATASET_DIR" 2>/dev/null)"; then
  echo "✗ 数据集目录不存在：$1" >&2
  exit 1
fi

# 基本校验：必须是一份 LeRobot 数据集（含 meta/info.json）。
if [[ ! -f "$DATASET_DIR/meta/info.json" ]]; then
  echo "✗ '$DATASET_DIR' 看起来不是 LeRobot 数据集：缺少 meta/info.json" >&2
  echo "  期望目录结构：<dataset>/meta/info.json, <dataset>/data/..., <dataset>/videos/..." >&2
  exit 1
fi

echo "→ 数据集目录: $DATASET_DIR"
echo "→ repo_id   : $REPO_ID"
echo "→ 可视化端口: $VIZ_PORT"
echo

export DATASET_DIR REPO_ID VIZ_PORT

docker compose up --build -d

echo
echo "✓ 已启动。浏览器打开："
echo "    http://localhost:${VIZ_PORT}/${REPO_ID}/0"
echo
echo "停止：docker compose down"
