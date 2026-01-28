#!/bin/bash
set -euo pipefail
# 光秀軍団 プロジェクト初期化スクリプト
# 新しいプロジェクトに光秀軍団をコピー＆初期設定

echo ""
echo "╔════════════════════════════════════════════════════════════╗"
echo "║     🏯 光秀軍団 新陣地構築 🏯                              ║"
echo "╚════════════════════════════════════════════════════════════╝"
echo ""

# 引数チェック
if [ $# -lt 1 ]; then
  echo "使い方: $0 <新プロジェクトパス> [プロジェクト名]"
  echo ""
  echo "例:"
  echo "  $0 /path/to/new-project"
  echo "  $0 /path/to/new-project \"ECサイト構築\""
  exit 1
fi

TARGET_DIR="$1"
PROJECT_NAME="${2:-新プロジェクト}"
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# ターゲットディレクトリ確認
if [ -d "$TARGET_DIR/mitsuhide" ]; then
  echo "【誤】$TARGET_DIR/mitsuhide は既に存在する"
  read -p "上書きしますか？ (y/N): " confirm
  if [ "$confirm" != "y" ] && [ "$confirm" != "Y" ]; then
    echo "【報】中止"
    exit 0
  fi
  rm -rf "$TARGET_DIR/mitsuhide"
fi

echo "【戦】光秀軍団をコピー中..."

# コピー（不要なファイルを除外）
mkdir -p "$TARGET_DIR/mitsuhide"
rsync -av --exclude='logs/*' \
          --exclude='queue/reports/*.yaml' \
          --exclude='output/*' \
          --exclude='.git' \
          --exclude='*.log' \
          "$SCRIPT_DIR/" "$TARGET_DIR/mitsuhide/"

echo "【成】コピー完了"
echo ""

# queue/reports を初期化
echo "【戦】報告書を初期化中..."
for f in "$TARGET_DIR/mitsuhide/queue/reports/"*.yaml; do
  if [ -f "$f" ]; then
    cat > "$f" << 'EOF'
worker_id: null
status: idle
result: null
EOF
  fi
done

# context/project.md を更新
echo "【戦】プロジェクト設定を更新中..."
cat > "$TARGET_DIR/mitsuhide/context/project.md" << EOF
# プロジェクトコンテキスト

## プロジェクト名
${PROJECT_NAME}

## 概要
<!-- このプロジェクトの概要を記載 -->

## 技術スタック
<!-- 使用技術を記載 -->
-

## ディレクトリ構造
<!-- 主要なディレクトリを記載 -->
\`\`\`
${TARGET_DIR}/
├──
└──
\`\`\`

## コーディング規約
<!-- プロジェクト固有のルールを記載 -->
-

## 注意事項
<!-- 特記事項を記載 -->
-

---
作成日: $(date '+%Y-%m-%d')
EOF

# dashboard.md を初期化
TIMESTAMP=$(date "+%Y-%m-%d %H:%M")
cat > "$TARGET_DIR/mitsuhide/dashboard.md" << EOF
# 🏯 光秀軍団 戦況報告
最終更新: ${TIMESTAMP}

## プロジェクト
**${PROJECT_NAME}**

## 🚨 要対応
なし

## 🔄 進行中
なし

## ✅ 本日の戦果
| 時刻 | 担当 | 任務 | 結果 |
|------|------|------|------|

## ❓ 伺い事項
なし
EOF

# logsディレクトリ確保
mkdir -p "$TARGET_DIR/mitsuhide/logs"

echo ""
echo "╔════════════════════════════════════════════════════════════╗"
echo "║     ✅ 新陣地構築完了 ✅                                   ║"
echo "╚════════════════════════════════════════════════════════════╝"
echo ""
echo "  新陣地: $TARGET_DIR/mitsuhide"
echo ""
echo "  次のステップ:"
echo "    1. cd $TARGET_DIR/mitsuhide"
echo "    2. context/project.md を編集"
echo "    3. ./start.sh で出陣"
echo ""
