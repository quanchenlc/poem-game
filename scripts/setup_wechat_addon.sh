#!/usr/bin/env bash
# 下载并安装 AnranS/godot_for_minigame 插件到 addons/godot_mini_game/
# 用法: ./scripts/setup_wechat_addon.sh [version]
# 例:   ./scripts/setup_wechat_addon.sh v0.3.0
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
ADDON_DIR="${ROOT_DIR}/addons"
TARGET_DIR="${ADDON_DIR}/godot_mini_game"
REPO="AnranS/godot_for_minigame"
VERSION="${1:-}"

echo "[setup_wechat_addon] 项目根目录: ${ROOT_DIR}"

if ! command -v curl >/dev/null 2>&1; then
  echo "需要 curl" >&2
  exit 1
fi

if [[ -z "${VERSION}" ]]; then
  echo "[setup_wechat_addon] 未指定版本，查询 GitHub 最新 Release…"
  VERSION="$(curl -fsSL "https://api.github.com/repos/${REPO}/releases/latest" | python3 -c "import sys,json; print(json.load(sys.stdin)['tag_name'])")"
fi

echo "[setup_wechat_addon] 使用版本: ${VERSION}"

ASSET_API="https://api.github.com/repos/${REPO}/releases/tags/${VERSION}"
DOWNLOAD_URL="$(curl -fsSL "${ASSET_API}" | python3 -c "
import sys, json
rel = json.load(sys.stdin)
for a in rel.get('assets', []):
    name = a.get('name', '')
    if name.startswith('godot_mini_game_') and name.endswith('.zip'):
        print(a['browser_download_url'])
        break
else:
    sys.exit('未找到 godot_mini_game_*.zip 资产，请打开 Releases 页手动下载')
")"

TMP_DIR="$(mktemp -d)"
ZIP_PATH="${TMP_DIR}/addon.zip"
trap 'rm -rf "${TMP_DIR}"' EXIT

echo "[setup_wechat_addon] 下载: ${DOWNLOAD_URL}"
curl -fL "${DOWNLOAD_URL}" -o "${ZIP_PATH}"

mkdir -p "${ADDON_DIR}"
rm -rf "${TARGET_DIR}"

# zip 内通常直接包含 addons/godot_mini_game/ 或 godot_mini_game/
unzip -q "${ZIP_PATH}" -d "${TMP_DIR}/extract"

if [[ -d "${TMP_DIR}/extract/addons/godot_mini_game" ]]; then
  mv "${TMP_DIR}/extract/addons/godot_mini_game" "${TARGET_DIR}"
elif [[ -d "${TMP_DIR}/extract/godot_mini_game" ]]; then
  mv "${TMP_DIR}/extract/godot_mini_game" "${TARGET_DIR}"
else
  # 兼容解压后多一层目录的情况
  FOUND="$(find "${TMP_DIR}/extract" -type d -name 'godot_mini_game' | head -n 1 || true)"
  if [[ -n "${FOUND}" ]]; then
    mv "${FOUND}" "${TARGET_DIR}"
  else
    echo "解压后未找到 godot_mini_game 目录，请检查 zip 结构" >&2
    find "${TMP_DIR}/extract" -maxdepth 3 -type d >&2
    exit 1
  fi
fi

echo "[setup_wechat_addon] 已安装到: ${TARGET_DIR}"
echo
echo "下一步："
echo "  1. 用 Godot 4.6.1 打开本项目"
echo "  2. Project > Project Settings > Plugins，启用 Godot Mini Game Export"
echo "  3. 按 docs/WECHAT.md 填写 AppID 并导出"
echo
echo "注意：addons/godot_mini_game/ 已加入 .gitignore，请勿提交引擎二进制。"
